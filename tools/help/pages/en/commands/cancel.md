# cancel

Takes back what is not printed yet.

    cancel JOB...
    cancel PRINTER...
    cancel -a

A job is the number that [lp](lp.md) has said, such as `Office-12` or `12`. With the
name of a printer all that waits for it is taken back. The printer stops with a job that
it has begun; a page that is on its way still comes out.

- `-a`: everything that you have printed and that is not done

[lpstat](lpstat.md) lists what waits.
