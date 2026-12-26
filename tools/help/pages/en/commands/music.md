# music

Plays music, with a window or without one.

    music [FILE, FOLDER or PLAYLIST...]

Without a name it shows the window. These do without one, whether a window is
open or not:

- `--play [FILE...]`: plays files, folders or playlists; without a name it goes on
- `--toggle`: plays, or holds it
- `--pause`: holds it
- `--next`: the next song
- `--previous`: the beginning of the song, or the one before
- `--louder`, `--quieter`: changes how loud it is
- `--status`: says what is played: the place in the list, the time and the song

Examples:

    music --play ~/Music/Heroes
    music --status

It knows MP3, FLAC, Ogg, Opus, M4A, AAC, WAV and AIFF, and playlists that end
with `.m3u`, `.m3u8` or `.pls`. The program [Music](../programs/music.md) has more.
