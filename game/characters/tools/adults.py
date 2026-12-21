from PIL import Image
import Bparts as BP
import Bviews as V
import Bwalk as BW
from Bcompose import hx, SKIN, HAIR

FW, FH = 18, 41
W = 14

ADULT_HAIR = dict(HAIR)
ADULT_HAIR['silver'] = ('#c8c4bc', '#98948c', '#e6e2da')


def g(s, top=0, left=0, width=None):
    rows = [r for r in s.split('\n') if r.strip()]
    wd = width or max(W, max(len(r) for r in rows))
    for r in rows:
        assert len(r) <= wd, (r, len(r))
    return top, [r.ljust(wd, '.') for r in rows], left


def sub(p, rowmap=None, repl=None, rows_range=None):
    t, rows, l = p
    rows = list(rows)
    for i, r in enumerate(rows):
        if rows_range is None or i in rows_range:
            for a, b in (repl or {}).items():
                r = r.replace(a, b)
        rows[i] = r
    for i, r in (rowmap or {}).items():
        rows[i] = r
    return t, rows, l


# ---------- FACES & FACIAL HAIR (same B1 anatomy as kids, drawn at adult PADT) ----------

FACIAL_F = {
    'mustache': g('......mmm.....', 10),
    'stubble': g('.....sssss....', 12),
}
FACIAL_S = {
    'mustache': g('...........mm.', 10),
    'stubble': g('.......ssss...', 12),
}


# ---------- EXTRA ADULT HAIRSTYLES (front, back, side) ----------

HAIR_F = dict(BP.HAIR)
HAIR_B = dict(V.HB)
HAIR_S = dict(V.HS)

# Neat low/back bun for Aling Nena (sits lower than kid_14's high top-knot)
HAIR_F['Low bun'] = g('''
.....hHHHh....
...hHHHHHHHh..
..hHHiiHHHHHh.
..HHHHHHHHHHh.
.hHHHHHHHHHHHh
.hHH.HHHHHHHhh
.hh.........hh
.h...........h
''')
HAIR_B['Low bun'] = g('''
.....hHHHh....
...hHHHHHHHh..
..hHHiiHHHHHh.
..HHHHHHHHHHh.
.hHHHHHHHHHHHh
.hHHHHHHHHHHhh
.hHHHHHHHHHHhh
..HHhHHHHhHHh.
..hhHHiHHhhh..
....hHHHHh....
.....hhhh.....
''')
HAIR_S['Low bun'] = g('''
....hHHHh.....
..hHHHHHHHh...
.hHHHiiHHHHh..
.hHHHHHHHHHH..
hHHHHHHHHHHHh.
hHHHHHHHHHHh..
hHHHHHHH......
hHHhHHH.......
hHiHh.........
.hhh..........
''')

# Adult slicked-back hair (Tito / Mang Tonyo)
HAIR_F['Slick back'] = g('''
..............
...hHHHHHHh...
..hHHiiHHHHh..
..HHHHHHHHHH..
.hHHHHHHHHHHh.
.hHH......HHh.
.h...........h
''')
HAIR_B['Slick back'] = g('''
..............
...hHHHHHHh...
..hHHiiHHHHh..
..HHHHHHHHHH..
.hHHHHHHHHHHh.
.hHHHHHHHHHHh.
.hHHHHHHHHHHh.
..HHHHHHHHHH..
..hHHHHHHHHh..
...hhHHHHhh...
.....hhhh.....
''')
HAIR_S['Slick back'] = g('''
..............
...hHHHHHH....
..hHHiiHHHH...
.hHHHHHHHHHh..
.hHHHHHHHHHH..
hHHHHHHHH..h..
hHHHHHHH......
.hhHHHH.......
..hhHH........
...hh.........
''')

# Elder bun for Lola (soft rounded bun on top, wispy sides)
HAIR_F['Lola bun'] = g('''
.....hHHh.....
....hHiHHh....
.....hhhh.....
....hHHHHh....
...hHHHHHHh...
..hHHiiHHHHh..
..HHHHHHHHHH..
.hHH.HHHH.HHh.
.hh........hh.
''', -3)
HAIR_B['Lola bun'] = g('''
.....hHHh.....
....hHiHHh....
.....hhhh.....
....hHHHHh....
...hHHHHHHh...
..hHHiiHHHHh..
..HHHHHHHHHH..
.hHHHHHHHHHHh.
.hHHHHHHHHHHh.
..hHHHHHHHHh..
...hhHHHHhh...
.....hhhh.....
''', -3)
HAIR_S['Lola bun'] = g('''
...hHHh.......
..hHiHHh......
...hhhh.......
....hHHHH.....
..hHHHHHHHh...
.hHHiiHHHHh...
.hHHHHHHHHH...
hHHHHHHHHHH...
hHHHHHHH......
.hhHHHH.......
..hhHH........
...hh.........
''', -3)


