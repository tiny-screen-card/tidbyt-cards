"""
Applet: Prime
Summary: A prime number on trial
Description: A new prime number every 15 minutes, from 2 digits to 30. Divisors attack it one by one and fail. Then its neighbourhood is drawn as an Ulam spiral with every other prime lit, and two true facts about it.
Author: tiny-screen-card
"""

load("math.star", "math")
load("render.star", "render")
load("schema.star", "schema")
load("time.star", "time")

WHITE = (240, 244, 250)
BLACK = (0, 0, 0)
GOLD = (255, 208, 70)
DIGITS = "0123456789abcdef"

# A 5 x 7 font, codes 32 to 126: five columns each as two hex digits, lowest bit at the top.
FONT = (
    "000000000000005F00000007000700147F147F14242A7F2A12231308646236495620500008070300001C2241000041221C00" +
    "2A1C7F1C2A08083E080800807030000808080808000060600020100804023E5149453E00427F400072494949462141494D33" +
    "1814127F1027454545393C4A49493141211109073649494936464949291E0000140000004034000000081422411414141414" +
    "004122140802015909063E415D594E7C1211127C7F494949363E414141227F4141413E7F494949417F090909013E41415173" +
    "7F0808087F00417F41002040413F017F081422417F404040407F021C027F7F0408107F3E4141413E7F090909063E4151215E" +
    "7F09192946264949493203017F01033F4040403F1F2040201F3F4038403F631408146303047804036159494D43007F414141" +
    "0204081020004141417F04020102044040404040000307080020545478407F284444383844444428384444287F3854545418" +
    "00087E090218A4A49C787F0804047800447D40002040403D007F1028440000417F40007C047804787C080404783844444438" +
    "FC1824241818242418FC7C08040408485454542404043F44243C4040207C1C2040201C3C4030403C44281028444C9090907C" +
    "4464544C440008364100000077000000413608000201020402"
)

def whole(v):
    """The nearest whole number; halves go to the even one."""
    low = int(math.floor(v))
    part = v - low
    return low + 1 if part > 0.5 or (part == 0.5 and low % 2 == 1) else low

def mix(a, b, k):
    k = max(0.0, min(1.0, k))
    return tuple([whole(a[i] + (b[i] - a[i]) * k) for i in range(3)])

def hsv(h, s, v):
    i = int(h * 6.0)
    f = h * 6.0 - i
    p, q, t = v * (1.0 - s), v * (1.0 - s * f), v * (1.0 - s * (1.0 - f))
    rgb = [(v, t, p), (q, v, p), (p, v, t), (p, q, v), (t, p, v), (v, p, q)][i % 6]
    return tuple([int(c * 255) for c in rgb])

def chance(seed):
    """A small random-number maker: a list holding its state, for roll()."""
    return [(seed * 1103515245 + 12345) % 2147483648]

def roll(state, n):
    """The next random whole number from 0 to n - 1."""
    state[0] = (state[0] * 1103515245 + 12345) % 2147483648
    return (state[0] >> 8) % n

def blank():
    return [[None] * 64 for _ in range(32)]

def dot(grid, x, y, col):
    if x >= 0 and x < 64 and y >= 0 and y < 32:
        grid[y][x] = col

def rect(grid, x0, y0, x1, y1, col):
    x0, y0, x1, y1 = int(x0), int(y0), int(x1), int(y1)
    for y in range(max(0, y0), min(31, y1) + 1):
        for x in range(max(0, x0), min(63, x1) + 1):
            grid[y][x] = col

def wipe(grid, y0, y1):
    """Clear whole rows."""
    for y in range(y0, y1 + 1):
        grid[y] = [None] * 64

def outline(grid, x0, y0, x1, y1, col):
    rect(grid, x0, y0, x1, y0, col)
    rect(grid, x0, y1, x1, y1, col)
    rect(grid, x0, y0, x0, y1, col)
    rect(grid, x1, y0, x1, y1, col)

def line(grid, x0, y0, x1, y1, col):
    x, y, x1, y1 = int(x0), int(y0), int(x1), int(y1)
    dx, dy = abs(x1 - x), abs(y1 - y)
    sx = 1 if x1 >= x else -1
    sy = 1 if y1 >= y else -1
    wide = dx > dy
    n, small_step = (dx, dy) if wide else (dy, dx)
    e = 2 * small_step - n
    for _ in range(n):
        dot(grid, x, y, col)
        if e >= 0 and small_step:
            if wide:
                y += sy
            else:
                x += sx
            e -= 2 * n
        e += 2 * small_step
        if wide:
            x += sx
        else:
            y += sy
    dot(grid, x1, y1, col)

def columns(ch):
    at = (ord(ch) - 32) * 10
    return [int(FONT[at + i * 2:at + i * 2 + 2], 16) for i in range(5)]

def text(grid, x, y, s, col):
    """6 dots per character."""
    for ch in s.elems():
        for i, column in enumerate(columns(ch)):
            for j in range(8):
                if (column >> j) & 1:
                    dot(grid, x + i, y + j, col)
        x += 6

