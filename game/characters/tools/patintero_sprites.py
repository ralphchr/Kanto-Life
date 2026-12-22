from PIL import Image
import Bparts as BP
import Bviews as V
import Bwalk as BW
from Bcompose import hx

PFW, PFH = 24, 43
XOFF = 3  # centers 18-px kid frame inside 24-px Patintero frame

CREAM = '#f6efe2'
GOLD = '#f5cf6a'
GOLD_SH = '#e0a92e'
WHITE = '#fffaf0'
EYE = '#2a1a14'

RING_COLORS = {
    'runner': (hx('#3f6fc0'), hx('#6f98d8'), hx('#2a4e8c')),
    'guard': (hx('#c8303c'), hx('#e0646a'), hx('#8a1f2a')),
}

RUNNERS = [
    dict(
        id='runner_0', team='runner',
        skin='medium', hair='Spiky', hair_col='black',
        top='Jersey', top_col=('#3f6fc0', '#2a4e8c', '#6f98d8'),
        extra={'1': CREAM},
        bottom='Shorts', bot_col=('#c9a56a', '#a3844f'),
        shoes='Sneakers', mouth='grin',
    ),
    dict(
        id='runner_1', team='runner',
        skin='light', hair='Ponytail', hair_col='brown',
        top='Tee', top_col=('#5aa0c8', '#3c7aa0', '#8cc4e0'),
        extra={'7': '#3f6fc0'},
        bottom='Shorts', bot_col=('#3f4d75', '#2c3756'),
        shoes='Sneakers', mouth='smile',
    ),
    dict(
        id='runner_2', team='runner',
        skin='tan', hair='Messy', hair_col='darkbrown',
        top='Striped tee', top_col=('#3f6fc0', '#2a4e8c', '#6f98d8'),
        extra={'1': CREAM, '7': '#2a3f6a', '8': '#1d2b4a', '9': '#1d2b4a', 'V': '#3f6fc0'},
        bottom='Shorts', bot_col=('#2a4e8c', '#1d3866'),
        shoes='Tsinelas', mouth='grin',
        acc=['Cap'],
    ),
]

GUARDS = [
    dict(
        id='guard_0', team='guard',
        skin='medium', hair='Curly', hair_col='black',
        top='Jersey', top_col=('#c8303c', '#8a1f2a', '#e0646a'),
        extra={'1': GOLD},
        bottom='Shorts', bot_col=('#4a4a52', '#34343a'),
        shoes='Sneakers', mouth='flat',
    ),
    dict(
        id='guard_1', team='guard',
        skin='tan', hair='Bob', hair_col='black',
        top='Striped tee', top_col=('#c8303c', '#8a1f2a', '#e0646a'),
        extra={'1': GOLD, 'V': '#c8303c'},
        bottom='Shorts', bot_col=('#3a4660', '#283246'),
        shoes='Tsinelas', mouth='small',
    ),
    dict(
        id='guard_2', team='guard',
        skin='light', hair='Side part', hair_col='auburn',
        top='Polo', top_col=('#c8303c', '#8a1f2a', '#e0646a'),
        extra={'1': GOLD, '7': GOLD_SH},
        bottom='Shorts', bot_col=('#5a5048', '#3f3832'),
        shoes='Sneakers', mouth='smile',
        acc=['Headband'],
    ),
    dict(
        id='guard_3', team='guard',
        skin='deep', hair='Buzz', hair_col='black',
        top='Tee', top_col=('#7a2f3c', '#561e28', '#a04a58'),
        extra={'V': '#7a2f3c'},
        bottom='Shorts', bot_col=('#c9a56a', '#a3844f'),
        shoes='Tsinelas', mouth='o',
    ),
]


def draw_ring(im, team):
    main, hi, dark = RING_COLORS[team]
    px = im.load()
    cx, cy = 12.0, 40.0
    for y in range(37, PFH):
        for x in range(PFW):
            d = ((x + 0.5 - cx) / 9.2) ** 2 + ((y + 0.5 - cy) / 2.6) ** 2
            if d <= 0.45:
                px[x, y] = dark
            elif d <= 0.78:
                px[x, y] = main
            elif d <= 1.0:
                px[x, y] = hi


def wrap_frame(kid_im, team, dy=0):
    out = Image.new('RGBA', (PFW, PFH), (0, 0, 0, 0))
    draw_ring(out, team)
    out.alpha_composite(kid_im, (XOFF, dy))
    return out


