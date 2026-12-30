#include <waybar_cffi_module.h>

typedef struct {
  GtkWidget *label;
  GCancellable *lifetime;
  GtkWidget *tooltip_content;
  GDBusConnection *bus;
  guint names_subscription;
  guint properties_subscription;
  gboolean reading;
  gboolean pending;
} Media;

const size_t wbcffi_version = 2;
const int IMAGE_SIZE = 96;
static const int TOOLTIP_TEXT_WIDTH_CHARS = 36;

static void free_media(gpointer data) {
  Media *media = data;
  g_clear_object(&media->lifetime);
  g_clear_object(&media->tooltip_content);
  g_clear_object(&media->bus);
  g_free(media);
}

static gboolean show_tooltip(GtkWidget *label, int x, int y, gboolean keyboard,
                             GtkTooltip *tooltip, gpointer data) {
  (void)label;
  (void)x;
  (void)y;
  (void)keyboard;
  Media *media = data;
  if (!media->tooltip_content)
    return FALSE;
  gtk_tooltip_set_custom(tooltip, media->tooltip_content);
  return TRUE;
}

static void load_art(GTask *task, gpointer source, gpointer url,
                     GCancellable *cancel) {
  (void)source;
  g_autoptr(GSubprocess) download = g_subprocess_new(
      G_SUBPROCESS_FLAGS_STDOUT_PIPE | G_SUBPROCESS_FLAGS_STDERR_SILENCE, NULL,
      CURL, "--disable", "--fail", "--location", "--max-redirs", "5",
      "--max-time", "4", "--max-filesize", "8388608", "--globoff", "--proto",
      "=file,http,https", "--proto-redir", "=http,https", "--",
      (const char *)url, NULL);
  g_autoptr(GBytes) bytes = NULL;
  GdkPixbuf *artwork = NULL;
  if (download &&
      g_subprocess_communicate(download, NULL, cancel, &bytes, NULL, NULL) &&
      g_subprocess_get_successful(download)) {
    g_autoptr(GInputStream) stream =
        g_memory_input_stream_new_from_bytes(bytes);
    artwork = gdk_pixbuf_new_from_stream_at_scale(stream, IMAGE_SIZE, IMAGE_SIZE, TRUE,
                                                  cancel, NULL);
  } else if (download && g_cancellable_is_cancelled(cancel)) {
    g_subprocess_force_exit(download);
  }
  g_task_return_pointer(task, artwork, g_object_unref);
}

static void art_ready(GObject *source, GAsyncResult *result, gpointer data) {
  (void)data;
  g_autoptr(GdkPixbuf) artwork = g_task_propagate_pointer(G_TASK(result), NULL);
  if (artwork)
    gtk_image_set_from_pixbuf(GTK_IMAGE(source), artwork);
}

static void add_art(Media *media, GtkWidget *image, const char *url) {
  if (!url || !*url)
    return;
  GTask *task = g_task_new(image, media->lifetime, art_ready, NULL);
  g_task_set_task_data(task, g_strdup(url), g_free);
  g_task_run_in_thread(task, load_art);
  g_object_unref(task);
}

static char *format_tooltip(char **fields) {
  const char *formats[] = {
      "<b>%s</b>\n",
      "%s\n",
      "<i>%s</i>\n",
      "<span alpha=\"75%%\">%s</span>\n",
  };
  GString *markup = g_string_new(NULL);
  for (guint i = 0; i < G_N_ELEMENTS(formats); i++) {
    if (!fields[i][0])
      continue;
    g_autofree char *line = g_markup_printf_escaped(formats[i], fields[i]);
    g_string_append(markup, line);
  }
  if (markup->len)
    g_string_truncate(markup, markup->len - 1);
  return g_string_free(markup, FALSE);
}

static gboolean read_metadata(gpointer data);

