# play

Plays a video with its sound, in a window: files that end with `.mp4`.

    play FILE [OPTIONS]

- `Space`: stands still, and goes on
- `Left`, `Right`: five seconds back or further; `Down`, `Up` a minute
- `Home`: from the beginning
- `Escape`: ends

These are the options:

- `--loop`: begins again at the end
- `--scale N`: the window is N times as large as the video
- `--mute`: without sound

It knows video in H.264 and sound in AAC.
