import Bparts as BP
W=14
def g(s, top=0, left=0, width=None):
    rows=[r for r in s.split('\n') if r.strip()]
    wd=width or max(W,max(len(r) for r in rows))
    for r in rows: assert len(r)<=wd,(r,len(r))
    return top,[r.ljust(wd,'.') for r in rows],left
def mirror(p):
    t,rows,l=p; return t,[r[::-1] for r in rows],l
def sub(p, rowmap=None, repl=None, rows_range=None):
    t,rows,l=p; rows=list(rows)
    for i,r in enumerate(rows):
        if rows_range is None or i in rows_range:
            for a,b in (repl or {}).items(): r=r.replace(a,b)
        rows[i]=r
    for i,r in (rowmap or {}).items(): rows[i]=r
    return t,rows,l

# ---------- FACE ----------
FACE={'F':BP.FACE,'B':sub(BP.FACE,repl={'E':'S'}),'S':g('''
....sSSSSs....
..sSSSSSSSSs..
.sSSSSSSSSSSs.
.sSSSSSSSSSS..
.sSSSSSSSSSSS.
.sSSSSSSSSSSS.
.sSSSSSSSSESS.
..sSSsSSSSESS.
..sSSsSSSSSSSs
...sSSSSSSrSs.
....ssSSSSss..
......sSSs....
''',2)}

# ---------- HAIR back ----------
MESSY_B='''
.....hHHHh....
...hHHHHHHHh..
..hHHiiHHHHHh.
..HHHHHHHHHHh.
.hHHHHHHHHHHHh
.hHHHHHHHHHHhh
.hHHHHHHHHHHhh
..HHHHHHHHHHh.
..hHHHHHHHHHh.
...hHHHHHHHh..
....hhHHHhh...
......hhh.....
'''
mb=[r for r in MESSY_B.split('\n') if r]
HB={}
HB['Messy']=g(MESSY_B)
HB['Spiky']=g('\n'.join(['...h..h..h....','..hHhhHhhHh.h.','..hHHHHiHHHhh.','.hHHHHHHHHHHh.','.hHHHHHHHHHHHh']+mb[5:]))
HB['Side part']=g('\n'.join(['..............','...hHHHHHHh...','..hHHHHHiiHh..']+mb[3:]))
HB['Buzz']=g('''
..............
..............
....hhhhhh....
...hHHiHHHhh..
..hHHHHHHHHHh.
..hHHHHHHHHHh.
..hHHHHHHHHHh.
..hHHHHHHHHHh.
...hHHHHHHHh..
....hhhhhhh...
''')
HB['Curly']=g('''
....hHhHhH....
..hHiHHiHHHh..
.hHHHHHHHHHHh.
hHiHHHHHHHiHHh
hHHHHHHHHHHHHh
hHHHHHHHHHHHHh
hHHiHHHHHHiHHh
.hHHHHHHHHHHh.
.hHHHHHHHHHHh.
..hhHHHHHHhh..
...hhhhhhhh...
''')
HB['Bowl']=g('\n'.join(['....hHHHHh....','..hHHHHHHHHh..','.hHHiiHHHHHHh.']+['.hHHHHHHHHHHHh']*6+['.hhhhhhhhhhhhh']))
HB['Long']=g('\n'.join(mb[:5]+['.hHHHHhHHHHHhh']*10+['..hHHHHHHHHh..','...hhHHHHhh...']))
HB['Ponytail']=g('\n'.join(mb[:8]+['..hHHH77HHHHh.','....hhHHhh....','.....hHHh.....','.....hHHh.....','.....hHHh.....','.....hHHh.....','......hh......']))
HB['Bob']=g('\n'.join(mb[:3]+['.hHHHHHHHHHHhh']+['hHHHHHHHHHHHHh']*7+['.hhhhhhhhhhhh.']))
pb=['..'+r+'..' for r in mb]
pb[5]='..7'+mb[5][1:]+'7.'
for i,(a,b) in zip(range(6,10),[('.hHh','hHh.'),('.hHh','hHh.'),('.hHh','hHh.'),('..hh','hh..')]):
    pb[i]=a+pb[i][4:14]+b
