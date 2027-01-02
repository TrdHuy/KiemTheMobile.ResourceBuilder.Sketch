"""Bộ kiểm bắt được file sai, và kịch bản chỉ đúng bước theo chuỗi nhiệm vụ tân thủ đã chơi tay ngày 31/12/2026.
Chạy: python -m unittest discover -s UI/huong-dan"""
import copy
import json
import sys
import unittest
from pathlib import Path

D = Path(__file__).resolve().parent
sys.path.insert(0, str(D.parent / 'cong-cu'))
from huong_dan import kiem

KB, Q = (json.loads(p.read_bytes()) for p in (D.parent / 'ThuyMac/asset/huong-dan/tutorial.json', D / 'quy-uoc.json'))
HINH = {'hd_hoai_suong', 'hd_tho_san'}


def dung(x, s):
    k = x['is']
    if k == 'quest':
        ok = x['id'] in s.get('xong', ()) if x['state'] == 'done' else s.get('nv') == (x['id'], x['state'])
    elif k == 'quest_type':
        ok = s.get('nv', (0, ''))[1] == 'taken' and s.get('loai') == x['type']
    elif k == 'quest_any':
        ok = 'nv' in s
    elif k == 'quest_ready':
        ok = s.get('nv', (0, ''))[1] == 'ready'
    elif k == 'panel':
        ok = s.get('bang') == x['name']
    elif k in ('product', 'started', 'craft_gene', 'craft_trade'):
        ok = s.get(k) == x[{'product': 'id', 'started': 'name', 'craft_gene': 'gene', 'craft_trade': 'id'}[k]]
    elif k == 'item':
        ok = x['id'] in s.get('tui', ())
    elif k == 'map':
        ok = s.get('map', 6) == x['id']
    elif k in ('idle', 'moved', 'level'):
        ok = s.get(k, 0) >= x[{'idle': 'seconds', 'moved': 'cells', 'level': 'min'}[k]]
    else:
        ok = bool(s.get(k))
    return ok != x.get('not', False)


class Chay:
    """Luật chọn bước ghi ở contract Scenario của ktmcli."""

    def __init__(self):
        self.dang, self.lan = None, {}

    def buoc(self, **s):
        if self.dang and any(dung(x, s) for x in self.dang['done']):
            self.lan[self.dang['id']] = self.lan.get(self.dang['id'], 0) + 1
            self.dang = None
        if self.dang and not all(dung(x, s) for x in self.dang['when']):
            self.dang = None
        if not self.dang:
            self.dang = next((b for g in KB['guides'] if not any(dung(x, s) for x in g['stop']) for b in g['steps']
                              if (not b['times'] or self.lan.get(b['id'], 0) < b['times']) and all(dung(x, s) for x in b['when'])), None)
        return self.dang and self.dang['id']


class BoKiem(unittest.TestCase):
    def test_file_that(self):
        self.assertEqual(kiem(KB, Q, HINH), [])

    def test_bat_loi(self):
        def sua(f):
            d = copy.deepcopy(KB)
            f(d['guides'][0]['steps'][2], d)
            return kiem(d, Q, HINH)
        for ten, f in {
            'loại lạ': lambda b, d: b['when'].append({'is': 'la'}), 'thiếu trường': lambda b, d: b.pop('dim'),
            'chỗ chỉ lạ': lambda b, d: b['targets'].append('hud.la'), 'người lạ': lambda b, d: b.update(speaker='la'),
            'bảng lạ': lambda b, d: b['done'].append({'is': 'panel', 'name': 'la'}), 'trùng id': lambda b, d: b.update(id='chao'),
            'read trong when': lambda b, d: b['when'].append({'is': 'read'}), 'xong ngay': lambda b, d: b['done'].append(b['when'][0]),
            'câu rỗng': lambda b, d: b.update(text=''), 'sai schema': lambda b, d: d.update(schema='x'),
            'trạng thái lạ': lambda b, d: b['when'].append({'is': 'quest', 'id': 1, 'state': 'la'}),
        }.items():
            with self.subTest(ten):
                self.assertEqual(len(sua(f)), 1)