def add_speed_lines(im, direction, step):
    px = im.load()
    c_hi = hx(WHITE)
    c_mid = hx('#c9c3b3')
    off = step * 2
    if direction == 'right':
        for y, ln in ((16, 4), (22, 5), (29, 4)):
            for i in range(ln):
                x = max(0, i - (off % 2))
                px[x, y] = c_hi if i >= ln - 2 else c_mid
    elif direction == 'left':
        for y, ln in ((16, 4), (22, 5), (29, 4)):
            for i in range(ln):
                x = min(PFW - 1, PFW - 1 - i + (off % 2))
                px[x, y] = c_hi if i >= ln - 2 else c_mid
    elif direction == 'down':
        for x in (6, 12, 17):
            for dy in range(4):
                y = dy + (off % 2)
                if 0 <= y < PFH:
                    px[x, y] = c_hi if dy >= 2 else c_mid
    else:  # up
        for x in (6, 12, 17):
            for dy in range(4):
                y = PFH - 1 - dy - (off % 2)
                if 0 <= y < PFH:
                    px[x, y] = c_hi if dy >= 2 else c_mid


def make_crossing(kid_fr, team, direction, step):
    # Slightly crouched (+1 px) stride frame with flat pixel speed lines
    out = Image.new('RGBA', (PFW, PFH), (0, 0, 0, 0))
    draw_ring(out, team)
    base = kid_fr.copy()
    if direction == 'left':
        base = base.transpose(Image.FLIP_LEFT_RIGHT)
    # Crop bottom 1px if shifting down by 1 so soles remain anchored on y=40
    cropped = base.crop((0, 0, BW.FW, BW.FH - 1))
    out.alpha_composite(cropped, (XOFF, 1))
    add_speed_lines(out, direction, step)
    return out


def make_cheer(c, step):
    # Happy cheering kid: arms raised high above shoulders, open grin, jump 2 px on step 1
    pal = BW.palette(c)
    c_grin = dict(c, mouth='grin')
    kid = BW.draw(BW.layers(c_grin, 'F'), pal)
    px = kid.load()
    # Erase hanging lower arms (frame x=3..4 and x=14..15, y=22..28)
    for y in range(22, 29):
        for x in (3, 4, 14, 15):
            px[x, y] = (0, 0, 0, 0)
    # Raise sleeves slightly (y=18..20) and draw raised forearms + hands (y=12..19)
    skin, sk_sh = pal['S'], pal['s']
    top, top_sh = pal['T'], pal['t']
    # Left raised arm (frame x=2..3, y=13..19)
    for y in range(13, 19):
        px[2, y] = skin
        px[3, y] = sk_sh
    px[2, 12] = sk_sh
    px[3, 12] = skin
    px[3, 19] = top
    px[4, 19] = top_sh
    # Right raised arm (frame x=14..15, y=13..19)
    for y in range(13, 19):
        px[14, y] = skin
        px[15, y] = sk_sh
    px[14, 12] = skin
    px[15, 12] = sk_sh
    px[13, 19] = top_sh
    px[14, 19] = top
    # Happy curved eyes (^ ^) in EYE color (no black outline)
    eye_c = pal['E']
    for ex in (7, 11):
        px[ex, 12] = eye_c
        px[ex, 13] = skin
        px[ex - 1, 13] = eye_c
        px[ex + 1, 13] = eye_c
    out = Image.new('RGBA', (PFW, PFH), (0, 0, 0, 0))
    draw_ring(out, c['team'])
    jump = 2 if step == 1 else 0
    if jump > 0:
        # Place shifted up by jump (clipped cleanly to top if hat/hair reaches y=0)
        src = kid.crop((0, jump, BW.FW, BW.FH))
        out.alpha_composite(src, (XOFF, 0))
    else:
        out.alpha_composite(kid, (XOFF, 0))
    return out


def _desat_hex(h):
    r, g, b, _ = hx(h)
    lum = int(r * 0.35 + g * 0.5 + b * 0.15)
    nr = int(r * 0.45 + lum * 0.55)
    ng = int(g * 0.45 + lum * 0.55)
    nb = int(b * 0.45 + lum * 0.55)
    return f'#{nr:02x}{ng:02x}{nb:02x}'


