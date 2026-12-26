# 43. H.265 is in the repository and in no build by default

2026-12-26. Accepted. Decided by the owner of OMG.

## Context

iPhones and many cameras write their films in H.265 (HEVC) and their photos as HEIC,
which is one picture of H.265. Without a decoder the film player has only the sound of such
films, and the picture viewer cannot open the photos.

Patents on H.265 are licensed actively, also for programs. What was found about it, with
sources, is in [the guide](../10-video.md#patents). It is no legal advice.

## Decision

The owner chose one of three ways: include it like H.264, do not write it, or write it and
leave it out by default. The last one was chosen.

- The code is in the repository, in files of its own: `tools/video/h265*.omg`,
  `tools/video/heic.omg` and `tools/draw/heif.omg`.
- Builds and images of OMG OS, and releases, have it only if somebody turns it on.
- To turn it on, somebody builds two programs: `omg-films-hevc` from
  `tools/apps/films/hevc.omg`, and `omg-pictures-heic` from `tools/apps/pictures/heic.omg`. The film
  player and the picture viewer look for them beside themselves and in `PATH`, and start
  them for such files. If they are not there, the player says that it cannot show the pictures.

## Why programs of their own

A switch for the compiler or in the settings would put the decoder into every copy, switched
off. With programs of their own, what is given away does not contain it, and anybody can see
that: the names are in one place, and the texts of its errors are in no other program.

## Consequences

- Nothing else may import `h265*.omg` or `heic.omg`. `heif.omg` may be imported: it only
  says what is in a file and decodes nothing.
- `tools/os/build_os.omg` and the release scripts must not name the two programs.
- The suite `h265` builds them to test them, and throws them away.
- The other decoders stay as they are. AV1's makers give their patents free of charge if the
  text of their licence lies beside the program. Since 26 December 2026 it does, by decision of
  the owner of OMG: `tools/video/AV1-PATENTS.txt`, and on the disk of OMG OS
  `/usr/share/licenses/av1/PATENTS.txt`.
