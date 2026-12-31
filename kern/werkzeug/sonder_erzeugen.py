"""Erzeugt lib/src/sonder_zahlen.dart: Tschebyscheff-Koeffizienten der Bessel- und Struve-Funktionen.
Selbst gerechnet mit mpmath (45 Stellen), keine Tabellen aus fremden Programmen.  Aufruf: python sonder_erzeugen.py > ../lib/src/sonder_zahlen.dart

Klein (x <= 8): Veraenderliche u = (x/8)^2. Gross (x > 8): u = (8/x)^2. Jeweils t = 2u - 1 in -1..1."""
from mpmath import mp, mpf, besselj, bessely, struveh, sqrt, pi, cos, sin, log, chop

mp.dps = 45
X = mpf(8)


def koeff(f, n=64, grenze=mpf(10) ** -18):
    kn = [cos(pi * (k + mpf(1) / 2) / n) for k in range(n)]
    fv = [f((t + 1) / 2) for t in kn]
    c = [2 * sum(fv[k] * cos(pi * j * (k + mpf(1) / 2) / n) for k in range(n)) / n for j in range(n)]
    c[0] /= 2
    m = max(abs(x) for x in c)
    while abs(c[-1]) < grenze * m:
        c.pop()
    return c


def klein(g, null=None):
    def f(u):
        x = X * sqrt(u)
        return g(x if x > mpf(10) ** -12 else mpf(10) ** -12)
    return koeff(f)


def gross(g):
    return koeff(lambda u: g(X / sqrt(u)))


def pq(n):
    chi = lambda x: x - (2 * n + 1) * pi / 4
    P = lambda x: sqrt(pi * x / 2) * (besselj(n, x) * cos(chi(x)) + bessely(n, x) * sin(chi(x)))
    Q = lambda x: x * sqrt(pi * x / 2) * (bessely(n, x) * cos(chi(x)) - besselj(n, x) * sin(chi(x)))
    return P, Q


P0, Q0 = pq(0)
P1, Q1 = pq(1)
T = {
    "j0k": klein(lambda x: besselj(0, x)),
    "j1k": klein(lambda x: besselj(1, x) / x),
    "y0k": klein(lambda x: bessely(0, x) - 2 / pi * log(x) * besselj(0, x)),
    "y1k": klein(lambda x: (bessely(1, x) - 2 / pi * (log(x) * besselj(1, x) - 1 / x)) / x),
    "p0g": gross(P0), "q0g": gross(Q0), "p1g": gross(P1), "q1g": gross(Q1),
    "kolbenRk": klein(lambda x: (1 - 2 * besselj(1, x) / x) / x ** 2),
    "h1k": klein(lambda x: struveh(1, x) / x ** 2),
    "h1g": gross(lambda x: (struveh(1, x) - bessely(1, x)) * pi / 2),
}
print("// Erzeugt mit werkzeug/sonder_erzeugen.py, nicht von Hand aendern.")
for k, c in T.items():
    print(f"const {k} = <double>[" + ", ".join(repr(float(x)) for x in c) + "];")
