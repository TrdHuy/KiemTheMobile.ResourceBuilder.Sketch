"""Cách lắp: cỡ xuất, lề 9-slice và món dùng cho từng màn trong KiemTheMobile#315."""
from nguon import T
# Cạnh dài nhất khi xuất, px. Khoảng gấp đôi cỡ hiện trên khung 1080 để còn nét ở màn hình lớn. Không ghi thì giữ cỡ gốc.
CO={}
def co(px,*k):
    for x in k:
        for n,_ in (T[x]['mon'] if x in T else [(x,'')]): CO[n]=px
co(128,'chung/bieu_tuong','xa-hoi/bieu_tuong','hoat-dong/ban_do'); co(160,'hud/pk','nhan-vat/ngu_hanh'); co(180,'hud/hanh_dong','nhan-vat/o_trang_bi','hoat-dong/he_thong')
co(216,'chung/o','hoat-dong/phuc_loi','hoat-dong/mua_ban'); co(220,'hud/menu','hud/chuc_nang'); co(320,'hud/ky_nang'); co(140,'chung/nhap','nut_dong','nut_cong','dong','bac','khoa','truot_num','nut_thu_gon','nut_mo_rong','huy_hieu_cap','huy_hieu_he','vuong_mien','dau_lau')
co(280,'cong_tac_tat','cong_tac_bat','day_treo'); co(440,'o_nhap','o_nhap_toi','the_hang','the_hang_vip','bang_hieu'); co(260,'khung_chan_dung','khung_muc_tieu','the_muc','the_muc_chon','nut_nho','huyen_tinh','mui_ten_luyen','bua_ren'); co(420,'khung_ban_do','ket_qua_thanh_cong','ket_qua_that_bai'); co(400,'can_nen','bien_ten'); co(1100,'banh_xe'); co(180,'vao-game/bieu_tuong'); co(800,'vao-game/the')
co(320,'chan-dung/nam','chan-dung/nu'); co(200,*(k for k in T if k.startswith('ky-nang/')))
TRON={'chan-dung','ky-nang'}   # nhóm hình tròn đặc: cắt đúng đường tròn, mọi món cùng cỡ
# Lề không co giãn, theo tỉ lệ cạnh: trái, trên, phải, dưới. Tổng hai phía bằng 1 nghĩa là không co chiều đó.
LAT={**{n:(.24,.5,.06,.5) for n in('the_nv','the_nv_chon','the_nv_moi')},'o_ten':(.08,.5,.08,.5),
 'khung':(.16,.16,.16,.16),'bien_tieu_de':(.2,.5,.2,.5),**{n:(.14,.5,.14,.5) for n in('nut_chinh','nut_phu','nut_nguy_hiem','nut_khoa')},**{n:(.16,.16,.16,.16) for n in('o_thuong','o_tot','o_hiem','o_tran_quy','o_tuyet_pham','o_dang_chon')},
 'tab_ngang_chon':(.25,.4,.35,.4),'tab_ngang':(.25,.4,.35,.4),'tab_doc_chon':(.28,.5,.42,.5),'tab_doc':(.2,.5,.4,.5),'dong_ds':(.25,.4,.35,.4),'dong_ds_chon':(.25,.4,.35,.4),'nut_nho':(.25,.25,.25,.25),'nhan_nho':(.25,.5,.25,.5),
 'o_nhap':(.28,.4,.35,.4),'o_nhap_toi':(.12,.35,.4,.4),'truot_nen':(.08,.5,.08,.5),'truot_ruot':(.08,.5,.08,.5),'tien_do_khung':(.06,.5,.06,.5),'tien_do_ruot':(.06,.5,.06,.5),'cuon_nen':(.03,.5,.03,.5),'cuon_num':(.25,.5,.25,.5),'duong_ke':(.4,.5,.4,.5),
 'toast':(.2,.5,.2,.5),'marquee':(.12,.5,.12,.5),**{n:(.15,.5,.5,.5) for n in('dau_muc','dau_muc_vang','dau_muc_do')},'khung_chi_tiet':(.1,.42,.62,.12),'khung_toi':(.12,.12,.12,.12),'khung_sang':(.12,.12,.12,.12),'khung_hop_thoai':(.24,.24,.24,.24),'khung_noi_dung':(.1,.1,.1,.1),'khung_menu':(.12,.12,.12,.12),
 'khung_ban_do':(.3,.3,.35,.3),'bien_ten':(.2,.5,.2,.5),'bien_ban_do':(.2,.5,.2,.5),'thanh_khung':(.06,.5,.06,.5),**{n:(.06,.5,.06,.5) for n in('ruot_mau','ruot_noi','ruot_the','ruot_exp','ruot_vang')},'khung_quai':(.13,.5,.13,.5),
 'bang_muc':(.25,.35,.25,.35),'bang_muc_chat':(.2,.5,.3,.5),'the_muc':(.25,.2,.25,.3),'the_muc_chon':(.25,.2,.25,.3),'the_thanh_vien':(.2,.15,.2,.3),'the_thanh_vien_chon':(.2,.15,.2,.3),'the_hang':(.15,.15,.15,.36),'the_hang_vip':(.2,.2,.2,.2)}
