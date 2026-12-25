# deep: folders whose path is longer than what a system takes in one call,
# which is 4,096 bytes on Linux and 1,024 on OMG OS
long=a_folder_with_quite_a_long_name_so_that_not_many_are_needed
path=; for n in 1 2 3 4 5 6 7 8 9 10 11 12 13 14; do path=$path/$long$n; done
for part in 1 2 3 4 5 6 7 8 9; do
    mkdir top$part; cd top$part
    for n in 1 2 3 4 5 6 7 8 9 10 11 12 13 14; do
        echo $part.$n > file; ln -s /nowhere link; mkdir $long$n; cd $long$n
    done
    cd "$HOME"
done
# one below the other, from the last one on
for part in 8 7 6 5 4 3 2 1; do mv top$((part + 1)) top$part$path; done
ls
find top1 | wc -l
find top1 -type f | wc -l
find top1 -type l | wc -l
find top1 -name file | awk '{ if (length($0) > most) most = length($0) } END { print most }'
find top1 -type f -size -1c | wc -l
chmod -R a-w,u+w top1; echo "= $?"
find top1 -type f -perm 0444 | wc -l
find top1 -type f -perm 0644 | wc -l
chown -R "$(id -u)" top1; echo "= $?"
mv top1 else; ls
find else -type l -delete; echo "= $?"
find else | wc -l
find else -name "*_needed7" -prune -o -type f | wc -l
rm -r else/*1; echo "= $?"
rm -r else; echo "= $?"
ls
