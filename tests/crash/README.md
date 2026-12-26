# Files for tests/crash.sh

- `stopped.c` is a program that goes wrong on purpose. `stopped` was made of it with gcc 13:

  ```
  gcc -O1 -fno-pie -no-pie -nostdlib -static -fno-stack-protector -fomit-frame-pointer \
      -fasynchronous-unwind-tables -fcf-protection=none -Wl,--eh-frame-hdr \
      -Wl,--build-id=none -Wl,-z,noseparate-code -o stopped stopped.c
  strip --strip-debug stopped
  ```

- `stopped.core.gz` is what OMG OS had written of it, as `/bin/stopped`, with `ulimit -c unlimited`.
- `stopped.expected` is what `omg-crash read` says to that. gdb finds the same procs.
- `damaged.omg` changes both at random, and reads them.
