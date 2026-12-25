#!/bin/bash
# What the scripts here need from outside: do.sh DIR WHAT
DIR=$1
BIN="$(dirname "$0")"
toml="$DIR/home/.config/omg/desktop.toml"
# as an editor does it, so that nobody reads half a file
settings() {
    cat > "$toml.new" && mv "$toml.new" "$toml"
}
case $2 in
    other) exec "$BIN/other" Other 200 100 AA4422 "$DIR/other" ;;
    many) exec "$BIN/many" ;;
    backup) exec "$BIN/notify-send" Backup "All 214 files are safe." ;;
    later) exec "$BIN/notify-send" Later ;;
    speak) exec "$BIN/speak" "$DIR/spoken" ;;
    full) exec "$BIN/full" ;;
    deaf) exec "$BIN/deaf" ;;
    dark)
        settings <<< 'theme = "dark"
scale = 1.5
clock = "12"
wallpaper = "#204060"
pinned = ["echo"]' ;;
    picture)
        settings <<< "wallpaper = \"$DIR/half.png\"
pinned = [\"echo\"]" ;;
    wrong)
        settings <<< 'theme = "pink"
pinned = ["echo", "nobody"]
colour = 3' ;;
    program)
        sed -e 's/^Name=.*/Name=Echo two/' "$DIR/data/applications/echo.desktop" > "$DIR/data/applications/two.desktop"
        settings <<< 'pinned = ["two"]' ;;
    german)
        settings <<< 'theme = "dark"
scale = 2.0
layout = "de"
pinned = ["echo"]' ;;
    french)
        settings <<< 'layout = "fr"
pinned = ["echo", "paint"]' ;;
    russian)
        settings <<< 'layout = "ru"
pinned = ["echo"]

[keys]
p = "paint"' ;;
    install)
        printf '[Desktop Entry]\nType=Application\nName=Settings\nExec=%s/settings %%f\n' "$BIN" > "$DIR/data/applications/settings.desktop"
        settings <<< 'pinned = ["settings"]' ;;
    tone) echo $$ > "$DIR/tone.pid"; exec "$BIN/tone" 60 ;;
    quiet) kill "$(cat "$DIR/tone.pid")" ;;
    silence) kill "$(cat "$DIR/pulse.pid")" ;;
    kill) kill -9 "$(cat "$DIR/pid")" ;;
esac