HB['Pigtails']=g('\n'.join(pb),0,-2)
HB['Bun']=g('\n'.join(['.....hHHh.....','....hHiHHh....','.....hhhh.....','.....hHHHh....']+mb[1:]),-3)

# ---------- HAIR side (facing right) ----------
MESSY_S='''
....hHHHh.....
..hHHHHHHHh...
.hHHHiiHHHHh..
.hHHHHHHHHHH..
hHHHHHHHHHHHh.
hHHHHHHHH..H..
hhHHHHHH......
.hhHHHH.......
.hhHHH........
..hhH.........
..hhh.........
...hh.........
'''
ms=[r for r in MESSY_S.split('\n') if r]
HS={}
HS['Messy']=g(MESSY_S)
HS['Spiky']=g('\n'.join(['...h.h..h.....','..hHhHhhHh....','.hHHHHHiHHh...','.hHHHHHHHHHh..','hHHHHHHHHHHHh.','hHHHHHHHH.HHh.']+ms[6:]))
HS['Buzz']=g('''
..............
..............
....hhhhh.....
..hHHiHHHh....
.hHHHHHHHHh...
.hHHHHHHH.....
.hHHHHHH......
.hHHHHH.......
.hHHHH........
..hHH.........
..hh..........
''')
HS['Curly']=g('''
....hHhHh.....
..hHiHHiHHh...
.hHHHHHHHHHh..
hHiHHHHHHHiHh.
hHHHHHHHHHHHHh
hHHHHHHHH.HHh.
hHHHHHHH......
hhHHHHH.......
.hHHHH........
.hhHH.........
..hh..........
''')
HS['Side part']=g('\n'.join(['..............','..hHHHHHHh....','.hHHHHiiHHHh..','.hHHHHHHHHHHh.','hHHHHHHHHHHHh.','hHHHHHHHHHHh..']+ms[6:]))
HS['Bowl']=g('\n'.join(ms[:2]+['.hHHiiHHHHHh..','.hHHHHHHHHHHh.','hHHHHHHHHHHHh.','hHHHHHHHHHHHh.','hhhhhhhhhhhhh.','.hHHHH........','.hHHHH........','.hhhhh........']))
HS['Long']=g('\n'.join(ms[:5]+['hHHHHHHHHHHh..','hHHHHHHH......','hHHHHHH.......','hHHHHH........','hHHHH.........','hHHHH.........','hHHHHh........','hHHHHh........','hHHHHh........','.hHHHh........','.hHHHh........','.hHHh.........','.hhh..........']))
ps=['..'+r for r in ms]
ps[3]='..7'+ps[3][3:]; ps[4]='.h7'+ps[4][3:]
for i,pre in zip(range(5,11),['hHh','hHh','hH.','hH.','hHh','.hh']):
    ps[i]=pre+ps[i][3:]
HS['Ponytail']=g('\n'.join(ps),0,-2)
HS['Bob']=g('\n'.join(ms[:3]+['hHHHHHHHHHHH..','hHHHHHHHHHHHh.','hHHHHHHHHHHh..','hHHHHHHHH.....','hHHHHHHH......']+['hHHHHHH.......']*3+['hhhhhhh.......']))
HS['Pigtails']=g('\n'.join(ms[:9]+['..hh7.........','..hHHh........','..hHHh........','..hHHh........','...hHh........','...hh.........']))
HS['Bun']=g('\n'.join(['...hHHh.......','..hHiHHh......','...hhhh.......','....hHHHh.....','..hHHHHHHHh...','.hHHHiiHHHHh..','.hHHHHHHHHHH..','hHHHHHHHHHHHh.','hHHHHHHHHHHh..']+ms[6:]),-3)

# ---------- TOPS ----------
def top_back(name):
    p=BP.TOP[name]
    if name=='Jacket': return sub(p,repl={'X':'T'})
    if name=='Polo': return sub(p,repl={'1':'T'},rows_range=range(2,10))
    if name=='Hoodie':
        return sub(p,repl={'1':'T'},rowmap={0:'...tTTTTTTt...',1:'..tTTTTTTTTTt.',2:'.tTTttttttTTTt',6:'.TTuTTTTTTTtTT',7:'.TTuTTTTTTTtTT',8:'.TTuTTTTTTTtTT'})
    return p
