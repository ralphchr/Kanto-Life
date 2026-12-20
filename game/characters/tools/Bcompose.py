from PIL import Image
import Bparts as BP
def hx(h): h=h.lstrip('#'); return tuple(int(h[i:i+2],16) for i in (0,2,4))+(255,)
PADT=4
SKIN={'light':('#ebbd9a','#c4906c'),'medium':('#e2a982','#b9805c'),'tan':('#c68a60','#9c6643'),'deep':('#8f5a3a','#6c4230')}
HAIR={'black':('#2a2326','#1a1416','#4a3e40'),'darkbrown':('#3f2a22','#2c1d18','#5e4234'),'brown':('#6e4428','#52321f','#8c5c3a'),'auburn':('#7a3a24','#5a2a1a','#9c5436')}
def make(c, variant='B1'):
    p={'7':'#c8303c','8':'#8a1f2a','9':'#5a1418','E':'#2a1a14','r':'#9a4a3c','W':'#fff8ec','B':'#e88a78','w':'#ece4d2','n':'#c9bfae','g':'#6a5a50','G':'#7d8794','L':'#2f8a5f','R':'#d62839'}
    p['S'],p['s']=SKIN[c['skin']]; p['H'],p['h'],p['i']=HAIR[c['hair_col']]; p['b']=p['h']
    p['T'],p['t'],p['u']=c['top_col']; p.update(c.get('extra',{}))
    p['P'],p['p']=c['bot_col']; p['F'],p['f']=c.get('shoe_col',('#5a3a2a','#2a1a14'))
    pal={k:hx(v) for k,v in p.items()}
    layers=[BP.FACE,BP.MOUTH[c.get('mouth','small')]]
    if variant=='B3': layers+=[BP.BROWS,BP.BLUSH]
    layers+=[BP.TOP[c['top']],BP.BOTTOM[c['bottom']],BP.SHOES[c['shoes']],BP.HAIR[c['hair']]]
    for a in c.get('acc',[]):
        layers.append(BP.ACC[a])
        if a=='Earmuffs': layers.append(BP.ACC['Earmuffs2'])
    im=Image.new('RGBA',(BP.W+4,BP.H+PADT),(0,0,0,0))
    for top,rows,left in layers:
        for y,r in enumerate(rows):
            for x,ch in enumerate(r):
                if ch!='.' and ch in pal: im.putpixel((x+left+2,top+y+PADT),pal[ch])
    if variant=='B2': im=outline(im,hx('#3b2a26'))
    bb=im.getbbox()
    return im
def outline(im,col):
    w,h=im.size; o=Image.new('RGBA',(w+2,h+2),(0,0,0,0)); o.alpha_composite(im,(1,1))
    a=o.load(); out=o.copy(); b=out.load()
    for y in range(h+2):
        for x in range(w+2):
            if a[x,y][3]==0 and any(0<=x+dx<w+2 and 0<=y+dy<h+2 and a[x+dx,y+dy][3]>0 for dx,dy in ((1,0),(-1,0),(0,1),(0,-1))):
                b[x,y]=col
    return out
