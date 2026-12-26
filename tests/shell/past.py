#!/usr/bin/env python3
"""past.py OMG SEED words|lines: make up a history and lines with `!!`, `!$`,
`^old^new` in them, and compare what our shell makes of them with bash."""
import os
import random
import subprocess
import sys
import tempfile

PARTS = ['a', 'bc', 'foo.txt', '/usr/lib/x.tar.gz', '12', '2', '-l', '$x', '$(ls -l)', '`w x`', '"q r"', "'s t'",
         '\\ ', '>', '<', '>>', '2>&1', '2>', '&&', '||', '|', ';', '&', '&>', '(', ')', '<<', '<<<', '>&2', 'a=b',
         'é', '=', '{', '}', '*', '[a]', '\\"', 'a"b c"d', "x'y z'w", '>|', ';;', '$', '$(a (b) c)', '%']
EVENTS = ['!!', '!-2', '!3', '!foo', '!ls', '!?txt?', '!?lib', '!12', '!-40', '!399', '!zz', '!', '!$', '!^', '!*',
          '!:1', '!x.c']
WORDS = ['', '', '', ':0', ':1', ':$', ':^', ':*', '$', '^', '*', ':1-2', ':2-', ':2*', ':-1', ':%', ':1-$', ':12', '%']
CHANGES = ['', '', '', '', ':h', ':t', ':r', ':e', ':p', ':s/a/b/', ':s/o/0', ':gs/a/&&/', ':&', ':g&', ':s,l,/,', ':q',
           ':as/x/\\//', ':s/a//', ':t:r']
AROUND = ['', ' ', 'echo ', '"', "'", '\\', 'a', '[', ']', '=', '(', ';', '|', ' # ', 'x ', 'b"', '!', '{', 'é']

BASH = r'''
set -o history; history -c
while IFS= read -r l; do history -s -- "$l"; done < "$1"
set +o history; set -H
while IFS= read -r l; do if out=$(history -p "$l" 2> /dev/null); then echo "0|$out"; else echo "1|"; fi; done < "$2"
'''
OURS = '''
import "%s/tools/shell/past.omg" as past
import "std/str" as str
proc lines(file) { return str.split(read_file(file)[:-1], "\\n") }
alloc history := lines(args[1])
for l in lines(args[2]) {
    alloc r := past.expand(history, l)
    emit r.wrong != "" ? "1|" : "0|" + r.text
}
'''


def main():
    omg, seed, kind = sys.argv[1:]
    rnd = random.Random(int(seed))

    def command():
        text = rnd.choice(['a', 'foo', 'ls', 'x.c'])
        for _ in range(rnd.randint(1, 6)):
            text += rnd.choice([' ', ' ', ' ', '', '  ']) + rnd.choice(PARTS)
        return text.rstrip(' ')

    def line():
        if rnd.random() < .05:
            return '^' + rnd.choice(['a', 'foo', 'l', 'zz', '/']) + '^' + rnd.choice(['b', '', '&&', 'x y']) + \
                rnd.choice(['', '^', '^ c', '^:p'])
        text = ''
        for _ in range(rnd.randint(1, 3)):
            text += rnd.choice(AROUND)
            if rnd.random() < .8:
                text += rnd.choice(EVENTS) + rnd.choice(WORDS) + rnd.choice(CHANGES)
            text += rnd.choice(AROUND)
        return text

    history = [command() for _ in range(400)]
    if kind == 'words':
        lines = ['!%d:%d' % (i, j) for i in range(1, 401) for j in range(9)]
    else:
        lines = [line() for _ in range(3600)]
    root = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
    with tempfile.TemporaryDirectory() as d:
        for name, what in (('h', history), ('l', lines)):
            with open(d + '/' + name, 'w') as f:
                f.write('\n'.join(what) + '\n')
        with open(d + '/ours.omg', 'w') as f:
            f.write(';;;omg\n' + OURS % root)
        with open(d + '/bash.sh', 'w') as f:
            f.write(BASH)

        def ask(*command):
            out = subprocess.run([*command, d + '/h', d + '/l'], stdin=subprocess.DEVNULL, capture_output=True, text=True)
            return out.stdout.split('\n')[:-1]
        ours, theirs = ask(omg, d + '/ours.omg'), ask('bash', '--norc', d + '/bash.sh')
    if not len(ours) == len(theirs) == len(lines):
        sys.exit('answers are missing: %d and %d for %d lines' % (len(ours), len(theirs), len(lines)))
    differ = 0
    for text, a, b in zip(lines, ours, theirs):
        if a != b:
            differ += 1
            print('%s\n  ours: %s\n  bash: %s' % (text, a, b))
    print('%d lines, %d differ' % (len(lines), differ))


main()