def big(grid, x, y, s, col, edge = False):
    """Double size, 12 dots per character. `edge` adds a dark rim, to read over a picture."""
    dots = []
    for n, ch in enumerate(s.elems()):
        for i, column in enumerate(columns(ch)):
            for j in range(8):
                if (column >> j) & 1:
                    dots.append((x + n * 12 + i * 2, y + j * 2))
    if edge:
        for px, py in dots:
            rect(grid, px - 1, py - 1, px + 2, py + 2, BLACK)
    for px, py in dots:
        dot(grid, px, py, col)
        dot(grid, px + 1, py, col)
        dot(grid, px, py + 1, col)
        dot(grid, px + 1, py + 1, col)

def css(c):
    return "#" + "".join([DIGITS[p // 16] + DIGITS[p % 16] for p in c])

def show(grids):
    """The whole card: each row becomes a line of boxes, one per run of the same colour."""
    seen = {}
    paint = {}
    frames = []
    for grid in grids:
        rows = []
        for row in grid:
            key = tuple(row)
            if key not in seen:
                runs = []
                start = 0
                for x in range(1, 65):
                    if x == 64 or row[x] != row[start]:
                        col = row[start]
                        if col == None:
                            runs.append(render.Box(width = x - start, height = 1))
                        else:
                            if col not in paint:
                                paint[col] = css(col)
                            runs.append(render.Box(width = x - start, height = 1, color = paint[col]))
                        start = x
                seen[key] = render.Row(children = runs)
            rows.append(seen[key])
        frames.append(render.Column(children = rows))
    return render.Root(
        delay = 50,
        show_full_animation = True,
        child = render.Animation(children = frames),
    )

STEEL = (112, 128, 168)
DIM = (120, 130, 145)
RED = (255, 70, 60)
TRIAL = 96
SPIRAL = 90
SPIN = 16
WIN = 66
FIRST = [2, 3, 5, 7, 11, 13, 17, 19, 23, 29, 31, 37]

def power(a, d, n):
    """a to the power d, modulo n."""
    out = 1
    for _ in range(400):
        if d == 0:
            break
        if d % 2:
            out = out * a % n
        a = a * a % n
        d = d // 2
    return out

def is_prime(n):
    """Miller-Rabin: exact up to 24 digits, and as good as certain above."""
    if n < 2:
        return False
    for p in FIRST:
        if n % p == 0:
            return n == p
    d, r = n - 1, 0
    for _ in range(400):
        if d % 2:
            break
        d, r = d // 2, r + 1
    for a in FIRST[:4] if n < 3215031751 else FIRST:  # four are enough for small numbers
        x = power(a, d, n)
        passed = x == 1 or x == n - 1
        for _ in range(r - 1):
            if passed:
                break
            x = x * x % n
            passed = x == n - 1
        if not passed:
            return False
    return True

def pick_prime(slot):
    """The time slot decides the number, so every display agrees."""
    rng = chance(slot)
    digits = 2
    for _ in range(28):
        if roll(rng, 100) >= 80:
            break
        digits += 1
    for _ in range(5000):
        n = 1 + roll(rng, 9)
        for _ in range(digits - 1):
            n = n * 10 + roll(rng, 10)
        if n % 2 and is_prime(n):
            return n
    return 97

def nth(n):
    """Which prime is it: 1st, 2nd, 3rd...? Counts the primes up to n without listing them."""
    root = int(math.sqrt(n))
    low = [v - 1 for v in range(root + 1)]
    high = [0] + [n // v - 1 for v in range(1, root + 1)]
    for p in range(2, root + 1):
        if low[p] == low[p - 1]:
            continue
        before, square = low[p - 1], p * p
        for v in range(1, min(root, n // square) + 1):
            high[v] -= (high[v * p] if v * p <= root else low[n // (v * p)]) - before
        for v in range(root, square - 1, -1):
            low[v] -= low[v // p] - before
    return high[1]

def facts(n):
    """Two short true things about n."""
    s = str(n)
    back = "".join([s[len(s) - 1 - i] for i in range(len(s))])
    first = "PRIME #%d" % nth(n) if n < 7919 else "NO.%d" % nth(n) if n <= 2000000 else "%d DIGITS" % len(s)
    twin = n + 2 if is_prime(n + 2) else n - 2 if is_prime(n - 2) else None
    if n & (n + 1) == 0:
        return first, "MERSENNE!"
    if n in (17, 257, 65537):
        return first, "FERMAT!"
    if s == back:
        return first, "PALINDROME"
    if twin:
        return first, ("TWIN %d" % twin if len(str(twin)) <= 5 else "TWIN PRIME")
    if is_prime(int(back)):
        return first, "EMIRP!"  # a prime backwards, too
    if is_prime(2 * n + 1):
        return first, "GERMAIN!"  # Sophie Germain: 2n + 1 is prime as well
    for gap in range(2, 5000, 2):
        if is_prime(n + gap):
            return first, "NEXT +%d" % gap
    return first, "PRIME!"

def place(s):
    """Where each digit goes, as large as the number allows."""
    if len(s) <= 5:
        return [((64 - len(s) * 12 + 2) // 2 + i * 12, 13) for i in range(len(s))]
    rows = (len(s) + 9) // 10
    left = (65 - min(len(s), 10) * 6) // 2
    top = 8 + (24 - rows * 8) // 2 + 1
    return [(left + i % 10 * 6, top + i // 10 * 8) for i in range(len(s))]

def trial(n):
    s = str(n)
    rng = chance(n)
    spots = place(s)
    tests = [p for p in range(2, 80) if is_prime(p) and p * p <= n]
    start = [SPIN + (WIN - SPIN) * (1 - math.pow(1 - i / len(tests), 1.7)) for i in range(len(tests))]
    sparks = []
    for _ in range(44):
        vx, vy = roll(rng, 4401) / 1000 - 2.2, roll(rng, 2601) / 1000 - 1.6
        sparks.append((vx, vy, [GOLD, WHITE, (255, 150, 40)][roll(rng, 3)]))
    out = []
    for f in range(TRIAL):
        g = blank()
        won = f >= WIN
        now = len([t for t in start if t <= f]) - 1
        if won:  # rays and sparks behind the winner
            k = f - WIN
            for i in range(12):
                a = i * math.pi / 6 + f * 0.03
                line(g, 32 + math.cos(a) * 12, 19 + math.sin(a) * 8, 32 + math.cos(a) * 60, 19 + math.sin(a) * 60, (40, 28, 6))
            if k < 26:
                for vx, vy, c in sparks:
                    dot(g, whole(32 + vx * k * 1.4), whole(19 + vy * k + 0.05 * k * k), mix(c, BLACK, k / 26))
        beam = None
        if now >= 0 and not won:  # the divisor's cut, which never bites
            end = start[now + 1] if now + 1 < len(start) else WIN
            beam = -4 + 72 * ((f - start[now]) / max(1, end - start[now]))
            line(g, beam, 9, beam, 31, RED)
            line(g, beam - 1, 9, beam - 1, 31, (90, 20, 20))
        for i, ch in enumerate(s.elems()):
            if f < SPIN * (i + 1) / len(s):
                ch = str(roll(rng, 10))
            x, y = spots[i]
            if won:
                c = WHITE if (f * 2 - WIN * 2 - i * 3) % 40 < 3 else GOLD
            else:
                c = mix(STEEL, GOLD, (now + 1) / len(tests) * 0.55)
                if beam != None and len(s) <= 5:
                    c = mix(c, WHITE, 0.8 - abs(beam - (x + 5)) / 10)
            if len(s) <= 5:
                big(g, x, y, ch, c, edge = beam != None or won)
            else:
                text(g, x, y, ch, c)
        wipe(g, 0, 7)
        if won:
            text(g, 14, 0, "PRIME!", WHITE if (f - WIN) // 3 % 2 and f - WIN < 14 else GOLD)
        elif now >= 0:
            rect(g, 6, 3, 10, 3, WHITE)
            dot(g, 8, 1, WHITE)
            dot(g, 8, 5, WHITE)
            text(g, 13, 0, str(tests[now]), WHITE)
            text(g, 41, 0, "NO", RED)
        else:
            text(g, 8, 0, "PRIME?" if f // 4 % 2 else "PRIME", DIM)
        out.append(g)
    return out

def spiral(n):
    dots = []  # (ring, x, y) of every prime in view
    x, y, dx, dy, k = 0, 0, 1, 0, 0
    for run in range(1, 66):
        for _ in range(2):
            for _ in range(run):
                x, y, k = x + dx, y + dy, k + 1
                if x >= -32 and x < 32 and y >= -11 and y < 13 and is_prime(n + k):
                    dots.append((max(abs(x), abs(y)), 32 + x, 11 + y))
            dx, dy = dy, -dx
    lines = facts(n)
    shade = [hsv((0.5 + ring * 0.011) % 1, 0.75, 0.8) for ring in range(34)]
    out = []
    for f in range(SPIRAL):
        g = blank()
        edge = (f + 1) * 0.85  # how far the spiral has wound
        for ring, px, py in dots:
            if ring <= edge:
                wave = max(0, 1 - abs((f * 0.7) % 44 - ring) / 4) if edge > 32 else 0
                k = max(wave * 0.8, 1 - (edge - ring) / 3)
                g[py][px] = mix(shade[ring], WHITE, k) if k > 0 else shade[ring]
        if edge < 34:
            outline(g, 32 - edge, 11 - edge, 32 + edge, 11 + edge, (26, 40, 74))
        rect(g, 31, 10, 33, 12, (90, 66, 10))
        dot(g, 32, 11, GOLD if f // 5 % 2 else (255, 244, 190))
        wipe(g, 24, 31)
        early = f < SPIRAL // 2
        t = lines[0] if early else lines[1]
        text(g, (65 - len(t) * 6) // 2, 25, t, WHITE if early else GOLD)
        out.append(g)
    return out

def main():
    n = pick_prime(time.now().unix // 900)
    return show(trial(n) + spiral(n))

def get_schema():
    return schema.Schema(version = "1", fields = [])