QUANG={'dong_ds_chon','tab_doc_chon'}   # món có quầng sáng ngoài thân
B=['chung/khung','chung/nen','chung/bien_tieu_de','chung/nut_dong','chung/day_treo']   # vỏ cửa sổ
N=['chung/nut_chinh','chung/nut_phu','chung/nut_nguy_hiem','chung/nut_khoa']; O=['chung/o_*']; X=['chung/tab_ngang*']; H=['chung/khung_hop_thoai','chung/bien_tieu_de',*N]; C=['chung/cuon_*']; TIEN=['chung/dong','chung/bac','chung/khoa','chung/nut_cong']; CT=['chung/khung_chi_tiet','chung/sao_*','chung/dau_muc*',*O,*N]; DS=['chung/dong_ds*','chung/duong_ke',*C]; TICK=['chung/o_tick*','chung/cong_tac_*','chung/o_tron*']
DN=['vao-game/nen_dang_nhap','vao-game/logo','chung/khung_hop_thoai','chung/tab_doc*','chung/o_nhap_toi','vao-game/tai_khoan','vao-game/mat_khau','chung/nut_chinh']
_=[ # (các màn, món)
 ('1',['vao-game/logo']),('2 3',['vao-game/nen_tai','vao-game/logo','chung/tien_do_*']),('4',[*DN,'chung/o_tick*']),('5 6',[*DN,'vao-game/email','vao-game/dien_thoai','chung/cuon_*']),('7',[*DN,'vao-game/email']),('8',['vao-game/nen_dang_nhap',*H]),
 ('9',['vao-game/nen_nhan_vat','vao-game/logo','vao-game/the_nv*','vao-game/nhan_vat_*','vao-game/nut_quay_lai','hud/huy_hieu_cap',*N]),('10',['vao-game/nen_nhan_vat','vao-game/logo','vao-game/nut_quay_lai','vao-game/gioi_*','vao-game/nhan_vat_*','hud/vong_dang_chon','vao-game/o_ten','vao-game/ngau_nhien','chung/nut_chinh']),('11',['vao-game/nen_ban_do','vao-game/logo','chung/tien_do_*','hud/bien_ban_do']),
 ('12-13',['hud/khung_chan_dung','hud/huy_hieu_*','hud/thanh_khung','hud/ruot_*','hud/bien_ten','hud/nut_pk','hud/nut_gan']),('12 14',['hud/khung_ban_do','hud/bien_ban_do','hud/cn_*','hud/nut_mo_rong']),
 ('12 15 16 23',['hud/bang_muc','hud/the_muc*','hud/nut_thu_gon','chung/dau_check','hud/thanh_khung','hud/ruot_mau','hud/vuong_mien']),('12 17',['hud/vong_*','hud/nen_ky_nang_trong','hud/lop_hoi','chung/o_thuong','hud/auto_*','hud/nut_muc_tieu_*','hud/nut_doi_*','hud/nut_khinh_cong','chung/nut_cong','hud/can_*']),
 ('12 18',['hud/nut_ngoi','hud/nut_gan','hud/nut_chat','hud/nut_auto','hud/nut_len_ngua','hud/nut_khoa_di_chuyen','hud/bang_muc_chat']),('19',['chung/khung_menu','hud/pk_*']),('20',['chung/dau_muc','hoat-dong/tu_tim_duong']),('21 22',['hud/khung_muc_tieu','hud/khung_quai','hud/ruot_mau','hud/dau_lau','hud/bien_ten','nhan-vat/he_*']),
 ('24-31',[*B,'chung/tab_doc*','nhan-vat/tb_*','nhan-vat/san_khau',*O,*N,'hud/thanh_khung','hud/ruot_*','chung/khung_noi_dung',*DS,'chung/dau_muc']),('26',[*H,'chung/nut_tru','chung/nut_them','chung/o_nhap']),('32',['chung/khung_hop_thoai','chung/bien_tieu_de','hud/khung_chan_dung','chung/nut_dong']),('33 35 36 38 41 120',[*CT,'chung/nut_dong','chung/quang_ba']),
 ('34',[*B,*O,*TIEN,*N,'hud/nut_len_ngua',*C]),('37',[*B,*O,*TIEN,*N,'chung/khung_noi_dung',*C]),('39 40',[*B,*X,*N,'hud/vong_ky_nang','chung/nut_tru','chung/nut_them',*DS]),('42 43',[*B,'hud/vong_*','hud/nen_ky_nang_trong','chung/nut_cong','chung/khung_sang','chung/khung_menu']),
 ('44-46 53',[*B,'chung/o_nhap','chung/nut_mui_ten_xuong','chung/khung_menu',*O,*N,'chung/tien_do_*',*DS]),('47-52',[*B,*O,*TIEN,*N,*TICK,'nhan-vat/lo_luyen','nhan-vat/mui_ten_luyen','nhan-vat/huyen_tinh','nhan-vat/ket_qua_*','nhan-vat/bua_ren','nhan-vat/he_*','nhan-vat/tb_an']),
 ('54 55',[*B,'chung/xoa','chung/tab_doc*','xa-hoi/kenh_*','xa-hoi/micro','chung/nut_mat_cuoi','chung/o_nhap*','chung/khung_noi_dung',*N,'chung/khung_menu',*C]),('56-59',[*B,*X,*DS,*N,'hud/khung_chan_dung','chung/mui_*_doi','xa-hoi/them_ban','xa-hoi/chan','xa-hoi/ke_thu','chung/khung_menu']),('60 61',[*B,*DS,*N,*O,*TIEN,'xa-hoi/thu_*','chung/khung_noi_dung']),
 ('62 63 74 73',[*B,'chung/o_nhap','chung/tim',*DS,*N,'hud/bang_muc']),('64 65 70-72',[*B,*X,*N,*DS,'xa-hoi/the_*','hud/vuong_mien']),('66',[*H,*O,'chung/o_nhap','chung/quang_ba']),('67',['chung/khung_menu','chung/khung_toi','chung/nut_nho','hud/khung_chan_dung',*N]),('68',[*B,'nhan-vat/tb_*','nhan-vat/san_khau',*O]),
 ('75 76 81',[*H,'chung/o_nhap',*DS]),('77-80',[*B,*N,*DS,'chung/dau_muc','chung/khung_noi_dung','xa-hoi/gia_huy','xa-hoi/ton_chi']),('82-89',[*B,*N,*DS,*X,'chung/khung_noi_dung','xa-hoi/gia_huy','xa-hoi/dong_gop','xa-hoi/loi_tuc','xa-hoi/ton_chi','xa-hoi/bo_phieu','xa-hoi/lanh_tho','xa-hoi/roi_bang','chung/mui_trai','chung/mui_phai']),
 ('90 91',[*B,'chung/tab_doc*',*DS,'chung/dau_muc*','chung/mui_len','chung/mui_xuong',*O,*N]),('92 93',[*B,*X,*DS,*O,*N]),('94',[*B,*O,*N,'chung/tab_doc*','hoat-dong/vo_so','hoat-dong/ve_quay','hoat-dong/ruong_*','hoat-dong/phao_hoa']),('95 96',[*B,'chung/tab_doc*',*DS,'hoat-dong/hang_*','chung/mui_trai','chung/mui_phai']),
 ('97-104',[*B,'chung/tab_doc*','hoat-dong/bieu_ngu','hoat-dong/hop_ngay','hoat-dong/ruong_*','hoat-dong/dong_ho','hoat-dong/lich','hoat-dong/len_cap','hoat-dong/the_thang','hoat-dong/dau_*','hoat-dong/the_hang_vip','chung/cham_do','chung/tien_do_*','hoat-dong/qua_dao','hoat-dong/den_long',*DS,*O,*N]),('105',[*B,'hoat-dong/banh_xe','hoat-dong/bui_nhang','nhan-vat/he_*',*DS,*N]),
 ('106-111',[*B,*X,'hoat-dong/bd_*',*DS,'chung/o_nhap','chung/khung_noi_dung',*N]),('112-114',[*B,*X,'chung/tab_doc*','hoat-dong/the_hang*','hoat-dong/nhan_giam_gia','hoat-dong/nap_*','hoat-dong/gio_hang',*TIEN,*O,*N,'chung/mui_*_doi']),('113 116 135',[*H,*O,'chung/nut_tru','chung/nut_them','chung/o_nhap']),('115 117',[*B,'chung/tab_doc*','hoat-dong/the_hang',*O,*TIEN]),
 ('118-121',[*B,'hoat-dong/bang_hieu','chung/o_nhap',*O,*TIEN,*N]),('69 122',H),('123 124',[*B,*O,*TIEN,*N,'hoat-dong/can_tien','chung/dau_check']),('125',['hud/menu_*','hud/cn_menu','chung/nhan_nho','chung/cham_do']),('126',[*B,'chung/truot_*','chung/loa','chung/nhac',*TICK,'chung/dau_muc','hoat-dong/thoat_game',*N]),
 ('127-130',[*B,*X,*TICK,'chung/o_nhap','hud/vong_ky_nang','chung/mui_phai','hoat-dong/nhat_do','hoat-dong/thuoc_*',*N]),('131 132',[*B,'chung/dong_ds*','chung/khung_noi_dung',*C]),('133 134 139',H),('136 140',['chung/toast',*O]),('137',['chung/marquee','chung/loa']),('138',[*H,'hoat-dong/mat_ket_noi']),('141',[*H,'hoat-dong/ve_thanh','hoat-dong/hoi_sinh','hoat-dong/thuoc_hoi_sinh','hoat-dong/trong_thuong'])]
def so(s):
    for p in s.split(): a,_,b=p.partition('-'); yield from range(int(a),int(b or a)+1)
MAN={}
for s,mon in _:
    for m in so(s): MAN[str(m)]=sorted(set(MAN.get(str(m),[]))|set(mon))
for s,x in (('9 12 13 21 24-32 56-59 62-74 77-89 95 96','chan-dung/*'),('12 17 39 40 42 43 127-130','ky-nang/*')):
    for m in so(s): MAN[str(m)]=sorted({*MAN[str(m)],x})
MAN=dict(sorted(MAN.items(),key=lambda i:int(i[0])))
