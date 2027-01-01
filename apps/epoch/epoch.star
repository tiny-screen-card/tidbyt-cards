"""
Applet: Unix Clock
Summary: Seconds since 1970
Description: The Unix timestamp as digits and as 32 bits, the countdown to the next round 100 million, and a bug walking towards January 2038, when 32-bit clocks run out.
Author: tiny-screen-card
"""

load("math.star", "math")
load("render.star", "render")
load("schema.star", "schema")
load("time.star", "time")

BLACK = (0, 0, 0)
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

def ease(k):
    k = max(0.0, min(1.0, k))
    return k * k * (3 - 2 * k)

def commas(n):
    s = str(n)
    out = ""
    for i, ch in enumerate(s.elems()):
        out += ("," if i and (len(s) - i) % 3 == 0 else "") + ch
    return out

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

def slide(a, b, n):
    """n grids with b pushing a off to the left."""
    out = []
    for i in range(1, n + 1):
        x = whole(64 * ease(i / (n + 1)))
        out.append([a[y][x:] + b[y][:x] for y in range(32)])
    return out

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

TEAL = (60, 230, 180)
SOFT = (236, 240, 245)
DIM = (130, 140, 158)
AMBER = (250, 176, 48)
LEG = (150, 140, 150)
ROUND = 100000000
Y2038 = 2147483648

def scene_now(ts, clock):
    s = str(ts)
    rng = chance(ts)
    out = []
    for f in range(78):
        g = blank()
        prose(g, 1, 0, "Epoch", TEAL)
        prose(g, 63 - prose_w(clock), 0, clock, DIM)
        for i, ch in enumerate(s.elems()):
            done = f >= 8 + i * 3
            text(g, 2 + i * 6, 11, ch if done else str(roll(rng, 10)), SOFT if done else (70, 110, 110))
        for b in range(32):  # the top bit stays dark until 2038
            x, y = 1 + b % 16 * 4, 22 + b // 16 * 5
            col = (50, 40, 46) if b == 0 else (28, 36, 40)
            if (ts >> (31 - b)) & 1 and f > 12 + b:
                col = mix(TEAL, (255, 255, 255), 0.5 if (f // 2 - b) % 40 == 0 else 0)
            rect(g, x, y, x + 1, y + 2, col)
        out.append(g)
    return out

def scene_round(ts, tz):
    goal = (ts // ROUND + 1) * ROUND
    left = goal - ts
    when = time.from_timestamp(goal).in_location(tz)
    number, unit = (str(left // 86400), "days") if left >= 172800 else (str(left // 3600), "hours")
    tenths = goal // ROUND
    out = []
    for f in range(52):
        g = blank()
        prose_c(g, 0, "%d.%d billion" % (tenths // 10, tenths % 10), TEAL)
        x = (64 - (len(number) * 12 + 2 + prose_w(unit))) // 2
        big(g, x, 9, number, SOFT)
        prose(g, x + len(number) * 12 + 2, 16, unit, DIM)
        if f < 52 * 0.55:
            outline(g, 1, 27, 62, 30, (60, 70, 80))
            w = whole(59 * ((ts % ROUND) / ROUND) * ease(f / 20))
            rect(g, 2, 28, 2 + w, 29, TEAL)
            if f % 10 < 5:
                rect(g, 2 + w, 28, 2 + w, 29, (255, 255, 255))
        else:
            prose_c(g, 25, "%d %s %d" % (when.day, MONTHS[when.month - 1], when.year), AMBER)
        out.append(g)
    return out

def scene_2038(ts):
    left = max(0, Y2038 - ts)
    k = min(1, ts / Y2038)
    out = []
    for f in range(46):
        g = blank()
        prose_c(g, 0, "2038 bug", (255, 110, 100))
        prose_c(g, 10, commas(whole(left / 86400)) + " days", SOFT)
        rect(g, 0, 28, 58, 31, (66, 58, 78))
        for x in range(59):  # the ground is time already used up
            if x <= 58 * k:
                dot(g, x, 28, TEAL)
        line(g, 58, 28, 57, 31, (110, 90, 110))
        x = whole(52 * k - 14 * (1 - ease(f / 32)))
        leg = f // 3 % 2 if f < 32 else 0
        rect(g, x + 1, 23, x + 4, 26, (220, 60, 60))
        rect(g, x, 24, x + 5, 25, (220, 60, 60))
        dot(g, x + 2, 24, (30, 10, 10))
        dot(g, x + 4, 25, (30, 10, 10))
        rect(g, x + 6, 24, x + 7, 25, (40, 34, 40))
        for dx, y in [(8, 22 + leg), (7, 23), (leg, 27), (2 + leg, 27), (4 + leg, 27)]:
            dot(g, x + dx, y, LEG)
        out.append(g)
    return out

def main():
    tz = time.tz()
    now = time.now()
    local = now.in_location(tz)
    clock = ("0" if local.hour < 10 else "") + str(local.hour) + ":" + ("0" if local.minute < 10 else "") + str(local.minute)
    a, b, c = scene_now(now.unix, clock), scene_round(now.unix, tz), scene_2038(now.unix)
    return show(a + slide(a[-1], b[0], 4) + b + slide(b[-1], c[0], 4) + c)

def get_schema():
    return schema.Schema(version = "1", fields = [])
