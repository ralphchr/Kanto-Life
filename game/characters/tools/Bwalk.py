from PIL import Image
import Bparts as BP, Bviews as V
from Bcompose import hx, SKIN, HAIR
FW,FH=18,41; PADT=4
def palette(c):
    p={'7':'#c8303c','8':'#8a1f2a','9':'#5a1418','E':'#2a1a14','r':'#9a4a3c','W':'#fff8ec','B':'#e88a78','w':'#ece4d2','n':'#c9bfae','g':'#6a5a50','G':'#7d8794','L':'#2f8a5f','R':'#d62839'}
    p['S'],p['s']=SKIN[c['skin']]; p['H'],p['h'],p['i']=HAIR[c['hair_col']]; p['b']=p['h']
    p['T'],p['t'],p['u']=c['top_col']; p.update(c.get('extra',{})); p.update(c.get('extra2',{}))
    p['P'],p['p']=c['bot_col']; p['F'],p['f']=c.get('shoe_col',('#5a3a2a','#2a1a14'))
    return {k:hx(v) for k,v in p.items()}
def layers(c,v):
    if v=='F':
        L=[V.FACE['F'],BP.MOUTH[c.get('mouth','small')],BP.TOP[c['top']],BP.BOTTOM[c['bottom']],BP.SHOES[c['shoes']],BP.HAIR[c['hair']]]
        A=BP.ACC
    elif v=='B':
        L=[V.FACE['B'],V.top_back(c['top']),BP.BOTTOM[c['bottom']],BP.SHOES[c['shoes']],V.HB[c['hair']]]
        A=V.AB
    else:
        L=[V.FACE['S'],V.TS[c['top']],V.BS[c['bottom']],V.SS[c['shoes']],V.HS[c['hair']]]
        A=V.AS
    for a in c.get('acc',[]):
        if a=='Glasses' and v=='B': continue
        L.append(A[a])
        if a=='Earmuffs': L.append(A['Earmuffs2'])
    return L
def draw(L,pal):
    im=Image.new('RGBA',(FW,FH),(0,0,0,0))
    for top,rows,left in L:
        for y,r in enumerate(rows):
            for x,ch in enumerate(r):
                if ch!='.' and ch in pal: im.putpixel((x+left+2,top+y+PADT),pal[ch])
    return im
# ---- walk ----
def lift(im,x0,x1,k):
    # shorten one leg: remove row k within columns x0..x1, shift lower rows up
    out=im.copy(); a=im.load(); b=out.load()
    for x in range(x0,x1+1):
        for y in range(k,FH):
            b[x,y]=a[x,y+1] if y+1<FH else (0,0,0,0)
    return out
def stride(im,split,r0,d):
    a=im.load(); out=im.copy(); b=out.load()
    bot=FH-1
    for y in range(r0,FH):
        for x in range(FW): b[x,y]=(0,0,0,0)
    def off(y): return round(2*(y-r0)/max(1,(36+PADT)-r0))
    for front in (False,True):   # back leg first, front leg drawn over
        for y in range(r0,FH):
            for x in range(FW):
                if a[x,y][3]==0: continue
                isf = x>=split
                if isf!=front: continue
                o=off(y)*(d if isf else -d)
                nx=x+o
                if 0<=nx<FW: b[nx,y]=a[x,y]
    return out
def cycle(stand,view,legs):
    # legs: dict with front-view bands, knee row, side split, side r0
    if view in 'FB':
        (l0,l1),(r0_,r1_)=legs['bands']; k=legs['knee']
        return [lift(stand,l0,l1,k),stand,lift(stand,r0_,r1_,k),stand]
    st=stride(stand,legs['split'],legs['r0'],1)
    return [st,stand,st,stand]
KID_LEGS={'bands':((6,8),(10,12)),'knee':31+PADT,'split':10,'r0':27+PADT}
def kid_frames(c):
    pal=palette(c); out={}
    for v in 'FBS':
        st=draw(layers(c,v),pal); out[v]=cycle(st,v,KID_LEGS)
    return out
def sheet(frames, order=('F','L','R','B')):
    im=Image.new('RGBA',(FW*4,FH*4),(0,0,0,0))
    for row,d in enumerate(order):
        fr = frames['S'] if d in 'LR' else frames[d]
        for i,f in enumerate(fr):
            if d=='L': f=f.transpose(Image.FLIP_LEFT_RIGHT)
            im.alpha_composite(f,(i*FW,row*FH))
    return im

import pickle, B as BB, santa_views as SV
SANTA_PAL=pickle.load(open(__import__('os').path.join(__import__('os').path.dirname(__file__),'Bpal.pkl'),'rb'))[2]
SANTA_LEGS={'bands':((5,8),(9,12)),'knee':34,'split':9,'r0':30}
def santa_frames():
    out={}
    for v,grid in (('F',BB.SANTA_F),('B',SV.SANTA_B),('S',SV.SANTA_S)):
        rows=[r for r in grid.split('\n') if r]
        im=Image.new('RGBA',(FW,FH),(0,0,0,0))
        for y,r in enumerate(rows):
            for x,ch in enumerate(r):
                if ch!='.' and ch in SANTA_PAL: im.putpixel((x+2,y+1),SANTA_PAL[ch])
        out[v]=cycle(im,v,SANTA_LEGS)
    return out
