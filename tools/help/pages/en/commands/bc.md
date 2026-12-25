# bc

A calculator with as many digits as you want, and a small language of its
own.

    bc [OPTIONS] [FILE]...

It reads sums, line by line, and says what they are. `scale=20` asks for 20
places behind the point: without it `10/3` is 3. `obase=16` writes numbers
in another base, and `ibase` reads them so. `quit` ends it.

- `-l`: knows `s(x)`, `c(x)`, `a(x)`, `l(x)`, `e(x)` and `j(n,x)`: sine, cosine,
  arc tangent, logarithm, e to a power and Bessel's functions, with 20 places
- `-i`: answers as at a terminal, also when it reads from a pipe
- `-q`: leaves the greeting out
- `-s`: only what POSIX has
- `-w`: warns of what POSIX does not have
- `-e TEXT`: a sum on the command line
- `-f FILE`: the same as FILE without it
- `-h`: without effect

There are variables, lists (`a[3]`), `if`, `while`, `for` and functions:

    define f(n) {
        if (n < 2) return 1
        return n * f(n - 1)
    }
    f(100)

## Examples

    echo '2^200' | bc
    bc -l -e 'scale=50; 4*a(1)'

See also [expr](expr.md), and the program Calculator on the desktop.
