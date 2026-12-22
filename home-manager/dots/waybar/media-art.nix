{
  lib,
  runCommandCC,
  pkg-config,
  gtk3,
  curl,
  playerctl,
  waybar,
}:
runCommandCC "waybar-media-art" {
  nativeBuildInputs = [pkg-config];
  buildInputs = [gtk3];
} ''
  mkdir -p "$out/lib"
  $CC -std=c11 -O2 -Wall -Wextra -fPIC -shared \
    -DPLAYERCTL='"${lib.getExe playerctl}"' \
    -DCURL='"${lib.getExe curl}"' \
    -I${waybar.src}/resources/custom_modules/cffi_example \
    $(pkg-config --cflags gtk+-3.0) \
    ${./media-art.c} -o "$out/lib/media-art.so" \
    $(pkg-config --libs gtk+-3.0)
''
