#!/usr/bin/env python3
"""Compare the terminal's model with tmux on random text and commands.

    omg --build tests/term/term_test.omg term_test
    python3 tests/term/tmux.py ./term_test SEED COUNT [--show N] [--keep FILE]

Needs tmux (3.4 was used). What differs is shown; --keep adds the cases in
which both agree to FILE, which is how tests/term/tmux.json was made. A few
in a hundred differ: tests/term/README.md says where tmux is not xterm.
"""
import json, os, random, subprocess, sys, tempfile, time

W, H = 40, 12
prog, seed, count = os.path.abspath(sys.argv[1]), int(sys.argv[2]), int(sys.argv[3])
show = int(sys.argv[sys.argv.index('--show') + 1]) if '--show' in sys.argv else 1
keep = sys.argv[sys.argv.index('--keep') + 1] if '--keep' in sys.argv else None
R = random.Random(seed)
ESC, CSI = '\x1b', '\x1b['
WORDS = ['abc', 'hello world', 'x', 'the quick brown fox jumps over it', '0123456789' * 2]
WIDE = ['é', '漢字', 'ａ', '日本語 text', '🙂']
LOOKS = ['0', '1', '2', '3', '4', '7', '9', '22', '23', '24', '27', '29', '31', '44', '39', '49', '97', '103',
         '1;32', '38;5;200', '48;2;1;2;3', '38:2::9:8:7', '']


def num(a=0, b=14):
    return str(R.randint(a, b))


def piece(mode):
    """One word or command. Those are left out in which tmux differs on purpose."""
    k = R.randint(0, 32)
    if k < 7: return R.choice(WORDS)
    if k < 12: return ['\r\n', '\n', '\r', '\b', '\t'][k - 7]
    if k == 12: return CSI + num() + ';' + num(0, 45) + 'H'
    if k == 13: return CSI + num(0, 3) + R.choice('ABCD')
    if k == 14: return CSI + R.choice(['', '0', '1', '2']) + 'J'
    if k == 15: return CSI + R.choice(['', '0', '1', '2']) + 'K'
    if k == 16: return '' if mode['region'] else CSI + num(1, 3) + R.choice('LM') + '\r'
    if k == 17: return CSI + num(1, 6) + R.choice('@PX')
    if k == 18:
        a = R.randint(1, 9)
        return CSI + f'{a};{R.randint(a + 1, 12)}r' if mode['region'] else ''
    if k == 19: return ESC + R.choice('DEM' if mode['second'] else 'DEM78')
    if k == 20: return CSI + num(1, 2) + R.choice('ST')
    if k == 21: return CSI + num(1, 12) + 'd'
    if k == 22: return CSI + num(1, 42) + 'G'
    if k < 25: return CSI + R.choice(['1', '31', '4', '7', '0'] if mode['second'] else LOOKS) + 'm'
    if k == 25: return R.choice(WIDE)
    if k == 26: return CSI + R.choice(['?7l', '?7h', '?7h', '4h', '4l', '4l'])
    if k == 27:
        if not mode['second']: return ''
        mode['on'] = not mode['on']
        return CSI + ('?1049h' if mode['on'] else '?1049l')
    if k == 28: return CSI + R.choice('EF')
    if k == 29: return CSI + num(1, 2) + 'Z'
    if k == 30: return R.choice([ESC + 'H', CSI + '3g', CSI + 'r'])
    if k == 31: return ESC + ']0;title\x07'
    return '' if mode['second'] else CSI + R.choice('su')


cases = []
for i in range(count):
    mode = {'region': R.random() < .5, 'on': False, 'second': R.random() < .3}
    cases.append(''.join(piece(mode) for _ in range(R.randint(3, 30))))

with tempfile.TemporaryDirectory() as folder:
    def put(name, text):
        with open(f'{folder}/{name}', 'wb') as f: f.write(text.encode())

    env = dict(os.environ, TMUX='', LC_ALL='C.UTF-8')

    def tmux(*a):
        r = subprocess.run(['tmux', '-L', f'omg-term-{os.getpid()}', '-f', '/dev/null', *a], capture_output=True, env=env)
        return r.stdout.decode('utf8', 'replace')

    def states(names):
        r = subprocess.run([prog, '--states', *[f'{folder}/{n}' for n in names]], capture_output=True)
        if r.returncode: sys.exit(r.stderr.decode()[-600:])
        return [json.loads(l) for l in r.stdout.decode().split('\n') if l]

    size = ['-d', '-x', str(W), '-y', str(H)]
    tmux('new-session', *size, '-s', 'first', 'sleep 1000')
    tmux('set', '-g', 'status', 'off')
    tmux('set', '-g', 'default-terminal', 'xterm-256color')
    seen = []
    for at in range(0, count, 20):
        some = range(at, min(count, at + 20))
        for i in some:
            put(i, cases[i])
            tmux('new-session', *size, '-s', f's{i}', f'stty raw -echo; cat {folder}/{i}; sleep 100')
        time.sleep(.3)
        for i in some:
            x, y, second = tmux('display-message', '-p', '-t', f's{i}', '#{cursor_x} #{cursor_y} #{alternate_on}').split()
            rows = [r.rstrip() for r in tmux('capture-pane', '-p', '-t', f's{i}').split('\n')[:H]]
            seen.append({'x': int(x), 'y': int(y), 'second': second == '1', 'rows': rows + [''] * (H - len(rows))})
            # its colours come as commands again, and only as those
            put(f'{i}.looks', CSI + '?7l' + tmux('capture-pane', '-p', '-e', '-N', '-t', f's{i}').rstrip('\n').replace('\n', '\r\n'))
            tmux('kill-session', '-t', f's{i}')
    tmux('kill-server')
    mine = states(range(count))
    for i, s in enumerate(states([f'{i}.looks' for i in range(count)])): seen[i]['looks'] = s['looks']

good = []
for i in range(count):
    if seen[i] == mine[i]:
        good.append({'say': cases[i], **seen[i]})
    elif show > 0:
        show -= 1
        print(f'--- {i}: {cases[i]!r}')
        for k in seen[i]:
            if seen[i][k] != mine[i][k]: print(f'{k}\n  tmux {seen[i][k]}\n  omg  {mine[i][k]}')
print(f'seed {seed}: {count - len(good)} of {count} differ')
if keep:
    old = json.load(open(keep)) if os.path.exists(keep) else []
    with open(keep, 'w') as f:
        f.write('[\n' + ',\n'.join(json.dumps(c, ensure_ascii=True) for c in old + good) + '\n]\n')
