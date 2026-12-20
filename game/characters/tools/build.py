# Rebuilds every sprite sheet into ../sprites from the parts in this folder.
# Edit cast15.py (looks) or Bparts.py / Bviews.py (shapes), then run:  python3 build.py
import os, sys
here=os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0,here)
from Bwalk import kid_frames, santa_frames, sheet
from cast15 import CAST
out=os.path.join(here,'..','sprites'); os.makedirs(out,exist_ok=True)
for c in CAST:
    sheet(kid_frames(c)).save(os.path.join(out,f"kid_{int(c['n']):02d}.png"))
sheet(santa_frames()).save(os.path.join(out,'cg_santa.png'))
print('built',len(CAST)+1,'sheets')
