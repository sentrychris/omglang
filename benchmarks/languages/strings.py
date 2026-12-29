import bench


def run(n):
    lines = []
    for i in range(n):
        lines.append(f"line {i}: the quick brown fox, number {i * 7 % 1000}")
    text = "\n".join(lines)
    words = 0
    upper = 0
    for line in text.split("\n"):
        words += len(line.split(" "))
        up = line.upper()
        if up.endswith("7"):
            upper += 1
    digits = 0
    for c in text:
        if c >= "0" and c <= "9":
            digits += 1
    return f"{len(text)} {words} {upper} {digits}"


bench.finish(run(bench.size(40000)))