def make_tagged(c, step):
    # Sitting/slumped B1 kid with muted colors, X eyes, and orbiting pixel stars (no black outlines!)
    c_muted = dict(c)
    c_muted['top_col'] = tuple(_desat_hex(h) for h in c['top_col'])
    c_muted['mouth'] = 'o'
    pal = BW.palette(c_muted)
    kid = BW.draw(BW.layers(c_muted, 'F'), pal)
    px = kid.load()
    skin, sk_sh = pal['S'], pal['s']
    eye_c = pal['E']

    # Draw crisp 3x3 X-eyes centered at x=7 and x=11, y=12 (within face skin)
    for ex in (6, 10):
        for dy in range(3):
            for dx in range(3):
                px[ex + dx, 11 + dy] = skin
        px[ex, 11] = eye_c
        px[ex + 2, 11] = eye_c
        px[ex + 1, 12] = eye_c
        px[ex, 13] = eye_c
        px[ex + 2, 13] = eye_c

    # Compose seated slump: upper body dropped +6 px, legs splayed out horizontally at y=36..40
    out = Image.new('RGBA', (PFW, PFH), (0, 0, 0, 0))
    draw_ring(out, c['team'])
    drop = 6 + step
    # Copy head + torso + hips (rows 0..32) shifted down by drop
    upper = kid.crop((0, 0, BW.FW, 33))
    out.alpha_composite(upper, (XOFF, drop))

    # Splayed seated legs + shoes at y=37..40 (flat B1 shading, no black outlines!)
    opx = out.load()
    bot_c, bot_sh = pal['P'], pal['p']
    shoe_c, shoe_sh = pal['F'], pal['f']
    # Left leg sticking left (x=3..7, y=38..39)
    for x in range(4, 9):
        opx[x, 38] = skin
        opx[x, 39] = sk_sh
    for x in range(2, 5):
        opx[x, 38] = shoe_c
        opx[x, 39] = shoe_sh
    # Right leg sticking right (x=15..19, y=38..39)
    for x in range(15, 20):
        opx[x, 38] = skin
        opx[x, 39] = sk_sh
    for x in range(19, 22):
        opx[x, 38] = shoe_c
        opx[x, 39] = shoe_sh
    # Seated shorts center (x=8..15, y=36..39)
    for y in range(36, 40):
        for x in range(8, 16):
            opx[x, y] = bot_sh if (y == 39 or x == 15) else bot_c

    # Two orbiting gold pixel stars above head (no outline, 2-tone gold)
    star_hi = hx(GOLD)
    star_lo = hx(GOLD_SH)
    stars = [(4 + step * 3, 5), (19 - step * 3, 4 + step)]
    for sx, sy in stars:
        opx[sx, sy] = hx(WHITE)
        for dx, dy in ((-1, 0), (1, 0), (0, -1), (0, 1)):
            if 0 <= sx + dx < PFW and 0 <= sy + dy < PFH:
                opx[sx + dx, sy + dy] = star_hi if dy <= 0 else star_lo

    return out


def patintero_sheet(c):
    team = c['team']
    kf = BW.kid_frames(c)
    # Sheet: 4 cols x 7 rows of 24x43 frames = 96x301
    sh = Image.new('RGBA', (PFW * 4, PFH * 7), (0, 0, 0, 0))

    # Rows 0..3: down, left, right, up (step, stand, step, stand)
    for row, d in enumerate(('F', 'L', 'R', 'B')):
        fr_list = kf['S'] if d in 'LR' else kf[d]
        for col, f in enumerate(fr_list):
            if d == 'L':
                f = f.transpose(Image.FLIP_LEFT_RIGHT)
            sh.alpha_composite(wrap_frame(f, team), (col * PFW, row * PFH))

    # Rows 4..5: crossing frame 0 and frame 1 for [down, left, right, up]
    cross_dirs = (
        ('down', kf['F'][0], kf['F'][2]),
        ('left', kf['S'][0], kf['S'][1]),
        ('right', kf['S'][0], kf['S'][1]),
        ('up', kf['B'][0], kf['B'][2]),
    )
    for col, (dname, f0, f1) in enumerate(cross_dirs):
        sh.alpha_composite(make_crossing(f0, team, dname, 0), (col * PFW, 4 * PFH))
        sh.alpha_composite(make_crossing(f1, team, dname, 1), (col * PFW, 5 * PFH))

    # Row 6: tagged_0, tagged_1, cheer_0, cheer_1
    sh.alpha_composite(make_tagged(c, 0), (0 * PFW, 6 * PFH))
    sh.alpha_composite(make_tagged(c, 1), (1 * PFW, 6 * PFH))
    sh.alpha_composite(make_cheer(c, 0), (2 * PFW, 6 * PFH))
    sh.alpha_composite(make_cheer(c, 1), (3 * PFW, 6 * PFH))
    return sh


ALL_PATINTERO = RUNNERS + GUARDS
