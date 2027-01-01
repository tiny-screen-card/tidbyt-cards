"""
Applet: Binary
Summary: Eight lamps count to 255
Description: Counts from 0 to 255 in binary on eight coloured lamps, with the same number in decimal and hex. A trace underneath draws the pattern hidden in the bits. At 255 there is no ninth lamp, so it overflows back to zero.
Author: tiny-screen-card
"""

load("render.star", "render")
load("schema.star", "schema")

WHITE = (240, 244, 250)
AMBER = (255, 190, 50)
GREEN = (70, 225, 120)
RED = (255, 60, 50)
DIM = (58, 64, 76)
FAINT = (22, 25, 32)

# One colour per lamp, from 128 on the left to 1 on the right.
BIT = [(255, 51, 51), (255, 187, 51), (186, 255, 51), (51, 255, 52), (51, 255, 189), (51, 185, 255), (53, 51, 255), (190, 51, 255)]

LAMP_Y = 10
TRACE_Y = 21
DISC = ["0011100", "0111110", "1111111", "1111111", "1111111", "0111110", "0011100"]
RING = ["0011100", "0100010", "1000001", "1000001", "1000001", "0100010", "0011100"]
DIGITS = "0123456789abcdef"

# 5 x 7 letters, five columns each, lowest bit at the top.
GLYPHS = {
    "!": [0, 0, 95, 0, 0],
    "+": [8, 8, 62, 8, 8],
    "0": [62, 81, 73, 69, 62],
    "1": [0, 66, 127, 64, 0],
    "2": [114, 73, 73, 73, 70],
    "3": [33, 65, 73, 77, 51],
    "4": [24, 20, 18, 127, 16],
    "5": [39, 69, 69, 69, 57],
    "6": [60, 74, 73, 73, 49],
    "7": [65, 33, 17, 9, 7],
    "8": [54, 73, 73, 73, 54],
    "9": [70, 73, 73, 41, 30],
    "=": [20, 20, 20, 20, 20],
    ">": [0, 65, 34, 20, 8],
    "?": [2, 1, 89, 9, 6],
    "A": [124, 18, 17, 18, 124],
    "B": [127, 73, 73, 73, 54],
    "C": [62, 65, 65, 65, 34],
    "D": [127, 65, 65, 65, 62],
    "E": [127, 73, 73, 73, 65],
    "F": [127, 9, 9, 9, 1],
    "L": [127, 64, 64, 64, 64],
    "O": [62, 65, 65, 65, 62],
    "R": [127, 9, 25, 41, 70],
    "V": [31, 32, 64, 32, 31],
    "W": [63, 64, 56, 64, 63],
    "x": [68, 40, 16, 40, 68],
}

def mix(a, b, k):
    return tuple([int(a[i] + (b[i] - a[i]) * k + 0.5) for i in range(3)])

def scale(c, k):
    return tuple([int(p * k + 0.5) for p in c])

def css(c):
    return "#" + "".join([DIGITS[p // 16] + DIGITS[p % 16] for p in c])

def bits(n):
    return [(n >> (7 - i)) & 1 for i in range(8)]

def blank():
    return [[None] * 64 for _ in range(32)]

def dot(grid, x, y, col):
    if x >= 0 and x < 64 and y >= 0 and y < 32:
        grid[y][x] = col

def text(grid, x, y, s, col):
    for ch in s.elems():
        if ch in GLYPHS:
            for i, column in enumerate(GLYPHS[ch]):
                for j in range(8):
                    if (column >> j) & 1:
                        dot(grid, x + i, y + j, col)
        x += 6

def lamp(grid, i, on, hot):
    """Lamp i: a ring for 0, filled for 1. A hot lamp has just come on."""
    x = i * 8
    col = mix(BIT[i], WHITE, 0.5 if hot else 0.0) if on else scale(BIT[i], 0.45)
    for r, row in enumerate(DISC if on else RING):
        for c, p in enumerate(row.elems()):
            if p == "1":
                dot(grid, x + c, LAMP_Y + r, col)
    if on:
        glint = mix(col, WHITE, 0.75)
        dot(grid, x + 2, LAMP_Y + 1, glint)
        dot(grid, x + 1, LAMP_Y + 2, glint)

def trace(grid, last):
    """Every bit so far, one row per lamp, newest count on the right."""
    for x in range(64):
        n = last - (63 - x)
        if n < 0:
            continue
        for i, b in enumerate(bits(n & 255)):
            if b:
                dot(grid, x, TRACE_Y + i, WHITE if x == 63 else scale(BIT[i], 0.35 + 0.5 * x / 63))

def count_grid(n, fast):
    grid = blank()
    lead = 3 - len(str(n))
    text(grid, 0, 0, "0" * lead, DIM)
    text(grid, lead * 6, 0, str(n), WHITE)
    if fast:
        text(grid, 24, 0, ">>", AMBER)
    else:
        dot(grid, 29, 3, DIM)
    text(grid, 41, 0, "0x", DIM)
    text(grid, 53, 0, (DIGITS[n // 16] + DIGITS[n % 16]).upper(), GREEN)
    was = bits(n - 1) if n else [0] * 8
    for i, b in enumerate(bits(n)):
        lamp(grid, i, b, b and not was[i])
    trace(grid, n)
    for x in range(64):
        dot(grid, x, 31, DIM if x <= n * 63 // 255 else FAINT)
    return grid

def overflow_grids():
    """255 + 1: the lamps flash, then go out from right to left."""
    out = []
    for k in range(6):
        grid = count_grid(255, False)
        for i in range(8):
            lamp(grid, i, True, (i + k) % 2 == 1)
        out.append((grid, 2))
    for k in range(9):
        grid = blank()
        text(grid, 8, 0, "OVERFLOW", RED if k % 2 == 0 else scale(RED, 0.55))
        for i in range(8):
            lamp(grid, i, i < 8 - k, i == 7 - k)
        trace(grid, 255 + k)
        out.append((grid, 1))
    grid = blank()
    text(grid, 2, 0, "255+1=0 ?!", AMBER)
    for i in range(8):
        lamp(grid, i, False, False)
    trace(grid, 264)
    out.append((grid, 20))
    return out

def picture(grid):
    """The grid as widgets: each row is a line of boxes, one per run of the same colour."""
    rows = []
    for line in grid:
        runs = []
        start = 0
        for x in range(1, 65):
            if x == 64 or line[x] != line[start]:
                if line[start] == None:
                    runs.append(render.Box(width = x - start, height = 1))
                else:
                    runs.append(render.Box(width = x - start, height = 1, color = css(line[start])))
                start = x
        rows.append(render.Row(children = runs))
    return render.Column(children = rows)

def main():
    # (picture, how many 50 ms frames to hold it): slow to 10, fast through the middle, slow at the end.
    steps = [(count_grid(n, False), 7) for n in range(11)]
    steps += [(count_grid(n, True), 1) for n in range(17, 249, 11)]
    steps += [(count_grid(n, False), 7) for n in range(251, 255)]
    steps.append((count_grid(255, False), 18))
    steps += overflow_grids()

    frames = []
    for grid, hold in steps:
        frames += [picture(grid)] * hold

    return render.Root(
        delay = 50,
        show_full_animation = True,
        child = render.Animation(children = frames),
    )

def get_schema():
    return schema.Schema(version = "1", fields = [])
