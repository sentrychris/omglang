# lpstat

Says what waits to be printed, and how the printers are.

    lpstat [OPTIONS] [PRINTER | JOB]...

Without options it lists your print jobs that are not done yet.

- `-W WHICH`: `completed` are those of the last day that are done, `all` both
- `-l`: more about each
- `-p`: what each printer does, and what is wrong with it
- `-d`: the usual printer
- `-a`: which printers take print jobs
- `-v`: the addresses of the printers
- `-e`: the names of all printers, also those on this network that are not in your list
- `-o`: the print jobs, beside something else
- `-s`: the usual printer and the addresses
- `-t`: everything
- `-r`: says that printing works, for programs that ask

See also [lp](lp.md) and [cancel](cancel.md).
