# 69. The high tones of HE-AAC are in the repository and in no build by default

2026-12-29. Accepted. Decided by the coordinator of the agents, as the careful choice. The owner of OMG was told and has
not decided it: they can still choose to include it, and then only the last part of this page is work.

## Context

Radio on the web, and films and songs with little room for sound, are often in HE-AAC. In such a file is AAC with the lower half of the
pitches, and beside it a few hundred bytes a second that say how to make the upper half (SBR), and in version 2 also how to make
two channels of one (PS). OMG played the lower half, and it sounded dull.

The patents on AAC are licensed, and those on the upper half are younger than those on plain AAC, which OMG has decoded from the
beginning. What was found about them, with sources, is in [the guide](../10-video.md#patents). It is no legal advice.

## Decision

As with H.265 ([ADR 43](0043-h265-is-left-out-of-builds.md)):

- The code is in the repository, in files of its own: `tools/video/heaac.omg`, `sbr.omg`, `sbrtables.omg` and `ps.omg`.
- Builds and images of OMG OS, and releases, have it only if somebody turns it on.
- To turn it on, somebody builds one program: `omg-sound-heaac` from `tools/audio/heaac.omg`. The music player and the film player look for
  it beside themselves and in `PATH` (`tools/audio/beside.omg`), and start it for such files. If it is not there they play the
  lower half as before, and nothing is said about it.

## Why not something else

- **Include it.** That is quickly done later, and cannot be taken back once it was given away.
- **Do not write it.** Whoever may use it would have to live with dull sound, and the last part of what films need would stay open.
- **A switch.** Then every copy has the decoder in it, switched off.

## Consequences

- Nothing else may import the four files. The suite `heaac` looks for that, and builds the program to test it.
- `tools/video/aac.omg` knows where the extra layer begins and steps over it, and can say whether a packet has one. It
  does not know what is in it.
- `tools/os/build_os.omg` and the release scripts must not name the program.
- If the owner includes it: let `tools/audio/m4a.omg` and `packets.omg` call `heaac.omg` instead of `beside.omg`, and take the check out of the
  suite. The decoder gives the same numbers either way.
