# The file manager's tests

`tests/files.sh` builds and runs `files_test.omg`, which tests
[`tools/apps/files/`](../../tools/apps/files/README.md) without a window.
It writes only into the folders it is given.

- **The parts one by one**: paths, the bin, jobs with every answer to
  their questions and each of them taken back, kinds of files, programs
  that open them, and the search. Jobs and searches are tested twice, in
  this process and in one of their own.
- **A process that stands still** (halted with STOP, as if its disk did
  not answer), one that is killed, and one that nobody listens to any
  more: the window goes on, and no half of a file is left.
- **What another program changes in the folder** that is shown is seen at
  once, on Linux: a file that grows too, of which the time of the folder
  says nothing, and a folder that was deleted and made again. When
  `omg-watch` ends, or is not there, it looks from time to time.
- **Jobs at random**, 700 of them: copying, moving and throwing away in
  small trees of files, with questions answered at random, some stopped
  in the middle, and some in folders that are closed for writing (unless
  the tests run as root, who may write everywhere). After each job every
  file that was there must be there still, in the tree or in the bin, no
  unfinished copy may be left, and the tree must be what a simple model
  of the job says. Taking the job back must give the tree as it was.
- **The whole window**, with the keys and the mouse of a user, who also
  drags files about.
- **How it looks.** `pictures.txt` has the checksums of three pictures.
  After a change that is meant to be seen, look at the pictures, which
  the test program saves in the folder it is given, and put the new
  numbers there.
- **A user who does anything**, 2,000 times, and 1,000 times with a
  second process, with the same demand: no
  file is lost that was not deleted for good, and the picture that was
  drawn piece by piece is the one that is drawn at once. This user is
  held in a folder of the test (`Fenced`); keep it so.
- **The program itself**, on a display, where Xvfb is installed.

Moving between two disks needs a second one. On Linux the suite takes
`/dev/shm`, where that is another disk than the one with the tests.

For a longer hunt:

```sh
bin/omg --build tests/files/files_test.omg files_test
OMG_FONTS=tools/draw/fonts ./files_test FOLDER OTHER --random SEED JOBS
OMG_FONTS=tools/draw/fonts ./files_test FOLDER --user SEED STEPS
```

With an even seed a second process does the work. Run it as somebody who is not root, too: only then do jobs fail in the
middle.
