#!/usr/bin/env python3
"""xem.py UI/<Style> [nhóm ...]: vẽ xem/<nhóm>.png, mọi món kèm tên, nửa nền sáng nửa nền tối, và hiện ở cỡ nhỏ 48 px."""
import sys
from PIL import Image,ImageDraw,ImageFont
from bo import Bo
B=Bo(sys.argv[1]); B.xem.mkdir(exist_ok=True); F=ImageFont.truetype(str(B.tep_font('Text')),19)
for g in sys.argv[2:] or B.nhom:
    ds=list(B.bang(g)['mon']); C=8; h=190; W=Image.new('RGB',(C*200,-(-len(ds)//C)*h),'#efe7d8'); d=ImageDraw.Draw(W)
    for i,n in enumerate(ds):
        x,y=i%C*200,i//C*h; d.rectangle((x+100,y,x+199,y+h-30),fill='#27343a'); im=Image.open(B.asset/g/'mon'/f'{n}.png').convert('RGBA'); s=im.copy(); im.thumbnail((180,108)); W.paste(im,(x+100-im.width//2,y+58-im.height//2),im)
        s.thumbnail((48,40)); W.paste(s,(x+26,y+117),s); W.paste(s,(x+126,y+117),s); d.text((x+100,y+h-29),n,font=F,fill='#222',anchor='ma')
    W.save(B.xem/f'{g}.png',optimize=True)
