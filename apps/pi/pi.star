"""
Applet: Pi
Summary: A wheel, a walk and a date
Description: A wheel one unit wide rolls once and stops at 3.14159. Then the digits of Pi steer a walk across the display. Then today's date is hunted down inside the first 100,000 digits, which the app works out for itself.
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
MONTHS = ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"]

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

def ease(k):
    k = max(0.0, min(1.0, k))
    return k * k * (3 - 2 * k)

def commas(n):
    s = str(n)
    out = ""
    for i, ch in enumerate(s.elems()):
        out += ("," if i and (len(s) - i) % 3 == 0 else "") + ch
    return out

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

def letter(ch):
    """The columns of one letter with the empty sides cut off."""
    if ch == " ":
        return [0, 0]
    cols = columns(ch)
    used = [i for i, c in enumerate(cols) if c]
    return cols[used[0]:used[-1] + 1]

def prose_w(s):
    return sum_of([len(letter(ch)) + 1 for ch in s.elems()]) - 1 if s else 0

def sum_of(numbers):
    total = 0
    for n in numbers:
        total += n
    return total

def prose(grid, x, y, s, col):
    """Letters only as wide as they need."""
    for ch in s.elems():
        cols = letter(ch)
        for i, column in enumerate(cols):
            for j in range(8):
                if (column >> j) & 1:
                    dot(grid, x + i, y + j, col)
        x += len(cols) + 1

def prose_c(grid, y, s, col):
    prose(grid, (64 - prose_w(s)) // 2, y, s, col)

def pi_sign(grid, x, y, col):
    rect(grid, x, y, x + 6, y + 1, col)
    rect(grid, x + 1, y + 2, x + 1, y + 6, col)
    rect(grid, x + 5, y + 2, x + 5, y + 6, col)
    dot(grid, x, y + 6, col)
    dot(grid, x + 6, y + 6, col)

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

DIM = (120, 130, 150)
TEAL = (60, 220, 210)
ROSE = (255, 96, 130)
PLACES = 100000
STEPS = 560  # digits in one walk
WALK = 56
UNIT = 14
LEFT = 9
FLOOR = 23
TINY = [["111", "101", "101", "101", "111"], ["010", "110", "010", "010", "111"], ["111", "001", "111", "100", "111"], ["111", "001", "111", "001", "111"]]

def ten_to(n):
    out, base = 1, 10
    for _ in range(64):
        if n == 0:
            break
        if n % 2:
            out *= base
        base *= base
        n = n // 2
    return out

def root_10005(places):
    """The square root of 10005 with this many decimal places. Each step doubles the good ones."""
    steps = [places]
    for _ in range(64):
        if steps[-1] < 12:
            break
        steps.append(steps[-1] // 2 + 3)
    have = steps[-1]
    root = int(math.sqrt(10005) * ten_to(have))
    for want in reversed(steps):
        root *= ten_to(want - have)
        root = (root + 10005 * ten_to(2 * want) // root) // 2
        have = want
    return root

def pi_digits():
    """The digits after the point, by the Chudnovsky formula: about 14 new digits per term."""
    places = PLACES + 12
    parts = [(1, 1, 13591409)]
    for a in range(1, int(places / 14.18) + 2):
        p = (6 * a - 5) * (2 * a - 1) * (6 * a - 1)
        t = p * (13591409 + 545140134 * a)
        parts.append((p, a * a * a * 10939058860032000, -t if a % 2 else t))
    for _ in range(64):  # add neighbours together in pairs until one sum is left
        if len(parts) == 1:
            break
        pairs = []
        for i in range(0, len(parts) - 1, 2):
            p1, q1, t1 = parts[i]
            p2, q2, t2 = parts[i + 1]
            pairs.append((p1 * p2, q1 * q2, q2 * t1 + p1 * t2))
        if len(parts) % 2:
            pairs.append(parts[-1])
        parts = pairs
    _, q, t = parts[0]
    return str(q * 426880 * root_10005(places) // t)[1:PLACES + 1]

def two_places(v):
    n = whole(v * 100)
    return "%d.%d%d" % (n // 100, n // 10 % 10, n % 10)

def roll_scene(pi_day):
    r, turn = UNIT / 2, math.pi * UNIT
    out = []
    for f in range(66):
        g = blank()
        k = ease((f - 4) / 40)
        gone, done = turn * k, k >= 1
        rect(g, 0, FLOOR + 1, 63, FLOOR + 1, (64, 72, 92))  # the ruler
        for i in range(40):
            x = LEFT + i * UNIT / 10
            if x < 64:
                rect(g, x, FLOOR + 2, x, FLOOR + (4 if i % 10 == 0 else 2), DIM if i % 10 == 0 else (52, 58, 76))
        for i in range(4):
            for y, row in enumerate(TINY[i]):
                for x, p in enumerate(row.elems()):
                    if p == "1":
                        dot(g, LEFT + i * UNIT - 1 - (1 if i == 3 else 0) + x, 27 + y, WHITE if gone >= i * UNIT - 0.5 else DIM)
        rect(g, LEFT, FLOOR, LEFT + gone, FLOOR, ROSE)  # the rim laid out flat
        cx, cy = LEFT + gone, FLOOR - r - 0.5
        mark = math.pi / 2 + gone / r
        for i in range(90):  # the rim is rose until it has touched down
            a = i * math.pi / 45
            left = (mark - math.pi / 2 + (math.pi / 2 - a)) % (2 * math.pi) >= gone / r
            dot(g, whole(cx + math.cos(a) * r), whole(cy + math.sin(a) * r), ROSE if left and not done else (96, 106, 134))
        for i in range(3):
            a = mark + i * math.pi / 3
            line(g, cx - math.cos(a) * (r - 2), cy - math.sin(a) * (r - 2), cx + math.cos(a) * (r - 2), cy + math.sin(a) * (r - 2), (54, 62, 86))
        rect(g, cx - 0.5, cy - 0.5, cx + 0.5, cy + 0.5, WHITE)
        dot(g, whole(cx + math.cos(mark) * r), whole(cy + math.sin(mark) * r), GOLD)
        if done and ((f - 44) // 3 % 2 == 0 or f > 56):
            x = whole(LEFT + turn)
            rect(g, x, FLOOR - 1, x, FLOOR + 8, GOLD)
        wipe(g, 0, 7)
        pi_sign(g, 0, 0, GOLD)
        if done and pi_day:
            text(g, 13, 0, "PI DAY!", hsv((f * 0.05) % 1, 0.75, 1.0))
        elif done:
            prose(g, 11, 0, "3.14159265"[:2 + (f - 44)], GOLD)
        else:
            prose(g, 11, 0, two_places(math.pi * k), WHITE)
        out.append(g)
    return out

def path(digits):
    """The walk as points fitted to the display: each digit is a direction, a tenth of a turn apart."""
    pts, x, y = [(0.0, 0.0)], 0.0, 0.0
    for ch in digits.elems():
        a = int(ch) * math.pi / 5
        x, y = x + math.cos(a), y - math.sin(a)
        pts.append((x, y))
    best = None
    for turn in range(0, 180, 6):  # the angle that lets it draw largest
        c, n = math.cos(turn * math.pi / 180), math.sin(turn * math.pi / 180)
        xs, ys = [a * c - b * n for a, b in pts], [a * n + b * c for a, b in pts]
        x0, x1, y0, y1 = min(xs), max(xs), min(ys), max(ys)
        k = min(61 / max(1, x1 - x0), 21 / max(1, y1 - y0))
        if best == None or k > best[0]:
            best = (k, xs, ys, (x0 + x1) / 2, (y0 + y1) / 2)
    k, xs, ys, mx, my = best
    return [(32 - mx * k + xs[i] * k, 11 - my * k + ys[i] * k) for i in range(len(xs))]

def walk_scene(digits, start):
    pts = path(digits[start:start + STEPS])
    trail = blank()
    out, drawn = [], 0
    for f in range(WALK):
        n = min(STEPS, whole(STEPS * (f + 1) / (WALK - 10)))
        for i in range(drawn, n):
            line(trail, pts[i][0], pts[i][1], pts[i + 1][0], pts[i + 1][1], hsv((0.5 + 0.55 * i / STEPS) % 1, 0.75, 0.9))
        drawn = n
        g = [row[:] for row in trail]
        x, y = pts[n]
        if n < STEPS or f // 3 % 2:
            rect(g, x - 1, y - 1, x + 1, y + 1, WHITE)
        wipe(g, 24, 31)
        pi_sign(g, 0, 25, GOLD)
        for j in range(8):  # the digits doing the steering
            i = start + n - 8 + j
            if i >= 0:
                text(g, 13 + j * 6, 25, digits[i], mix((60, 66, 84), WHITE, (j + 1) / 8))
        out.append(g)
    return out

def hunt_scene(digits, day, month):
    want = "%d%d%d%d" % (day // 10, day % 10, month // 10, month % 10)
    at = digits.find(want)
    if at < 0:
        return []
    far = min(at, 260)  # digits that fly past on the way
    out = []
    for f in range(64):
        g = blank()
        k = min(1, f / 36)
        pos = at - far * (1 - k) * (1 - k) * (1 - k)  # the digit at the left of the window
        found = k >= 1
        first = int(math.floor(pos)) - 1
        for i in range(max(0, first), min(len(digits), first + 8)):
            x = whole(9 + (i - pos) * 12)
            if i >= at and i < at + 4 and k > 0.8:
                c = GOLD if not found or (f - 36) // 3 % 2 or f > 48 else WHITE
            else:
                c = mix((44, 52, 78), TEAL, 0.25 + 0.3 * (1 - k))
            if x > -12 and x < 64:
                big(g, x, 9, digits[i], c)
        if found:
            w = 26 * min(1, (f - 36) / 5)
            outline(g, 32 - w, 8, 32 + w, 24, ROSE)
        wipe(g, 0, 7)
        wipe(g, 25, 31)
        prose(g, 0, 0, "%d %s" % (day, MONTHS[month - 1].upper()), WHITE)
        prose(g, 43, 0, "in", DIM)
        pi_sign(g, 55, 0, GOLD)
        prose_c(g, 25, "DIGIT " + commas(at + 1 if found else max(1, whole(pos) + 1)), WHITE if found else DIM)
        out.append(g)
    return out

def main():
    now = time.now()
    today = now.in_location(time.tz())
    digits = pi_digits()
    start = now.unix // 7200 * STEPS % (PLACES - STEPS)
    return show(roll_scene(today.month == 3 and today.day == 14) + walk_scene(digits, start) + hunt_scene(digits, today.day, today.month))

def get_schema():
    return schema.Schema(version = "1", fields = [])