TS={}
TS['Tee']=g('''
.....tTTTTt...
....tTTTTTTt..
....tTTTTTTt..
....tTTuTTTt..
....tTTutTTt..
....tTTSsTTt..
....tTTSsTTt..
....tTTSsTTt..
....tTTSsTTt..
....ttTSsTtt..
''',14)
t,r,l=TS['Tee']
TS['Striped tee']=(t,[ (x[:5]+''.join('1' if (c=='T' and not 7<=j+5<=8) else c for j,c in enumerate(x[5:11]))+x[11:]) if i in (3,5,7) else x for i,x in enumerate(r)],0)
TS['Polo']=sub(TS['Tee'],rowmap={0:'.....t111Tt...',1:'....tTT11TTt..'})
TS['Jersey']=g('''
.....tTSsTt...
....tTTSsTTt..
....tTTSsTTt..
....tTTSsTTt..
....tTTSsTTt..
....tTTSsTTt..
....tTTSsTTt..
....tTTSsTTt..
....tTTSsTTt..
....ttTSsTtt..
''',14)
TS['Sweater']=g('''
.....tTTTTt...
....tTTTTTTt..
....tTTTTTTt..
....t1T1T1Tt..
....tT1T1T1t..
....tTTutTTt..
....tTTuTTTt..
....tTTuTTTt..
....t222222t..
....t22Ss22t..
''',14)
TS['Hoodie']=g('''
...ttTTTTTt...
...tTTtTTTTt..
...ttTTTTTTt..
....tTTuTTTt..
....tTTuTTTt..
....tTTuTTTt..
....tTTuTTTt..
....tTTuTTTt..
....tTTttTTt..
....ttTSsTtt..
''',14)
TS['Jacket']=g('''
.....tTTTXX...
....tTTuTTXX..
....tTTuTTXX..
....tTTuTTXX..
....tTTuTTXX..
....tTTuTTXX..
....tTTuTTXX..
....tTTuTTXX..
....tTTttTXX..
....tTTSsTXX..
''',14)

BS={}
BS['Shorts']=g('\n'.join(['.....PPPPPp...']*3+['.....PPpPPp...']*2+['.....SSsSSs...']*5),24)
BS['Pants']=g('\n'.join(['.....PPPPPp...']*3+['.....PPpPPp...']*6+['.....pppppp...']),24)
BS['Skirt']=g('\n'.join(['....PPPPPPPp..','...PPPPPPPPPp.','...PPPPPPPPPPp','....ppppppppp.']+['.....SSsSSs...']*6),24)
SS={}
SS['Sneakers']=g('''
.....wwnwwn...
.....FFfFFFf..
.....fffffff..
''',34)
SS['Tsinelas']=g('''
.....SSsSSs...
.....SVsSSVs..
.....ggggggg..
''',34)

# ---------- ACCESSORIES ----------
AB={a:p for a,p in BP.ACC.items()}
AB['Glasses']=g('..............',7)
AB['Beanie']=mirror(BP.ACC['Beanie'])
AB['Holly clip']=mirror(BP.ACC['Holly clip'])
t,r,l=BP.ACC['Scarf']; AB['Scarf']=(t,r[:2],l)
AB['Cap']=g('''
.....8888.....
...87777778...
..8777777778..
..7777..7777..
.877777777778.
.8888888888888
''',-1)
AS={}
AS['Glasses']=g('''
.........GGGG.
......GGGG..G.
.........G..G.
.........GGGG.
''',7)
AS['Beanie']=g('''
....111.......
...11111......
..777777777...
.77777777777..
7777777777777.
7777777777778.
9999999999999.
9999999999999.
''',-3)
AS['Antlers']=g('''
....A.A.A.....
....AAAAA.....
.....A.A......
.....A.A......
''',-3)
AS['Earmuffs']=g('....888.......',-1)
AS['Earmuffs2']=g('''
....77........
...7777.......
...7777.......
....77........
''',8)
AS['Scarf']=g('''
.....313131...
....31313131..
....13........
....31........
....44........
''',13)
AS['Holly clip']=g('''
....LL........
...LRRL.......
....LL........
''',2)
AS['Headband']=g('7777777777777.',4)
AS['Cap']=g('''
...8888.........
.877777778......
87777777778.....
777777777777....
7777777777779999
''',-1,0,16)
