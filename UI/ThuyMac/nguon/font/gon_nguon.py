#!/usr/bin/env python3
"""gon_nguon.py <Alegreya_Sans-Italic.glyphs> <ra.glyphs>: bỏ các chữ bộ font không dùng trong file nguồn của Alegreya Sans, để fontmake dựng được font có trục độ đậm.
Chỉ cần chạy lại khi đổi font nguồn. Cần: fontmake 3.12.2. Nguồn: https://github.com/huertatipografica/Alegreya-Sans, commit b19cf06866bb153cc0ed3ea9d9131b180c48fee4, sources/Alegreya_Sans-Italic.glyphs
  python gon_nguon.py Alegreya_Sans-Italic.glyphs gon.glyphs
  SOURCE_DATE_EPOCH=0 fontmake -g gon.glyphs -o variable --output-path AlegreyaSans-Italic-VF.ttf --no-production-names"""
import sys
from pathlib import Path
import glyphsLib
sys.path.insert(0,str(Path(__file__).resolve().parents[3]/'cong-cu/font')); from chu import CAN
f=glyphsLib.GSFont(sys.argv[1]); can={g.name for g in f.glyphs if g.unicode and chr(int(g.unicode,16)) in CAN}|{f'{n}.tf' for n in 'zero one two three four five six seven eight nine'.split()}|{'.notdef'}
while them:={c.name for n in can if f.glyphs[n] for l in f.glyphs[n].layers for c in l.components}-can: can|=them
chinh={m.id for m in f.masters}; f.glyphs=[g for g in f.glyphs if g.name in can]
for g in f.glyphs: g.layers=[l for l in g.layers if l.layerId in chinh]
# dấu mũ kèm sắc ở bản đậm bắt đầu vẽ từ điểm khác hai bản kia nên độ đậm ở giữa bị xẹp dấu sắc: xoay lại cho cùng điểm đầu
sac=f.glyphs['circumflexcomb_acutecomb'].layers[-1].paths[1]; assert len(sac.nodes)==7 and tuple(sac.nodes[3].position)==(382,673); sac.nodes=[*sac.nodes[3:],*sac.nodes[:3]]
f.features,f.classes,f.featurePrefixes=[],[],[]; f.save(sys.argv[2])
