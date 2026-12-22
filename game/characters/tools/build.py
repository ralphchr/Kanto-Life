# Rebuilds every sprite sheet into ../sprites from the parts in this folder.
# Edit cast15.py, adults.py, patintero_sprites.py, or Bparts.py / Bviews.py, then run:  python3 build.py
import os, sys
here=os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0,here)
from Bwalk import kid_frames, santa_frames, sheet
from cast15 import CAST
from adults import ADULTS, adult_frames
from patintero_sprites import ALL_PATINTERO, patintero_sheet

out=os.path.join(here,'..','sprites'); os.makedirs(out,exist_ok=True)
for c in CAST:
    sheet(kid_frames(c)).save(os.path.join(out,f"kid_{int(c['n']):02d}.png"))
sheet(santa_frames()).save(os.path.join(out,'cg_santa.png'))
for c in ADULTS:
    sheet(adult_frames(c)).save(os.path.join(out,f"adult_{c['id']}.png"))
for c in ALL_PATINTERO:
    patintero_sheet(c).save(os.path.join(out,f"patintero_{c['id']}.png"))
print('built',len(CAST)+1+len(ADULTS)+len(ALL_PATINTERO),'sheets')
