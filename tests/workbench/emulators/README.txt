Tools of the thread "Speed up GB, GBC and GBA games" (2026-12-26). Paths inside expect /tmp/w and /tmp/roms.
buildn16.sh, buildc.sh   build run_rom through C (clang)      arm.sh, mkarm.sh  count ARM instructions in QEMU
su16.sh                  mGBA's suite, failures beside mGBA    jsm.sh            jsmolka's tests
sweep.sh, gbsweep.sh     free games: pictures; cmp.py compares two directories of them; sheet.py makes one picture of many
py/phase.py              finds the picture that differs again at a nearby moment (other timing, same drawing)
py/firstdiff.py          the first picture that differs
cf/, cg/                 random orders to cartridge chips: beside SameBoy, beside mGBA
bc/                      how long BIOS calls take, beside mGBA
The runner of the Game Boy test ROMs is in the repository now: tests/gb/test_roms.py
var.sh NAME GROUPS EDIT  mGBA's suite with a changed core, built to machine code in a second; par.sh/one.sh: the same with numbers
                         that are tried out by hundreds (this is how the timer rules were found); varlog.sh: with a log of timers and SWIs
py/sudiff.py, py/sul.py  what of the suite fails here and in mGBA, by test
bs/phase.omg             a BIOS call at each moment of a line must take the same time
af/                      random ARM and THUMB programs beside mGBA (expects /tmp/w/af): GEN=gen5.py cmp5.sh SEED COUNT, gen6.py has interrupts;
                         why.sh says which register differs, st.c/ost.omg/fd.py which instruction, shrink.omg makes a program small
ap/                      random GBA screens: ref.c makes them and mGBA's pictures, plain.c draws them dot by dot from the description of the
                         hardware (the judge where mGBA differs), our.omg draws ours; m3.sh KIND COUNT SEED (letters: t mode 0, p bitmaps, o sprites,
                         a affine, w windows, m mosaic, b blending, h many sprites on few lines, x odd values, z no backgrounds from sprite memory)
gp/                      random GB and GBC screens beside SameBoy: mkref.sh gpref.c gp/ref builds the reference; m.sh KINDS COUNT SEED (c Color, d first
                         Game Boy, r registers change after each line, q no WX 0); st.py says what the registers were where a picture differs
gsweep.sh BIN EVERY [FRAMES] [SHOW]   the sound of GBA games beside mGBA (gsnd/, py/gsegs.py); py/seg.py, env.py, band.py, wave.py: where one game differs
gs/                      random notes on the GBA's four Game Boy channels beside mGBA: m.sh KINDS COUNT SEED (p q w n, a all), cmp1.sh; ev.py NAME.gba CASE
                         shows the writes; wscan.py which bank of the wave memory is heard. player.s: clang --target=armv4t-none-eabi, llvm-objcopy

al/: random GBA screens whose registers DMA changes after every line.
  ref.c (mGBA: gcc -O2 -w -o ref ref.c -lmgba), our.omg (our core), plain.c (dot by
  dot from the description; H=1 in the environment for the rules of the hardware).
  m.sh "KIND:GROUP ..." COUNT SEED; the kind needs the letter w for windows, b for
  blending, m for mosaic, a for turned backgrounds, o for sprites.
vid/: the seven pictures in the video tests of mGBA's suite. vid.omg ROM 13 TEST 0 OUT
  saves ours (OUT.a.ppm) and the console's (OUT.b.ppm); vd.py counts the dots that
  differ; refvid.c does the same in mGBA (G=13 T=TEST in the environment).

sg/: random orders to the Super Game Boy beside SameBoy. mkrom.omg makes base.gb from
  prog.asm, b.sh builds ref.c (SameBoy), ./ref SEED COUNT t.bin, ./our t.bin 380 (the
  address of `done`), show.py t.bin K lists the orders of case K, st.omg tries saved
  states. refsg.c and hb.sh play the free games in both, sgc.py compares them.

Added on 2026-12-26, later:
py/hf.py N        after gsweep.sh: games with more hiss or clicks than in mGBA (energy from 9 to 15 kHz). mGBA is 5 dB
                  duller everywhere; more than 8 dB is worth a look.
py/envs.py GAME   how loud each half second is in both.   py/lag.py GAME 0.1 20 8000 FROM TO   how far apart the two are, piece by piece
states/st.omg, sa.omg    states at odd moments, Game Boy and GBA: does going on from them give the same pictures
states/mk.omg, ld.omg, one.sh   states of an old core (old/gba_core.omg) loaded into the new one

Added on 2026-12-26, for the second round:
ch/   random cheats: gen.c writes GBA cheats and what libmgba does with them, cmp.omg does the same with tools/gb/cheats.omg, five.sh SEED runs
      7,500 of them; cls.omg: which device a list is taken for. gg.c, gg.omg: Game Boy codes beside SameBoy.
ob/   loop.omg makes GBA programs that wait for what a DMA left on the bus (all lengths, ARM and THUMB); ref.c plays them in mGBA.
os/   gen.omg makes Game Boy programs that read switched-off save memory in all ways; ref.c plays them in SameBoy. ss.c: same-suite in SameBoy's models.
bw/   gen.omg: what BIOS calls leave in the registers; ref.c the same in mGBA. `names` are the calls.
fk/   flick.omg GAME...: how many dots alternate with every picture, and for how long. show.omg: the picture before and after mixing.
      cost.omg N HOW: blend.next alone, to count its instructions.
sg/   b3.sh, ref3.c, our3.omg: random frames of the Super Game Boy beside SameBoy: ./ref3 SEED COUNT f.bin, ./our3 f.bin 380.
fr/   frames.omg OUTDIR GAME...: which games send a frame. refsgb.c and cmpf2.py: pictures with the frame beside SameBoy
      (run_rom GAME N --play --frame --dmg --raw --shot N FILE).
zz_shot.omg   pictures of windows of the desktop's program without a screen; has to lie in tests/gameboy while it is built.

Added on 2026-12-26, at the end. The repository has the cleaned-up form of the most useful ones: tests/gb/beside (games with random
buttons beside SameBoy and mGBA) and tests/gb/moments.omg (what is seen at each moment of a line).
ga/   the same for GBA with more to look at: go.sh SEED FRAMES EVERY GAME..., nr.sh (finds pictures that are only earlier or later),
      one.sh and v.sh keep the pictures.
cb/   two consoles with a cable: pair.omg (ours), refpair.c (two SameBoys); solo*.omg and refpair with NOCABLE=1 play one game;
      rn.sh SEED FRAMES SHOTS GAME... does it for many. two.sh, twon.sh: the desktop program with a second window, from a script.
dma/  gen.py, gen2.py make Game Boy programs that begin a DMA in the middle of a picture; cmp.sh SEED COUNT gb|gbc plays them in both.
mom/  all.sh: tests/gb/moments.omg beside SameBoy, also as pictures (pic.omg, dp.py, row.py).
im/   a GBA program with interrupts inside of interrupts and BIOS calls; b.sh builds it, our.omg and ref.c (mGBA) play it. mb.py: which
      files are made to be sent over the cable (.mb).
try.sh PATTERN, full.sh: test ROMs that got worse against a list of an earlier run. scc.py: which procs call each other in a circle.