# ---------- ADULT TOPS (12 rows tall: grid y=14..25 -> frame y=15..26) ----------
# Regular adult torso (7 px inner body, 12 px shoulder width)
# Broad adult torso (8 px inner body, 14 px shoulder width)

TOP_F = {}
TOP_B = {}
TOP_S = {}

# 1. Regular Tee / Blouse
TOP_F['AdultTee'] = g('''
....tTTTTTt...
..tTTTTTTTTTt.
.tTTTTTTTTTTTt
.TTuTTTTTTTtTT
.TTuTTTTTTTtTT
.SSuTTTTTTTtSs
.SSuTTTTTTTtSs
.SSuTTTTTTTtSs
.SsuTTTTTTTtSs
.SsuTTTTTTTtSs
.SsuTTTTTTTtSs
.Ss.uTTTTTt.Ss
''', 14)
TOP_B['AdultTee'] = TOP_F['AdultTee']
TOP_S['AdultTee'] = g('''
.....tTTTTt...
....tTTTTTTt..
....tTTTTTTt..
....tTTuTTTt..
....tTTutTTt..
....tTTSsTTt..
....tTTSsTTt..
....tTTSsTTt..
....tTTSsTTt..
....tTTSsTTt..
....tTTSsTTt..
....ttTSsTtt..
''', 14)

# 2. Apron Blouse (Aling Nena: blouse + apron front with festive hem 2)
# Slots: T/t/u = blouse, 1 = apron main, 4 = apron shade, 2 = apron trim/pocket
TOP_F['ApronBlouse'] = g('''
....tTTTTTt...
..tTT1TTT1TTt.
.tTTT1TTT1TTTt
.TTuT11111TtTT
.TTuT11111TtTT
.SSuT11111TtSs
.SSuT11111TtSs
.SSuT14441TtSs
.SsuT14441TtSs
.SsuT11111TtSs
.SsuT22222TtSs
.Ss.u11111t.Ss
''', 14)
TOP_B['ApronBlouse'] = g('''
....tTTTTTt...
..tTTTTTTTTTt.
.tTTTTTTTTTTTt
.TTuTTTTTTTtTT
.TTuTTTTTTTtTT
.SSuTTTTTTTtSs
.SSuTTTTTTTtSs
.SSuTTTTTTTtSs
.Ssu1111111tSs
.SsuTTTTTTTtSs
.SsuTTTTTTTtSs
.Ss.uTTTTTt.Ss
''', 14)
TOP_S['ApronBlouse'] = g('''
.....tTTTTt...
....tTTTTTTt..
....tTTTT1Tt..
....tTTuT11t..
....tTTut11t..
....tTTSs11t..
....tTTSs11t..
....tTTSs41t..
....tTTSs11t..
....tTTSs11t..
....tTTSs22t..
....ttTSs11t..
''', 14)

# 3. Festive Apron Blouse (Mom: Noche Buena red apron over warm apricot blouse, green hem, gold trim)
# Slots: T/t/u = blouse, 1 = apron main, 4 = apron shade, 2 = green hem, 3 = gold trim
TOP_F['FestiveApron'] = g('''
....tTTTTTt...
..tTT4TTT4TTt.
.tTTT4TTT4TTTt
.TTu4133314tTT
.TTu4111114tTT
.SSu4111114tSs
.SSu4111114tSs
.SSu4144414tSs
.Ssu4144414tSs
.Ssu4111114tSs
.Ssu4222224tSs
.Ss.u41114t.Ss
''', 14)
TOP_B['FestiveApron'] = g('''
....tTTTTTt...
..tTTTTTTTTTt.
.tTTTTTTTTTTTt
.TTuTTTTTTTtTT
.TTuTTTTTTTtTT
.SSuTTTTTTTtSs
.SSuTTTTTTTtSs
.SSuTTTTTTTtSs
.Ssu1133111tSs
.SsuTTTTTTTtSs
.SsuTTTTTTTtSs
.Ss.uTTTTTt.Ss
''', 14)
TOP_S['FestiveApron'] = g('''
.....tTTTTt...
....tTTTTTTt..
....tTTTT1Tt..
....tTTuT31t..
....tTTut11t..
....tTTSs11t..
....tTTSs11t..
....tTTSs41t..
....tTTSs11t..
....tTTSs11t..
....tTTSs22t..
....ttTSs11t..
''', 14)

