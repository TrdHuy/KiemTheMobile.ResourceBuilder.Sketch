#!/usr/bin/env python3
"""xem_font.py UI/<Style>: vẽ xem/font.png để so với thiết kế."""
import sys
from PIL import Image,ImageDraw,ImageFont,features
from pathlib import Path
sys.path.insert(0,str(Path(__file__).resolve().parents[1])); from bo import Bo
BO=Bo(sys.argv[1]); F=lambda b,z:ImageFont.truetype(str(BO.tep_font(b)),z)
print('raqm',features.check('raqm'))
W=Image.new('RGB',(1500,1480),'#f3ece0'); d=ImageDraw.Draw(W); y=8
for b,z,t in [('Title',52,'ABCDEFGHIJKLMNOPQRSTUVWXYZ'),('Title',52,'abcdefghijklmnopqrstuvwxyz 0123456789'),('Title',52,'Ă Â Đ Ê Ô Ơ Ư ă â đ ê ô ơ ư  áàảãạ ấầẩẫậ ắằẳẵặ'),('Title',52,'éèẻẽẹ ếềểễệ íìỉĩị óòỏõọ ốồổỗộ ớờởỡợ úùủũụ ứừửữự ýỳỷỹỵ'),
 ('Title',52,'ÁÀẢÃẠ ẤẦẨẪẬ ẮẰẲẴẶ ẾỀỂỄỆ ÍÌỈĨỊ ỐỒỔỖỘ ỚỜỞỠỢ ỨỪỬỮỰ ÝỲỶỸỴ'),('Title',52,'.,:;!?()[]/-+%×&@#*\'"={}<>|\\~^`$_ …•·−²‹›«»《》“”‘’–—'),
 ('Title',60,'Hành Trang  Đồng Ý  Xác Nhận  Nhiệm Vụ  Kỹ Năng'),('Text',60,'Hành Trang  Đồng Ý  Xác Nhận  Nhiệm Vụ  Kỹ Năng'),
 ('Text',40,'“Kiếm ẩn long vân, khí thông thiên địa, nhất chiêu động sơn hà.”'),('Text',32,'Khi tấn công có 10% kích hoạt Long Vân, tăng 20% sát thương trong 6 giây. (Hồi chiêu: 30 giây)'),
 ('Text',24,'Bạn có chắc muốn vứt bỏ vật phẩm “Phục Linh Đan” không? (Vật phẩm sẽ biến mất vĩnh viễn)  128.460 / 128.460   62,5%'),
 ('Text',18,'Công ngoại: +1.286  Chính xác: +368  Bạo kích: +6,5%  Tăng sát thương võ công: +12%  Cấp yêu cầu: 80  Phái: Toàn Môn Phái'),('Title',90,'Chí Tang Bồng  Tuyệt Phẩm')]:
    f=F(b,z); d.text((20,y),t,font=f,fill='#1c2126'); a,e=f.getmetrics(); y+=a+e+(4 if z>30 else 8)
W.crop((0,0,1500,min(1480,y))).save(BO.xem/'font.png'); print(y)
