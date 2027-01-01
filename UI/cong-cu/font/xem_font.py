#!/usr/bin/env python3
"""xem_font.py UI/<Style>: vẽ xem/font.png, và font-nhan-ten.png, font-the.png, font-nhan.png nếu style có các font đó, để so với thiết kế."""
import sys
from PIL import Image,ImageDraw,ImageFont,features
from pathlib import Path
sys.path.insert(0,str(Path(__file__).resolve().parents[1])); from bo import Bo
BO=Bo(sys.argv[1]); F=lambda b,z:ImageFont.truetype(str(BO.tep_font(b)),z)
print('raqm',features.check('raqm'))
CHU=['ABCDEFGHIJKLMNOPQRSTUVWXYZ','abcdefghijklmnopqrstuvwxyz 0123456789','Ă Â Đ Ê Ô Ơ Ư ă â đ ê ô ơ ư  áàảãạ ấầẩẫậ ắằẳẵặ','éèẻẽẹ ếềểễệ íìỉĩị óòỏõọ ốồổỗộ ớờởỡợ úùủũụ ứừửữự ýỳỷỹỵ',
 'ÁÀẢÃẠ ẤẦẨẪẬ ẮẰẲẴẶ ẾỀỂỄỆ ÍÌỈĨỊ ỐỒỔỖỘ ỚỜỞỠỢ ỨỪỬỮỰ ÝỲỶỸỴ','.,:;!?()[]/-+%×&@#*\'"={}<>|\\~^`$_ …•·−²‹›«»《》“”‘’–—']
def ve(ten,cao,ds):
    W=Image.new('RGB',(1500,cao),'#f3ece0'); d=ImageDraw.Draw(W); y=8
    for b,z,t in ds:
        f=F(b,z); d.text((20,y),t,font=f,fill='#1c2126'); a,e=f.getmetrics(); y+=a+e+(4 if z>30 else 8)
    W.crop((0,0,1500,min(cao,y))).save(BO.xem/ten); print(ten,y)
ve('font.png',1480,[('Title',52,t) for t in CHU]+[('Title',60,'Hành Trang  Đồng Ý  Xác Nhận  Nhiệm Vụ  Kỹ Năng'),('Text',60,'Hành Trang  Đồng Ý  Xác Nhận  Nhiệm Vụ  Kỹ Năng'),
 ('Text',40,'“Kiếm ẩn long vân, khí thông thiên địa, nhất chiêu động sơn hà.”'),('Text',32,'Khi tấn công có 10% kích hoạt Long Vân, tăng 20% sát thương trong 6 giây. (Hồi chiêu: 30 giây)'),
 ('Text',24,'Bạn có chắc muốn vứt bỏ vật phẩm “Phục Linh Đan” không? (Vật phẩm sẽ biến mất vĩnh viễn)  128.460 / 128.460   62,5%'),
 ('Text',18,'Công ngoại: +1.286  Chính xác: +368  Bạo kích: +6,5%  Tăng sát thương võ công: +12%  Cấp yêu cầu: 80  Phái: Toàn Môn Phái'),('Title',90,'Chí Tang Bồng  Tuyệt Phẩm')])
if 'NhanVat' in BO.font:
    ve('font-nhan-ten.png',2400,[x for b,m in (('NhanVat',['Pfull130  LăngKhách  ThiênPhong  ĐoạnVân  ThanhVânKiếm','Đầu Lĩnh Hắc Phong  Thiên Hạ Vô Song  Lý Phú Quý','Nguyễn Thị Quỳnh Hương  Trần Đại Nghĩa  Đỗ Thế Kỷ']),('BangHoi',['[Bang hội] KtmQaBang · Bang chủ  Phó Bang  Thành viên','[Bang hội] Hoa Sơn  Lv.28  Thương Nhân  Rương Minh Giáo','Tuyệt Đỉnh Kungfu  Hỗ trợ đầy đủ  dễ đọc ở kích thước nhỏ']))
     for x in [(b,60,t) for t in CHU]+[(b,56,t) for t in m]+[(b,24,'   '.join(m[:2])),(b,24,'ế ộ ữ ỡ ẵ Ấ Ổ Đ ị ỷ   I l 1  O 0  rn m  Il1 O0 rnm')]])
if 'The' in BO.font:
    ve('font-the.png',4800,[x for b in ('The','TheMuc','TheDam','TenMon') if b in BO.font for x in [(b,60,t) for t in CHU]+[(b,56,'Yêu cầu cấp độ: 110  Ngũ hành trang bị: Thổ  +250 điểm'),(b,33,'(+4) Mỗi 5 giây hồi phục nội lực: +17 điểm  Kinh nghiệm trong thương tổn thất: +25%  100/100')]])
if 'Nhan' in BO.font:
    ve('font-nhan.png',1500,[('Nhan',60,t) for t in CHU]+[('Nhan',56,'Hạng Liên  Đã khóa  Có thể bán  Không thể phân giải'),('Nhan',56,'Vũ Khí  Bội  Mật Tịch  Không khóa  Hộ Phù  Thú Cưỡi  +16'),('Nhan',30,'Hạng Liên   Đã khóa   Có thể bán   Không thể phân giải   Vũ Khí   Bội   Mật Tịch   Không khóa'),('Nhan',24,'Đồ phổ  Quyển trục kỹ năng  Nguyễn Hữu Trường  ẩn ổn ẫm ắt ễnh ị ỵ  Thời hạn: 12/08/2026')])
