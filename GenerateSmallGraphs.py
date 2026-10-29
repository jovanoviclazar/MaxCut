#!/usr/bin/env python3
import itertools
import os

OUT = "Instances/small"
os.makedirs(OUT, exist_ok=True)
expected = []


def write(name, n, edges, opt):
    with open(f"{OUT}/{name}.txt", "w") as f:
        f.write(f"{n} {len(edges)}\n")
        for i, j in edges:
            f.write(f"{i} {j} 1\n")
    expected.append((name, n, len(edges), opt))


def path(n):
    return [(i, i + 1) for i in range(1, n)]


def cycle(n):
    return path(n) + [(n, 1)]


def complete(n):
    return list(itertools.combinations(range(1, n + 1), 2))


def complete_bipartite(a, b):
    return [(i, a + j) for i in range(1, a + 1) for j in range(1, b + 1)]


for n in range(2, 16):
    write(f"path_{n}", n, path(n), n - 1)

for n in range(3, 16):
    write(f"cycle_{n}", n, cycle(n), n if n % 2 == 0 else n - 1)

for n in range(2, 16):
    write(f"complete_{n}", n, complete(n), n * n // 4)

for a, b in [(1, 4), (2, 3), (3, 3), (3, 5), (4, 4), (5, 5), (4, 11), (7, 8)]:
    write(f"bipartite_{a}_{b}", a + b, complete_bipartite(a, b), a * b)