class ChuoiTanThu(unittest.TestCase):
    def test_tu_dau_toi_vao_phai(self):
        c = Chay()
        nhat_ky = [
            ('chao', dict(nv=(100, 'ready'))),
            ('di-chuyen', dict(nv=(100, 'ready'), read=1)),
            ('tim-thu-linh', dict(nv=(100, 'ready'), moved=6)),
            (None, dict(nv=(100, 'ready'), pathing=1)),
            ('bam-nhiem-vu-trong-bang', dict(nv=(100, 'ready'), bang='dialogue')),
            ('di-tiep', dict(nv=(101, 'ready'))),
            ('tra-loi', dict(nv=(103, 'taken'), loai=8, bang='dialogue')),
            ('mac-do', dict(nv=(106, 'ready'), xong={105}, wearable=1)),
            (None, dict(nv=(106, 'ready'), xong={105}, wearable=1, pathing=1)),
            ('dot-phao-di', dict(nv=(112, 'taken'), loai=4)),
            (None, dict(nv=(112, 'taken'), loai=4, pathing=1)),
            ('dot-phao', dict(nv=(112, 'taken'), loai=4)),
            ('dot-phao-xac-nhan', dict(nv=(112, 'taken'), loai=4, bang='dialogue')),
            ('mua-chon-dong', dict(nv=(114, 'taken'), loai=3, bang='dialogue')),
            ('mua-mon', dict(nv=(114, 'taken'), loai=3, bang='shop')),
            ('gap-vinh-son', dict(nv=(117, 'offered'))),
            ('san-thu', dict(nv=(117, 'taken'), loai=2, xong={116})),
            ('san-thu-auto', dict(nv=(117, 'taken'), loai=2, auto=1)),
            ('san-du', dict(nv=(117, 'ready'), auto=1, read=1)),
            ('gap-mon-phai', dict(nv=(123, 'offered'))),
            ('chon-phai', dict(nv=(136, 'taken'), loai=9)),
            ('ban-do-phai', dict(nv=(136, 'taken'), loai=9, bang='local_map')),
            ('ban-do-phai', dict(nv=(136, 'taken'), loai=9, bang='local_map', pathing=1)),
            ('bat-chuyen', dict(nv=(136, 'taken'), loai=9)),
            ('toi-phai', dict(nv=(136, 'taken'), loai=9, bang='dialogue')),
            ('tim-chuong-mon', dict(nv=(136, 'taken'), loai=9, map=17)),
            ('ban-do-chuong-mon', dict(nv=(136, 'taken'), loai=9, map=17, bang='local_map')),
            ('bat-chuyen', dict(nv=(136, 'taken'), loai=9, map=17)),
            ('bai-su', dict(nv=(136, 'taken'), loai=9, map=17, bang='dialogue')),
            ('bat-chuyen', dict(nv=(136, 'taken'), loai=9, map=17, idle=60)),
            ('nhan-qua', dict(nv=(136, 'ready'), joined=1)),
            ('mo-ky-nang', dict(nv=(137, 'offered'), xong={136}, joined=1, skill_points=1)),
            ('cong-ky-nang', dict(nv=(137, 'offered'), xong={136}, joined=1, skill_points=1, bang='skills')),
            # Dư điểm chưa đủ cấp để học: đóng bảng rồi thì thôi, không mời mở lại.
            (None, dict(nv=(137, 'offered'), xong={136}, joined=1, skill_points=1)),
            (None, dict(nv=(137, 'offered'), xong={136}, joined=1, idle=60)),
        ]
        for i, (cho, s) in enumerate(nhat_ky):
            with self.subTest(i=i, cho=cho):
                self.assertEqual(c.buoc(**s), cho)

    def test_lo_buoc_mac_do_thi_thoi(self):
        c = Chay()
        s = dict(nv=(106, 'ready'), xong={105}, wearable=1)
        for _ in range(2):
            self.assertEqual(c.buoc(**s), 'mac-do')
            c.buoc(**s, pathing=1)
        self.assertEqual(c.buoc(**s), 'di-tiep')

    def test_cau_do_mo_ngay_trong_bang(self):
        # Nhận nhiệm vụ xong thì câu đố hiện luôn trong bảng đang mở: bước trả lời phải lên thay bước đang hiện.
        c = Chay()
        self.assertEqual(c.buoc(nv=(103, 'offered'), bang='dialogue'), 'bam-nhiem-vu-trong-bang')
        self.assertEqual(c.buoc(nv=(103, 'taken'), loai=8, bang='dialogue'), 'tra-loi')

    def test_cap_cao_la_nguoi_cu(self):
        # Lên cấp bằng đường khác, chưa làm nhiệm vụ tân thủ: không coi là người mới nữa.
        s = dict(nv=(106, 'ready'), xong={105}, wearable=1, idle=60)
        self.assertEqual(Chay().buoc(**s, level=29), 'mac-do')
        self.assertIsNone(Chay().buoc(**s, level=30))
        for g in KB['guides']:
            if g['newcomer']:
                self.assertTrue(any(dung(x, dict(level=30)) for x in g['stop']), g['id'])

    def test_day_che_tao(self):
        """Nhiệm vụ 144, 145 (KiemTheMobile#465): mua khoáng, luyện thỏi, rèn kiếm, trả; nguyên liệu mất thì nhắc mua lại."""
        c, xong = Chay(), {136, 143}
        di = [('offered', (), None, 'che-nhan-144'), ('offered', (), 'dialogue', 'che-bang-144-offered'),
              ('taken', (), None, 'che-mua-gap'), ('taken', (), 'dialogue', 'che-mua-dong'), ('taken', (), 'shop', 'che-mua-mon'),
              ('taken', (2384,), 'shop', 'che-thoi-mo'), ('taken', (2384,), 'crafting', 'che-thoi'),
              ('ready', (2385,), 'crafting', 'che-tra-144'), ('ready', (2385,), 'dialogue', 'che-bang-144-ready')]
        for tt, tui, bang, doi in di:
            with self.subTest(buoc=doi):
                self.assertEqual(c.buoc(nv=(144, tt), loai=10, tui=tui, bang=bang, xong=xong, level=40), doi)
        xong = xong | {144}
        for tt, tui, bang, doi in [('offered', (2385,), None, 'che-nhan-145'), ('offered', (2385,), 'dialogue', 'che-bang-145-offered'),
                                   ('taken', (2385,), None, 'che-kiem-mo'), ('taken', (2385,), 'crafting', 'che-kiem'),
                                   ('ready', (3787,), 'crafting', 'che-tra-145')]:
            with self.subTest(buoc=doi):
                self.assertEqual(c.buoc(nv=(145, tt), loai=10, tui=tui, bang=bang, xong=xong, level=40), doi)
        self.assertIsNone(c.buoc(nv=(146, 'offered'), xong=xong | {145}, level=40))

    def test_nut_huong_dan_che_tao(self):
        """Nút Hướng dẫn trong Kỹ Năng Sống (KiemTheMobile#492): luyện thỏi đồng, rèn kiếm; đóng bảng giữa chừng vẫn chỉ tiếp được."""
        def di(*hanh_trinh):
            con, dang = next(g for g in KB['guides'] if g['id'] == 'lam-theo-che-tao')['steps'], None
            for bang, tui, cho, them, doi in hanh_trinh:
                nhom, nghe, mon = cho if bang == 'crafting' else (-1, 0, 0)
                s = dict(started='crafting', bang=bang, tui=tui, craft_gene=nhom, craft_trade=nghe, product=mon, **them)
                if dang and any(dung(x, s) for x in dang['done']):
                    con, dang = con[con.index(dang) + 1:], None
                if not dang or not all(dung(x, s) for x in dang['when']):
                    dang = next((b for b in con if all(dung(x, s) for x in b['when'])), None)
                with self.subTest(buoc=doi, tui=tui):
                    self.assertEqual(dang and dang['id'], doi)

        K, THOI, KIEM = 'crafting', (1, 1, 2385), (0, 6, 3787)
        doc, dang_che, xong = {'read': 1}, {'crafting': 1}, {'crafted': 1}
        ren = [(K, (2385,), THOI, xong, 'lam-che-tao'), (None, (2385,), (), {}, 'lam-mo-lai-kiem'),
               (K, (2385,), THOI, {}, 'lam-che-tao'), (K, (2385,), (0, 7, 9), {}, 'lam-vu-khi'),
               (K, (2385,), (0, 6, 9), {}, 'lam-chon-kiem'), (K, (2385,), (0, 7, 9), {}, 'lam-vu-khi'),
               (K, (2385,), THOI, {}, 'lam-che-tao'), (K, (2385,), (0, 6, 9), {}, 'lam-chon-kiem'), (K, (2385,), KIEM, {}, 'lam-ren'),
               (K, (), KIEM, dang_che, 'lam-cho-kiem'), (K, (3787,), KIEM, xong, 'lam-xong'),
               (K, (3787,), KIEM, doc, 'lam-len-cap'), (K, (3787,), KIEM, doc, None)]
        # Chưa có khoáng: đi mua rồi quay lại, bảng mở lại ở nghề khác thì chọn lại từ đầu.
        di((K, (), (0, 6, 9), {}, 'lam-gia-cong'), (K, (), (1, 2, 9), {}, 'lam-khoang'), (K, (), (1, 1, 9), {}, 'lam-chon'),
           # Bấm lạc sang nghề khác, nhóm khác thì chỉ đường về.
           (K, (), (1, 2, 9), {}, 'lam-khoang'), (K, (), (0, 6, 9), {}, 'lam-gia-cong'), (K, (), (1, 1, 9), {}, 'lam-chon'),
           (K, (), THOI, {}, 'lam-nguyen-lieu'), (K, (), THOI, doc, 'lam-dong'), (None, (), (), {}, 'lam-ban-do'),
           (K, (), THOI, {}, 'lam-dong'), (None, (), (), {}, 'lam-ban-do'), ('local_map', (), (), {}, 'lam-ban-do-chon'),
           ('local_map', (), (), {'pathing': 1}, 'lam-dong-ban-do'), (None, (), (), {}, 'lam-toi-tiem'),
           ('dialogue', (), (), {}, 'lam-hoi-mua'), ('shop', (), (), {}, 'lam-mua'), ('shop', (2384,), (), {}, 'lam-mo-lai'),
           # Lỡ bán lại viên khoáng, trong túi có sẵn thỏi cũ: chỉ mua lại, không được báo xong.
           ('shop', (2385,), (), {}, 'lam-mua'), ('shop', (2384, 2385), (), {}, 'lam-mo-lai'),
           (K, (2384,), (0, 6, 9), {}, 'lam-gia-cong'), (K, (2384,), (1, 1, 9), {}, 'lam-chon'), (K, (2384,), THOI, {}, 'lam-che'),
           (None, (2384,), (), {}, 'lam-mo-lai'), (K, (2384,), THOI, {}, 'lam-che'),
           # Server trừ nguyên liệu ngay lúc bắt đầu: phải chờ, không được nói thiếu khoáng, kể cả khi túi có sẵn một thỏi.
           (K, (2385,), THOI, dang_che, 'lam-cho-thoi'), *ren)
        # Có sẵn khoáng: không phải đi mua.
        di((K, (2384,), THOI, {}, 'lam-nguyen-lieu'), (K, (2384,), THOI, doc, 'lam-che'), (K, (), THOI, dang_che, 'lam-cho-thoi'), *ren)
        # Đứng ở nơi không có tiệm Tạp Hóa (35: Thị trấn Bạch Tộc): về thôn, thành trước rồi mới tìm tiệm.
        con = next(g for g in KB['guides'] if g['id'] == 'lam-theo-che-tao')['steps']
        for s, doi in [(dict(map=35), 'lam-ve-thanh'), (dict(map=35, bang='local_map'), 'lam-ve-thanh-chon'),
                       (dict(map=35, pathing=1), 'lam-dang-ve-thanh'), (dict(map=35, pathing=1, bang='local_map'), 'lam-dang-ve-thanh'),
                       (dict(map=5), 'lam-ban-do'), (dict(map=5, bang='local_map'), 'lam-ban-do-chon')]:
            with self.subTest(noi=s):
                self.assertEqual(next(b['id'] for b in con if all(dung(x, dict(started='crafting', **s)) for x in b['when'])), doi)
        # Không bấm nút thì không bước nào của phần này tự hiện.
        self.assertIsNone(Chay().buoc(bang=K, level=40, xong={136}))

    def test_dung_yen_nhac_mai(self):
        c = Chay()
        s = dict(nv=(101, 'ready'))
        luot = next(b['times'] for g in KB['guides'] for b in g['steps'] if b['id'] == 'di-tiep')
        for _ in range(luot):
            self.assertEqual(c.buoc(**s), 'di-tiep')
            c.buoc(**s, pathing=1)
        self.assertIsNone(c.buoc(**s))
        for _ in range(3):
            self.assertEqual(c.buoc(**s, idle=20), 'dung-yen')
            c.buoc(**s, pathing=1)


if __name__ == '__main__':
    unittest.main()