# 4. Vendor Apron Shirt (collared shirt + cream apron + crossbody cooler strap '3')
TOP_F['VendorShirt'] = g('''
....11TT11....
..tT11TT13Tt..
.tTTTTTTT3TTTt
.TTuTT1131TtTT
.TTuTT1311TtTT
.SSuT13111TtSs
.SSuT11111TtSs
.SSuT14441TtSs
.SsuT14441TtSs
.SsuT11111TtSs
.SsuT11111TtSs
.Ss.u44444t.Ss
''', 14)
TOP_B['VendorShirt'] = g('''
....11TT11....
..tT3TTTTTTTt.
.tTTT3TTTTTTTt
.TTuTT3TTTTtTT
.TTuTTT3TTTtTT
.SSuTTTT3TTtSs
.SSuTTTTT3TtSs
.SSuTTTTTTTtSs
.Ssu1111111tSs
.SsuTTTTTTTtSs
.SsuTTTTTTTtSs
.Ss.uTTTTTt.Ss
''', 14)
TOP_S['VendorShirt'] = g('''
.....t111Tt...
....tTT13TTt..
....tTT3TT1t..
....tTT3uT1t..
....tTTut11t..
....tTTSs11t..
....tTTSs11t..
....tTTSs41t..
....tTTSs11t..
....tTTSs11t..
....tTTSs11t..
....ttTSs44t..
''', 14)

# 5. Broad Towel Polo (Mang Tonyo: broad collared polo + good-morning towel '1'/'4' on shoulder)
TOP_F['TowelPolo'] = g('''
...11TTTT11...
.tT111TT11TTTt
tTTT11TT1TTTTt
TTuT11TTTTTtTT
TTuT14TT1TTtTT
SSuT14TTTTTtSs
SSuT14TTTTTtSs
SSuT44TTTTTtSs
SsuTTTTTTTTtSs
SsuTTTTTTTTtSs
SsuTTTTTTTTtSs
Ss.uTTTTTTt.Ss
''', 14)
TOP_B['TowelPolo'] = g('''
...11TTTT11...
.tTTTTTT111TTt
tTTTTTTT11TTTt
TTuTTTTT11TtTT
TTuTTTTT14TtTT
SSuTTTTT14TtSs
SSuTTTTT14TtSs
SSuTTTTT44TtSs
SsuTTTTTTTTtSs
SsuTTTTTTTTtSs
SsuTTTTTTTTtSs
Ss.uTTTTTTt.Ss
''', 14)
TOP_S['TowelPolo'] = g('''
....t1111Tt...
...tTT111TTt..
...tTT14TTTt..
...tTT14TTTt..
...tTT14TTTt..
...tTTSsTTTt..
...tTTSsTTTt..
...tTTSsTTTt..
...tTTSsTTTt..
...tTTSsTTTt..
...tTTSsTTTt..
...ttTSsTTtt..
''', 14)

# 6. Broad Sando (Tambay: classic sleeveless Filipino tank top, bare shoulders & arms)
TOP_F['Sando'] = g('''
...tTTsSsTTt..
.SStTTsSsTTtSs
SStTTTTTTTTtSs
SStTuTTTTTTtSs
SStTuTTTTTTtSs
SSsTuTTTTTTtSs
SSsTuTTTTTTtSs
SSsTuTTTTTTtSs
SssTuTTTTTTtSs
SssTuTTTTTTtSs
SssTuTTTTTTtSs
Ss..uTTTTTt.Ss
''', 14)
TOP_B['Sando'] = g('''
...tTTsSsTTt..
.SStTTsSsTTtSs
SStTTTTTTTTtSs
SStTuTTTTTTtSs
SStTuTTTTTTtSs
SSsTuTTTTTTtSs
SSsTuTTTTTTtSs
SSsTuTTTTTTtSs
SssTuTTTTTTtSs
SssTuTTTTTTtSs
SssTuTTTTTTtSs
Ss..uTTTTTt.Ss
''', 14)
TOP_S['Sando'] = g('''
....tTTSsTt...
...tTTTSsTTt..
...tTTTSsTTt..
...tTTuSsTTt..
...tTTuSsTTt..
...tTTuSsTTt..
...tTTuSsTTt..
...tTTuSsTTt..
...tTTuSsTTt..
...tTTuSsTTt..
...tTTuSsTTt..
...ttTuSsTtt..
''', 14)

