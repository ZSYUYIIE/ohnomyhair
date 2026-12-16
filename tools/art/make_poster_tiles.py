"""Generate white-paper crayon tiles, preserving the exact original 4x5 mask atlas."""
from pathlib import Path
import math
ROOT=Path(__file__).resolve().parents[2]
def atlas():
 parts=['<svg xmlns="http://www.w3.org/2000/svg" width="128" height="160" viewBox="0 0 128 160">']
 parts.append('<defs><clipPath id="cell"><rect width="32" height="32"/></clipPath></defs>')
 for index in range(20):
  x=index%4*32;y=index//4*32
  parts.append(f'<g transform="translate({x} {y})" clip-path="url(#cell)"><rect width="32" height="32" fill="white"/>')
  mask=index if index<16 else 15
  edges=[]
  if index==19:edges=[(0,1,32,1),(0,5,32,5)]
  else:
   if not mask&1:edges.append((0,1,32,1))
   if not mask&2:edges.append((31,0,31,32))
   if not mask&4:edges.append((0,31,32,31))
   if not mask&8:edges.append((1,0,1,32))
  for a,b,c,d in edges:
   for n in range(7):
    pts=[]
    for i in range(17):
     t=i/16;px=a+(c-a)*t+math.sin(i*2.1+n)*1.5;py=b+(d-b)*t+math.cos(i*1.8+n)*1.5
     pts.append(f'{px:.2f},{py:.2f}')
    parts.append(f'<polyline points="{" ".join(pts)}" fill="none" stroke="#8b502c" stroke-width="1.3" opacity="0.65"/>')
  parts.append('</g>')
 return '\n'.join(parts+['</svg>'])
if __name__=='__main__':
 for chapter in ['l1','l2','l3','l4']:(ROOT/'assets/art'/chapter/'tiles_poster.svg').write_text(atlas())
