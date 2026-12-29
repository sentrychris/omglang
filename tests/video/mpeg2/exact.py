"""How far the transform of tools/video/mpeg2.omg is from the exact formula: python3 exact.py (needs numpy).

It follows IEEE 1180: 10,000 blocks of random samples for each range are turned into numbers and back. In brackets
stands what is allowed. The sums here are those of the decoder, written plainly; mpeg2_test.omg
looks that the decoder has the same results as these."""
import numpy as np

WAVES = [0, 45451, 42813, 38531, 32768, 25746, 17734, 9041]


def tables():
    whole = np.zeros((8, 8), np.int64)
    exact = np.zeros((8, 8))
    for u in range(8):
        for x in range(8):
            exact[u][x] = (np.sqrt(1 / 8) if u == 0 else 0.5) * np.cos((2 * x + 1) * u * np.pi / 16)
            turn, sign = (2 * x + 1) * u % 32, 1
            if turn > 16:
                turn = 32 - turn
            if turn > 8:
                turn, sign = 16 - turn, -1
            whole[u][x] = 32768 if u == 0 else 0 if turn == 8 else sign * (32768 if turn == 0 else WAVES[turn])
    return whole, exact


def ours(whole, blocks):
    columns = np.einsum("vy,nvu->nyu", whole, blocks) + 128 >> 8
    return np.einsum("ux,nyu->nyx", whole, columns) + (1 << 24) >> 25


def main():
    whole, exact = tables()
    random = np.random.default_rng(1180)
    good = True
    for low, high in ((-256, 255), (-5, 5), (-300, 300)):
        for sign in (1, -1):
            samples = random.integers(low, high + 1, (10000, 8, 8)) * sign
            blocks = np.rint(np.einsum("vy,ux,nyx->nvu", exact, exact, samples.astype(float)))
            blocks = np.clip(blocks, -2048, 2047).astype(np.int64)
            right = np.floor(np.einsum("vy,ux,nvu->nyx", exact, exact, blocks.astype(float)) + 0.5)
            off = np.clip(ours(whole, blocks), -256, 255) - np.clip(right, -256, 255)
            told = [("largest", abs(off).max(), 1), ("square, worst place", (off**2).mean(0).max(), 0.06),
                    ("square", (off**2).mean(), 0.02), ("mean, worst place", abs(off.mean(0)).max(), 0.015),
                    ("mean", abs(off.mean()), 0.0015)]
            good = good and all(value <= most for _, value, most in told)
            print(f"{low} to {high}, times {sign}: " + ", ".join(f"{name} {value:.5g} ({most})" for name, value, most in told))
    good = good and not ours(whole, np.zeros((1, 8, 8), np.int64)).any()
    print("as good as IEEE 1180 asks for" if good else "NOT as good as IEEE 1180 asks for")
    raise SystemExit(0 if good else 1)


main()