# 7. Broad Barong (Tito: long-sleeved/short-sleeved cream embroidered barong Tagalog)
# Slots: T/t/u = cream barong, 1 = subtle vertical embroidery stripe, 2 = buttons
TOP_F['Barong'] = g('''
...tTTTTTTTt..
.tTTT1TTT1TTTt
tTTTT1T2T1TTTt
TTuTT1TTT1TtTT
TTuTT1T2T1TtTT
SSuTT1TTT1TtSs
SSuTT1T2T1TtSs
SSuTT1TTT1TtSs
SsuTT1TTT1TtSs
SsuTTTTTTTTtSs
SsuTTTTTTTTtSs
Ss.uTTTTTTt.Ss
''', 14)
TOP_B['Barong'] = g('''
...tTTTTTTTt..
.tTTTTTTTTTTTt
tTTTTTTTTTTTTt
TTuTTTTTTTTtTT
TTuTTTTTTTTtTT
SSuTTTTTTTTtSs
SSuTTTTTTTTtSs
SSuTTTTTTTTtSs
SsuTTTTTTTTtSs
SsuTTTTTTTTtSs
SsuTTTTTTTTtSs
Ss.uTTTTTTt.Ss
''', 14)
TOP_S['Barong'] = g('''
....tTTTTTt...
...tTTTTTTTt..
...tTTTTTTTt..
...tTTuTTTTt..
...tTTutTTTt..
...tTTSsTTTt..
...tTTSsTTTt..
...tTTSsTTTt..
...tTTSsTTTt..
...tTTSsTTTt..
...tTTSsTTTt..
...ttTSsTTtt..
''', 14)

# 8. Open Cardigan (Crowd 0: open cardigan over inner shirt X)
TOP_F['Cardigan'] = g('''
....tTXXXTt...
..tTTTXXXTTTt.
.tTTTTXXXTTTTt
.TTuTTXXXTTtTT
.TTuTTXXXTTtTT
.TTuTTXXXTTtTT
.TTuTTXXXTTtTT
.TTuTTXXXTTtTT
.TTuTTXXXTTtTT
.TTuTTXXXTTtTT
.TTuTTXXXTTtTT
.Ss.uTXXXTt.Ss
''', 14)
TOP_B['Cardigan'] = sub(TOP_F['Cardigan'], repl={'X': 'T'})
TOP_S['Cardigan'] = g('''
.....tTTTXX...
....tTTuTTXX..
....tTTuTTXX..
....tTTuTTXX..
....tTTuTTXX..
....tTTuTTXX..
....tTTuTTXX..
....tTTuTTXX..
....tTTuTTXX..
....tTTuTTXX..
....tTTttTXX..
....tTTSsTXX..
''', 14)

# 9. Broad Festive Polo (Crowd 1)
TOP_F['BroadPolo'] = g('''
...11TTTT11...
.tT11TTTT11TTt
tTTTTTT1TTTTTt
TTuTTTTTTTTtTT
TTuTTTT1TTTtTT
SSuTTTTTTTTtSs
SSuTTTTTTTTtSs
SSuTTTTTTTTtSs
SsuTTTTTTTTtSs
SsuTTTTTTTTtSs
SsuTTTTTTTTtSs
Ss.uTTTTTTt.Ss
''', 14)
TOP_B['BroadPolo'] = sub(TOP_F['BroadPolo'], repl={'1': 'T'}, rows_range=range(2, 12))
TOP_S['BroadPolo'] = g('''
....t1111Tt...
...tTT11TTTt..
...tTTTTTTTt..
...tTTuTTTTt..
...tTTutTTTt..
...tTTSsTTTt..
...tTTSsTTTt..
...tTTSsTTTt..
...tTTSsTTTt..
...tTTSsTTTt..
...tTTSsTTTt..
...ttTSsTTtt..
''', 14)

# 10. Adult Holiday Sweater (Crowd 2)
TOP_F['AdultSweater'] = g('''
....tTTTTTt...
..tTTTTTTTTTt.
.tTTTTTTTTTTTt
.T1T1T1T1T1T1T
.1T1T1T1T1T1T1
.TTuTTTTTTTtTT
.TTuT1TTT1TtTT
.TTuTTTTTTTtTT
.TTuTTTTTTTtTT
.TTuTTTTTTTtTT
.22u2222222t22
.Ss.u22222t.Ss
''', 14)
TOP_B['AdultSweater'] = TOP_F['AdultSweater']
TOP_S['AdultSweater'] = g('''
.....tTTTTt...
....tTTTTTTt..
....tTTTTTTt..
....t1T1T1Tt..
....tT1T1T1t..
....tTTutTTt..
....tTTuTTTt..
....tTTuTTTt..
....tTTuTTTt..
....tTTuTTTt..
....t222222t..
....t22Ss22t..
''', 14)

