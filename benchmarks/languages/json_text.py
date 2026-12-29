import json

import bench


def run(n):
    rows = []
    for i in range(n):
        rows.append({"id": i, "name": f"item {i}", "tags": ["a", "b\n"], "price": i + 0.5, "ok": i % 3 == 0})
    text = json.dumps(rows, separators=(",", ":"))
    back = json.loads(text)
    total = 0
    for r in back:
        total += r["id"] + len(r["name"]) + len(r["tags"])
    return f"{len(text)} {total}"


bench.finish(run(bench.size(15000)))
