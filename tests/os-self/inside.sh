# Runs inside the machine, started by /bin/init (self.toml). The repository is in /repo.
# What this says to the kernel's log appears on COM1, where tests/os-self.sh reads it.
say() { echo "test: $*" > /dev/kmsg; }

# Programs know the path of their source, for tracebacks. So the repository gets the path
# that it has where the test runs, and the results can be compared.
where=$(cat /check/where)
mkdir -p "${where%/*}"
mv /repo "$where"
cd "$where" || exit 1

# What only a kernel can say: memory that programs find by a number, and giving up rights.
for test in segments confine; do
    mkdir "/work/$test"
    if omg "/check/process/${test}_test.omg" "/work/$test" omg "/check/process/${test}_test.omg" > "/work/$test.log" 2>&1; then
        say "$test: $(tail -n 1 "/work/$test.log")"
    else
        tail -n 5 "/work/$test.log" > /dev/kmsg
    fi
done

if omg --build "$where/src/omg.omg" /work/omg > /work/omg.log 2>&1; then
    say "the compiler is built"
else
    tail -n 5 /work/omg.log > /dev/kmsg
fi
# From here on that one is used, not the one that came with the disk.
mv /work/omg bin/omg
if bin/omg "$where/tools/os/build_os.omg" /work/next > /work/next.log 2>&1; then
    say "the disk is built"
else
    tail -n 5 /work/next.log > /dev/kmsg
fi
say done
poweroff