# 11. Broad Tee (Crowd 3)
TOP_F['BroadTee'] = g('''
...tTTTTTTTt..
.tTTTTTTTTTTTt
tTTTTTTTTTTTTt
TTuTTTTTTTTtTT
TTuTTTTTTTTtTT
SSuTTTTTTTTtSs
SSuTTTTTTTTtSs
SSuTTTTTTTTtSs
SsuTTTTTTTTtSs
SsuTTTTTTTTtSs
SsuTTTTTTTTtSs
Ss.uTTTTTTt.Ss
''', 14)
TOP_B['BroadTee'] = TOP_F['BroadTee']
TOP_S['BroadTee'] = TOP_S['Barong']

# 12. Petite Elder Blouse (Lola: 10-row torso matching kid height slot, soft sleeves)
TOP_F['LolaBlouse'] = g('''
....tTTTTTt...
..tTTTTTTTTTt.
.tTTTTTTTTTTTt
.TTuTTTTTTTtTT
.TTuTTTTTTTtTT
.TTuTTTTTTTtTT
.TTuTTTTTTTtTT
.SSuTTTTTTTtSs
.SsuTTTTTTTtSs
.Ss.uTTTTTt.Ss
''', 14)
TOP_B['LolaBlouse'] = TOP_F['LolaBlouse']
TOP_S['LolaBlouse'] = g('''
.....tTTTTt...
....tTTTTTTt..
....tTTTTTTt..
....tTTuTTTt..
....tTTuTTTt..
....tTTutTTt..
....tTTutTTt..
....tTTSsTTt..
....tTTSsTTt..
....ttTSsTtt..
''', 14)


# ---------- ADULT BOTTOMS (grid y=26..36 -> frame y=27..37) ----------

BOT_F = {}
BOT_S = {}

BOT_F['Pants'] = g('''
.ss.PPPPPPp.ss
....PPPPPPp...
....PPPpPPp...
....PPp.PPp...
....PPp.PPp...
....PPp.PPp...
....PPp.PPp...
....PPp.PPp...
....PPp.PPp...
....PPp.PPp...
....ppp.ppp...
''', 26)
BOT_S['Pants'] = g('\n'.join(
    ['.....PPPPPp...'] * 3 + ['.....PPpPPp...'] * 7 + ['.....pppppp...']
), 26)

BOT_F['BroadPants'] = g('''
ss.PPPPPPPPpss
...PPPPPPPPp..
...PPPPpPPPp..
....PPp.PPp...
....PPp.PPp...
....PPp.PPp...
....PPp.PPp...
....PPp.PPp...
....PPp.PPp...
....PPp.PPp...
....ppp.ppp...
''', 26)
BOT_S['BroadPants'] = g('\n'.join(
    ['....PPPPPPp...'] * 3 + ['.....PPpPPp...'] * 7 + ['.....pppppp...']
), 26)

BOT_F['BroadShorts'] = g('''
ss.PPPPPPPPpss
...PPPPPPPPp..
...PPPPpPPPp..
....PPp.PPp...
....PPp.PPp...
....SSs.SSs...
....SSs.SSs...
....SSs.SSs...
....SSs.SSs...
....SSs.SSs...
....SSs.SSs...
''', 26)
BOT_S['BroadShorts'] = g('\n'.join(
    ['....PPPPPPp...'] * 3 + ['.....PPpPPp...'] * 2 + ['.....SSsSSs...'] * 6
), 26)

# Midi skirt for adult women (Aling Nena, Mom, Crowd Titas): longer than kid skirt
BOT_F['MidiSkirt'] = g('''
.ss.PPPPPPp.ss
...PPPPPPPPp..
...PPPPPPPPp..
..PPPPPPPPPPp.
..PPPPPPPPPPp.
..PPPPPPPPPPp.
..PPPPPPPPPPp.
..ppppppppppp.
....SSs.SSs...
....SSs.SSs...
....SSs.SSs...
''', 26)
BOT_S['MidiSkirt'] = g('''
.....PPPPPp...
....PPPPPPPp..
....PPPPPPPp..
...PPPPPPPPPp.
...PPPPPPPPPp.
...PPPPPPPPPp.
...PPPPPPPPPp.
...pppppppppp.
.....SSsSSs...
.....SSsSSs...
.....SSsSSs...
''', 26)