static void metadata_ready(GObject *source, GAsyncResult *result,
                           gpointer data) {
  GtkWidget *label = data;
  Media *media = g_object_get_data(G_OBJECT(label), "media-art");
  g_autofree char *output = NULL;
  gboolean read = g_subprocess_communicate_utf8_finish(
      G_SUBPROCESS(source), result, &output, NULL, NULL);
  media->reading = FALSE;
  if (!g_cancellable_is_cancelled(media->lifetime)) {
    g_auto(GStrv) records =
        read && g_subprocess_get_successful(G_SUBPROCESS(source))
            ? g_strsplit(g_strchomp(output), "\n", -1)
            : NULL;
    GtkWidget *content = gtk_box_new(GTK_ORIENTATION_VERTICAL, 8);
    g_object_ref_sink(content);
    gboolean visible = FALSE;
    gboolean any_playing = FALSE;
    for (guint i = 0; records && records[i]; i++) {
      g_auto(GStrv) fields = g_strsplit(records[i], "\x1f", 6);
      if (g_strv_length(fields) != 6)
        continue;
      gboolean playing = g_str_equal(fields[0], "Playing");
      if (!playing && !g_str_equal(fields[0], "Paused"))
        continue;
      visible = TRUE;
      any_playing |= playing;
      GtkWidget *row = gtk_box_new(GTK_ORIENTATION_HORIZONTAL, 8);
      GtkWidget *image = gtk_image_new();
      GtkWidget *text = gtk_label_new(NULL);
      g_autofree char *markup = format_tooltip(fields + 1);
      gtk_label_set_markup(GTK_LABEL(text), markup);
      gtk_label_set_xalign(GTK_LABEL(text), 0);
      gtk_label_set_line_wrap(GTK_LABEL(text), TRUE);
      gtk_label_set_line_wrap_mode(GTK_LABEL(text), PANGO_WRAP_WORD_CHAR);
      gtk_label_set_max_width_chars(GTK_LABEL(text), TOOLTIP_TEXT_WIDTH_CHARS);
      gtk_box_pack_start(GTK_BOX(row), image, FALSE, FALSE, 0);
      gtk_box_pack_start(GTK_BOX(row), text, FALSE, FALSE, 0);
      gtk_box_pack_start(GTK_BOX(content), row, FALSE, FALSE, 0);
      add_art(media, image, fields[5]);
    }
    g_clear_object(&media->tooltip_content);
    if (visible) {
      gtk_label_set_text(GTK_LABEL(label),
                         any_playing ? " · 󰐊 playing" : " · 󰏤 paused");
      media->tooltip_content = content;
      gtk_widget_show_all(content);
    } else {
      g_object_unref(content);
    }
    gtk_widget_trigger_tooltip_query(label);
    gtk_widget_set_visible(label, visible);
  }
  if (media->pending && !g_cancellable_is_cancelled(media->lifetime)) {
    media->pending = FALSE;
    read_metadata(media);
  }
  g_object_unref(label);
}

static gboolean read_metadata(gpointer data) {
  Media *media = data;
  if (media->reading) {
    media->pending = TRUE;
    return G_SOURCE_CONTINUE;
  }
  GSubprocess *process = g_subprocess_new(
      G_SUBPROCESS_FLAGS_STDOUT_PIPE | G_SUBPROCESS_FLAGS_STDERR_SILENCE, NULL,
      PLAYERCTL, "--all-players", "metadata", "--format",
      "{{status}}\x1f{{title}}\x1f{{artist}}\x1f{{album}}\x1f{{playerName}}"
      "\x1f{{mpris:artUrl}}",
      NULL);
  if (process) {
    media->reading = TRUE;
    g_subprocess_communicate_utf8_async(process, NULL, media->lifetime,
                                        metadata_ready,
                                        g_object_ref(media->label));
    g_object_unref(process);
  }
  return G_SOURCE_CONTINUE;
}

static void bus_changed(GDBusConnection *connection, const char *sender,
                        const char *path, const char *interface,
                        const char *signal, GVariant *parameters,
                        gpointer data) {
  (void)connection;
  (void)sender;
  (void)path;
  (void)interface;
  if (g_str_equal(signal, "NameOwnerChanged")) {
    const char *name;
    g_variant_get_child(parameters, 0, "&s", &name);
    if (!g_str_has_prefix(name, "org.mpris.MediaPlayer2."))
      return;
  }
  read_metadata(data);
}

void *wbcffi_init(const wbcffi_init_info *info,
                  const wbcffi_config_entry *entries, size_t count) {
  (void)entries;
  (void)count;
  Media *media = g_new0(Media, 1);
  media->lifetime = g_cancellable_new();
  media->label = gtk_label_new(NULL);
  gtk_widget_set_name(media->label, "mpris");
  gtk_style_context_add_class(gtk_widget_get_style_context(media->label),
                              "module");
  gtk_widget_set_no_show_all(media->label, TRUE);
  gtk_widget_set_has_tooltip(media->label, TRUE);
  g_object_set_data_full(G_OBJECT(media->label), "media-art", media,
                         free_media);
  g_signal_connect(media->label, "query-tooltip", G_CALLBACK(show_tooltip),
                   media);
  gtk_container_add(info->get_root_widget(info->obj), media->label);
  media->bus = g_bus_get_sync(G_BUS_TYPE_SESSION, media->lifetime, NULL);
  if (media->bus) {
    media->names_subscription = g_dbus_connection_signal_subscribe(
        media->bus, "org.freedesktop.DBus", "org.freedesktop.DBus",
        "NameOwnerChanged", "/org/freedesktop/DBus", NULL,
        G_DBUS_SIGNAL_FLAGS_NONE, bus_changed, media, NULL);
    media->properties_subscription = g_dbus_connection_signal_subscribe(
        media->bus, NULL, "org.freedesktop.DBus.Properties",
        "PropertiesChanged", "/org/mpris/MediaPlayer2",
        "org.mpris.MediaPlayer2.Player", G_DBUS_SIGNAL_FLAGS_NONE,
        bus_changed, media, NULL);
  }
  read_metadata(media);
  return media;
}

void wbcffi_deinit(void *instance) {
  Media *media = instance;
  if (media->bus) {
    g_dbus_connection_signal_unsubscribe(media->bus, media->names_subscription);
    g_dbus_connection_signal_unsubscribe(media->bus, media->properties_subscription);
  }
  g_cancellable_cancel(media->lifetime);
}

void wbcffi_update(void *instance) { (void)instance; }

void wbcffi_refresh(void *instance, int signal) {
  (void)signal;
  read_metadata(instance);
}
