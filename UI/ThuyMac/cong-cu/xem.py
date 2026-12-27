#!/usr/bin/env python3
"""Vẽ <nhóm>/xem.png: mọi món kèm tên, nửa nền sáng nửa nền tối, và hiện ở cỡ nhỏ 48 px."""
import json,sys
from pathlib import Path
from PIL import Image,ImageDraw,ImageFont
G=Path(__file__).resolve().parents[1]; F=ImageFont.truetype(str(G/'font/ChiTangBong-Text.ttf'),19)
for g in sys.argv[1:]:
    ds=list(json.loads((G/g/'ui.json').read_text())['mon']); C=min(8,len(ds)); h=190; W=Image.new('RGB',(C*200,-(-len(ds)//C)*h),'#efe7d8'); d=ImageDraw.Draw(W)
    for i,n in enumerate(ds):
        x,y=i%C*200,i//C*h; d.rectangle((x+100,y,x+199,y+h-30),fill='#27343a'); im=Image.open(G/g/'mon'/f'{n}.png').convert('RGBA'); s=im.copy(); im.thumbnail((180,108)); W.paste(im,(x+100-im.width//2,y+58-im.height//2),im)
        s.thumbnail((48,40)); W.paste(s,(x+26,y+117),s); W.paste(s,(x+126,y+117),s); d.text((x+100,y+h-29),n,font=F,fill='#222',anchor='ma')
    W.save(G/g/'xem.png',optimize=True)