# Lola long skirt (for petite elder grid where torso ends at grid y=23, legs y=24..34)
BOT_F['LolaSkirt'] = g('''
.ss.PPPPPPp.ss
...PPPPPPPPp..
...PPPPPPPPp..
..PPPPPPPPPPp.
..PPPPPPPPPPp.
..PPPPPPPPPPp.
..PPPPPPPPPPp.
..PPPPPPPPPPp.
..ppppppppppp.
....SSs.SSs...
....SSs.SSs...
''', 24)
BOT_S['LolaSkirt'] = g('''
.....PPPPPp...
....PPPPPPPp..
....PPPPPPPp..
...PPPPPPPPPp.
...PPPPPPPPPp.
...PPPPPPPPPp.
...PPPPPPPPPp.
...PPPPPPPPPp.
...pppppppppp.
.....SSsSSs...
.....SSsSSs...
''', 24)


# ---------- ADULT SHOES (grid y=37..39 for standard adults, y=35..37 for Lola) ----------

def make_shoes(top_y):
    sf = {
        'Sneakers': g('''
....wwn.wwn...
...FFFf.FFFf..
...fff..fff...
''', top_y),
        'Tsinelas': g('''
....SSs.SSs...
...SVSs.SVSs..
...ggg..ggg...
''', top_y),
        'Dress': g('''
....ppp.ppp...
...FFFf.FFFf..
...fff..fff...
''', top_y),
    }
    ss = {
        'Sneakers': g('''
.....wwnwwn...
.....FFfFFFf..
.....fffffff..
''', top_y),
        'Tsinelas': g('''
.....SSsSSs...
.....SVsSSVs..
.....ggggggg..
''', top_y),
        'Dress': g('''
.....pppppp...
.....FFfFFFf..
.....fffffff..
''', top_y),
    }
    return sf, ss


SHOE_F_STD, SHOE_S_STD = make_shoes(37)
SHOE_F_LOLA, SHOE_S_LOLA = make_shoes(35)


# ---------- BUILD ENGINE ----------

def adult_palette(c):
    p = {
        '7': '#c8303c', '8': '#8a1f2a', '9': '#5a1418',
        'E': '#2a1a14', 'r': '#9a4a3c', 'W': '#fff8ec',
        'w': '#ece4d2', 'n': '#c9bfae', 'g': '#6a5a50',
        'G': '#7d8794', 'L': '#2f8a5f', 'R': '#d62839',
    }
    p['S'], p['s'] = SKIN[c['skin']]
    p['H'], p['h'], p['i'] = ADULT_HAIR[c['hair_col']]
    p['b'] = p['h']
    p['m'] = p['h']  # mustache uses hair dark shade (no black!)
    p['T'], p['t'], p['u'] = c['top_col']
    p.update(c.get('extra', {}))
    p['P'], p['p'] = c['bot_col']
    p['F'], p['f'] = c.get('shoe_col', ('#5a3a2a', '#2a1a14'))
    return {k: hx(v) for k, v in p.items()}


def adult_layers(c, v):
    petite = c.get('petite', False)
    sf = SHOE_F_LOLA if petite else SHOE_F_STD
    ss = SHOE_S_LOLA if petite else SHOE_S_STD

    if v == 'F':
        L = [
            V.FACE['F'],
            BP.MOUTH[c.get('mouth', 'small')],
        ]
        if c.get('facial') in FACIAL_F:
            L.append(FACIAL_F[c['facial']])
        L += [
            TOP_F[c['top']],
            BOT_F[c['bottom']],
            sf[c['shoes']],
            HAIR_F[c['hair']],
        ]
        A = BP.ACC
    elif v == 'B':
        L = [
            V.FACE['B'],
            TOP_B[c['top']],
            BOT_F[c['bottom']],
            sf[c['shoes']],
            HAIR_B[c['hair']],
        ]
        A = V.AB
    else:
        L = [
            V.FACE['S'],
        ]
        if c.get('facial') in FACIAL_S:
            L.append(FACIAL_S[c['facial']])
        L += [
            TOP_S[c['top']],
            BOT_S[c['bottom']],
            ss[c['shoes']],
            HAIR_S[c['hair']],
        ]
        A = V.AS

    for a in c.get('acc', []):
        if a == 'Glasses' and v == 'B':
            continue
        L.append(A[a])
        if a == 'Earmuffs':
            L.append(A['Earmuffs2'])
    return L


