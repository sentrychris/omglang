# Tests of the system monitor and the log viewer

`tests/monitor.sh` builds and runs `monitor_test.omg`, which tests
[`tools/apps/monitor/`](../../tools/apps/monitor/README.md) and
[`tools/apps/logs/`](../../tools/apps/logs/README.md) without a window,
as the [toolkit's tests](../ui/README.md) do.

- **What the monitor reads.** The test writes a `/proc` of its own, and
  another one a second later, with numbers whose differences are easy to
  work out by hand. It has processes with names such as `) R 1 (`, a
  process that ends, one whose number is given to another, a network
  card that counts from 0 again, partitions, a system that lacks most
  files, and files that are cut off.
- **What the log viewer reads.** Lines that are written in two parts,
  logs that get another name while they are read (with a new one that is
  shorter, longer or empty), colours for terminals, what is no UTF-8.
- **Both windows**, with keys and buttons. Nothing is ended: the test
  only writes down what would have been.
- **The line of a graph**, pixel by pixel.
- **Somebody who presses anything**, 1,500 times, while processes come
  and go and logs grow. Every fifth time the pictures are compared with
  ones that are drawn anew. For a longer hunt:

  ```sh
  bin/omg --build tests/monitor/monitor_test.omg monitor_test
  OMG_FONTS=tools/draw/fonts ./monitor_test FOLDER --random SEED STEPS
  ```

  Where omg builds through C, the suite builds without optimisation and
  passes `--quick`, which makes that 150 times.

- **This machine**, where it has a `/proc` (`--real`): a program that
  keeps a processor busy is started, seen, and ended with what the End
  button uses.
- **The programs themselves**, on a display (Windows, or Linux with
  Xvfb): they open their windows and go on running.
