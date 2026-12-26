import random
import sys

n = int(sys.argv[1])
rng = random.Random(42)

def matrix(fn):
    return [[fn(i, j) for j in range(n)] for i in range(n)]

def pack(values, bits):
    return format(sum((v % (1 << bits)) << (i * bits)
                      for i, v in enumerate(values)), 'x')

def draw():
    return matrix(lambda i, j: rng.randint(-128, 127))

def constant(x):
    return matrix(lambda i, j: x)

identity = matrix(lambda i, j: int(i == j))
cases = [(draw(), identity), (constant(-128), constant(-128)),
         (constant(-128), constant(127)), (draw(), constant(0))]
cases.extend((draw(), draw()) for _ in range(100))
for a, b in cases:
    for t in range(3*n-2):
        left = [a[i][t-i] if 0 <= t-i < n else 0 for i in range(n)]
        top = [b[t-j][j] if 0 <= t-j < n else 0 for j in range(n)]
        print(pack(left, 8), pack(top, 8))
    c = matrix(lambda i, j: sum(a[i][k]*b[k][j] for k in range(n)))
    print(pack(sum(c, []), 32))