def draw_adult(L, pal, padt):
    im = Image.new('RGBA', (FW, FH), (0, 0, 0, 0))
    for top, rows, left in L:
        for y, r in enumerate(rows):
            for x, ch in enumerate(r):
                if ch != '.' and ch in pal:
                    px = x + left + 2
                    py = top + y + padt
                    if 0 <= px < FW and 0 <= py < FH:
                        im.putpixel((px, py), pal[ch])
    return im


def adult_frames(c):
    pal = adult_palette(c)
    petite = c.get('petite', False)
    padt = 3 if petite else 1
    # For skirts, only lift/stride below the skirt hem so the hem stays crisp!
    skirt = c['bottom'] in ('MidiSkirt', 'LolaSkirt')
    if petite:
        legs = {'bands': ((6, 8), (10, 12)), 'knee': 37, 'split': 10, 'r0': 36}
    elif skirt:
        legs = {'bands': ((6, 8), (10, 12)), 'knee': 36, 'split': 10, 'r0': 35}
    else:
        legs = {'bands': ((6, 8), (10, 12)), 'knee': 34, 'split': 10, 'r0': 29}

    out = {}
    for v in 'FBS':
        st = draw_adult(adult_layers(c, v), pal, padt)
        out[v] = BW.cycle(st, v, legs)
    return out


# ---------- THE 7 NAMED ADULTS + 4 ENDING STORY CROWD ADULTS ----------

CREAM = '#f6efe2'
CREAM_SH = '#c9c0b2'
RED = ('#c8303c', '#8a1f2a', '#e0646a')
GREEN = ('#2f8a5f', '#1d5e3f', '#63c38d')

