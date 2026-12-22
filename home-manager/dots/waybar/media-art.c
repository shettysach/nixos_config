#include <waybar_cffi_module.h>

typedef struct {
  GtkWidget *label;
  GCancellable *lifetime;
  GCancellable *art_request;
  GdkPixbuf *artwork;
  char *art_url;
  char *tooltip_markup;
  guint timer;
  gboolean reading;
} Media;

const size_t wbcffi_version = 2;
const int IMAGE_SIZE = 96;

static void free_media(gpointer data) {
  Media *media = data;
  g_clear_object(&media->lifetime);
  g_clear_object(&media->art_request);
  g_clear_object(&media->artwork);
  g_free(media->art_url);
  g_free(media->tooltip_markup);
  g_free(media);
}

static gboolean show_tooltip(GtkWidget *label, int x, int y, gboolean keyboard,
                             GtkTooltip *tooltip, gpointer data) {
  (void)label;
  (void)x;
  (void)y;
  (void)keyboard;
  Media *media = data;
  if (!media->tooltip_markup)
    return FALSE;
  gtk_tooltip_set_markup(tooltip, media->tooltip_markup);
  gtk_tooltip_set_icon(tooltip, media->artwork);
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
  Media *media = g_object_get_data(source, "media-art");
  GTask *task = G_TASK(result);
  if (g_cancellable_is_cancelled(g_task_get_cancellable(task)))
    return;
  media->artwork = g_task_propagate_pointer(task, NULL);
  if (media->artwork)
    gtk_widget_trigger_tooltip_query(media->label);
}

static void update_art(Media *media, const char *url) {
  if (g_strcmp0(url, media->art_url) == 0)
    return;
  if (media->art_request)
    g_cancellable_cancel(media->art_request);
  g_clear_object(&media->art_request);
  g_clear_object(&media->artwork);
  g_free(media->art_url);
  media->art_url = g_strdup(url);
  if (!url || !*url)
    return;

  media->art_request = g_cancellable_new();
  GTask *task = g_task_new(media->label, media->art_request, art_ready, NULL);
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

static void metadata_ready(GObject *source, GAsyncResult *result,
                           gpointer data) {
  GtkWidget *label = data;
  Media *media = g_object_get_data(G_OBJECT(label), "media-art");
  g_autofree char *output = NULL;
  gboolean read = g_subprocess_communicate_utf8_finish(
      G_SUBPROCESS(source), result, &output, NULL, NULL);
  media->reading = FALSE;
  if (!g_cancellable_is_cancelled(media->lifetime)) {
    g_auto(GStrv) fields =
        read && g_subprocess_get_successful(G_SUBPROCESS(source))
            ? g_strsplit(g_strchomp(output), "\x1f", 6)
            : NULL;
    gboolean playing = fields && g_strcmp0(fields[0], "Playing") == 0;
    gboolean paused = fields && g_strcmp0(fields[0], "Paused") == 0;
    gboolean visible = (playing || paused) && g_strv_length(fields) == 6;
    if (visible) {
      char *markup = format_tooltip(fields + 1);
      gboolean refresh_tooltip =
          g_strcmp0(media->tooltip_markup, markup) != 0 ||
          g_strcmp0(media->art_url, fields[5]) != 0;
      g_free(media->tooltip_markup);
      media->tooltip_markup = markup;
      const char *icon = playing ? " · 󰏤" : " · 󰐊";
      if (g_strcmp0(gtk_label_get_text(GTK_LABEL(label)), icon) != 0)
        gtk_label_set_text(GTK_LABEL(label), icon);
      update_art(media, fields[5]);
      if (refresh_tooltip)
        gtk_widget_trigger_tooltip_query(label);
    } else {
      g_clear_pointer(&media->tooltip_markup, g_free);
      update_art(media, NULL);
    }
    gtk_widget_set_visible(label, visible);
  }
  g_object_unref(label);
}

static gboolean read_metadata(gpointer data) {
  Media *media = data;
  if (media->reading)
    return G_SOURCE_CONTINUE;
  GSubprocess *process = g_subprocess_new(
      G_SUBPROCESS_FLAGS_STDOUT_PIPE | G_SUBPROCESS_FLAGS_STDERR_SILENCE, NULL,
      PLAYERCTL, "metadata", "--format",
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
  media->timer = g_timeout_add_seconds(1, read_metadata, media);
  read_metadata(media);
  return media;
}

void wbcffi_deinit(void *instance) {
  Media *media = instance;
  g_source_remove(media->timer);
  g_cancellable_cancel(media->lifetime);
  if (media->art_request)
    g_cancellable_cancel(media->art_request);
}

void wbcffi_update(void *instance) { (void)instance; }

void wbcffi_refresh(void *instance, int signal) {
  (void)signal;
  read_metadata(instance);
}