ADULTS = [
    # 1. Aling Nena — Sari-Sari Store owner
    dict(
        id='aling_nena',
        d='Aling Nena (teal blouse, cream apron, holly clip)',
        skin='medium',
        hair='Low bun',
        hair_col='darkbrown',
        top='ApronBlouse',
        top_col=('#3aa6a0', '#267874', '#66c9c2'),
        bottom='MidiSkirt',
        bot_col=('#5a4438', '#3f2f26'),
        shoes='Tsinelas',
        mouth='smile',
        acc=['Holly clip'],
        extra={'1': CREAM, '4': CREAM_SH, '2': '#c8303c', 'V': '#3aa6a0'},
    ),
    # 2. Mom — 10:00 PM curfew mom (festive green blouse, red Noche Buena apron, navy skirt)
    dict(
        id='mom',
        d='Mom (green blouse, red festive apron, navy skirt)',
        skin='medium',
        hair='Bob',
        hair_col='black',
        top='FestiveApron',
        top_col=GREEN,
        bottom='MidiSkirt',
        bot_col=('#3a4660', '#283246'),
        shoes='Tsinelas',
        mouth='flat',
        extra={'1': '#c8303c', '4': '#8a1f2a', '2': CREAM, '3': '#e0a92e', 'V': '#c8303c'},
    ),
    # 3. Lola — Petite grandmother (silver bun, glasses, lavender blouse, festive scarf)
    dict(
        id='lola',
        d='Lola (silver bun, glasses, lavender blouse, scarf)',
        petite=True,
        skin='tan',
        hair='Lola bun',
        hair_col='silver',
        top='LolaBlouse',
        top_col=('#8a5aa8', '#623d7a', '#b084cc'),
        bottom='LolaSkirt',
        bot_col=('#5a4468', '#3e2e4a'),
        shoes='Tsinelas',
        mouth='smile',
        acc=['Glasses', 'Scarf'],
        extra={'1': CREAM, '3': '#c8303c', '4': CREAM, 'V': '#8a5aa8'},
    ),
    # 4. Mang Tonyo — Tricycle driver / neighbor (blue polo, good-morning towel, mustache)
    dict(
        id='mang_tonyo',
        d='Mang Tonyo (cobalt polo, shoulder towel, mustache)',
        skin='tan',
        hair='Side part',
        hair_col='black',
        facial='mustache',
        top='TowelPolo',
        top_col=('#3f6fc0', '#2a4e8c', '#6f98d8'),
        bottom='BroadPants',
        bot_col=('#3a3e4c', '#262934'),
        shoes='Tsinelas',
        mouth='small',
        extra={'1': CREAM, '4': CREAM_SH, 'V': '#3f6fc0'},
    ),
    # 5. Vendor — Ice candy vendor (khaki sun cap, sky shirt, cream apron + cooler strap)
    dict(
        id='vendor',
        d='Vendor (khaki cap, sky shirt, vendor apron)',
        skin='tan',
        hair='Messy',
        hair_col='darkbrown',
        top='VendorShirt',
        top_col=('#5aa0c8', '#3c7aa0', '#8cc4e0'),
        bottom='Pants',
        bot_col=('#3f4d75', '#2c3756'),
        shoes='Tsinelas',
        mouth='grin',
        acc=['Cap'],
        extra={
            '1': CREAM, '4': CREAM_SH, '3': '#7a4a2a',
            '7': '#c9a56a', '8': '#9a7a48', '9': '#7a5e34',
            'V': '#5aa0c8',
        },
    ),
    # 6. Tambay — Bench tambay (buzz cut, stubble, white sando, olive shorts, tsinelas)
    dict(
        id='tambay',
        d='Tambay (buzz cut, stubble, white sando, green shorts)',
        skin='tan',
        hair='Buzz',
        hair_col='black',
        facial='stubble',
        top='Sando',
        top_col=('#f3ede2', '#c9c0b2', '#ffffff'),
        bottom='BroadShorts',
        bot_col=('#3a684a', '#264832'),
        shoes='Tsinelas',
        mouth='flat',
        extra={'V': '#3a684a'},
    ),
    # 7. Tito — Story scene neighbor (slicked-back hair, mustache, cream barong, slacks)
    dict(
        id='tito',
        d='Tito (slicked-back hair, mustache, cream barong)',
        skin='deep',
        hair='Slick back',
        hair_col='black',
        facial='mustache',
        top='Barong',
        top_col=('#efe6d4', '#c9bda6', '#fffaf0'),
        bottom='BroadPants',
        bot_col=('#4a4a58', '#32323e'),
        shoes='Dress',
        shoe_col=('#4a3228', '#2a1a14'),
        mouth='smile',
        extra={'1': '#d4c4a2', '2': '#9c8c70'},
    ),
    # 8. Ending story crowd adult 0 — Silver-haired Tita in plum cardigan
    dict(
        id='crowd_0',
        d='Crowd 0 (silver bob, purple cardigan, plum skirt)',
        skin='tan',
        hair='Bob',
        hair_col='silver',
        top='Cardigan',
        top_col=('#7a5296', '#56366e', '#a078bc'),
        bottom='MidiSkirt',
        bot_col=('#4a3858', '#32253d'),
        shoes='Tsinelas',
        mouth='smile',
        extra={'X': CREAM, 'V': '#7a5296'},
    ),
    # 9. Ending story crowd adult 1 — Neighbor uncle in cream holiday polo
    dict(
        id='crowd_1',
        d='Crowd 1 (darkbrown messy, cream polo, slate pants)',
        skin='deep',
        hair='Messy',
        hair_col='black',
        top='BroadPolo',
        top_col=('#efe6d4', '#c9bda6', '#fffaf0'),
        bottom='BroadPants',
        bot_col=('#5a5a68', '#3e3e4a'),
        shoes='Sneakers',
        mouth='smile',
        extra={'1': '#2f8a5f'},
    ),
    # 10. Ending story crowd adult 2 — Neighbor Tita in gold holiday sweater
    dict(
        id='crowd_2',
        d='Crowd 2 (long darkbrown, gold sweater, maroon skirt)',
        skin='medium',
        hair='Long',
        hair_col='darkbrown',
        top='AdultSweater',
        top_col=('#e0a92e', '#b07e1c', '#f5cf6a'),
        bottom='MidiSkirt',
        bot_col=('#7a2f3c', '#561e28'),
        shoes='Sneakers',
        mouth='smile',
        acc=['Headband'],
        extra={'1': CREAM, '2': '#c8303c', '7': '#c8303c'},
    ),
    # 11. Ending story crowd adult 3 — Neighbor Kuya in blue tee + navy cap
    dict(
        id='crowd_3',
        d='Crowd 3 (navy cap, blue tee, navy pants)',
        skin='tan',
        hair='Messy',
        hair_col='black',
        top='BroadTee',
        top_col=('#3f6fc0', '#2a4e8c', '#6f98d8'),
        bottom='BroadPants',
        bot_col=('#2a3552', '#1d253a'),
        shoes='Sneakers',
        mouth='grin',
        acc=['Cap'],
        extra={'7': '#2a3f6a', '8': '#1d2b4a', '9': '#1d2b4a'},
    ),
]
