"""Đọc một bộ giao diện (UI/<Style>) và quy ước chung (UI/quy-uoc). Mọi công cụ lấy đường dẫn và cấu hình từ đây."""
import json
from pathlib import Path


def so_man(chuoi):
    """'1 5-7' -> 1, 5, 6, 7."""
    for doan in chuoi.split():
        dau, _, cuoi = doan.partition('-')
        yield from range(int(dau), int(cuoi or dau) + 1)


class QuyUoc:
    """Tên món theo nhóm và món dùng cho từng màn. Client gọi hình theo các tên này nên mọi style phải giống nhau."""

    def __init__(self, thu_muc):
        mon, man = (json.loads((Path(thu_muc) / f'{t}.json').read_bytes()) for t in ('mon', 'man'))
        self.nhom = mon['nhom']
        self.nen_dac, self.long_trong, self.dia_tron = (set(mon[k]) for k in ('nen_dac', 'long_trong', 'dia_tron'))
        self.ten_man = man['ten']

        def mo(ds):
            for x in ds:
                if x[0] == '@':
                    yield from mo(man['cum'][x[1:]])
                else:
                    yield x
        gom = {}
        for so, ds in man['mon']:
            for m in so_man(so):
                gom.setdefault(m, set()).update(mo(ds))
        self.man = {str(m): sorted(gom[m]) for m in sorted(gom)}


class Bo:
    def __init__(self, thu_muc):
        self.goc = Path(thu_muc).resolve()
        self.cau_hinh, self.nguon, self.asset, self.xem = (self.goc / t for t in ('cau-hinh', 'nguon', 'asset', 'xem'))
        self.quy_uoc = QuyUoc(self.goc.parent / 'quy-uoc')
        self.__dict__.update(self.doc('bo.json'))       # ten, schema, nhom, và ve, font, mau_chu, icon nếu có
        self.tam = self._tam()
        lap = self.doc('lap.json')
        self.lat, self.quang, self.co = lap['lat'], set(lap['quang']), {}
        self.nhan = lap.get('nhan', {})
        self.khung = lap.get('khung', {})
        for px, ds in lap['co']:                        # dòng sau đè dòng trước
            for x in ds:
                nhom, _, duoi = x.partition('/')
                ten = self.mon(nhom) if duoi == '*' else self.tam[x]['mon'] if x in self.tam else [x]
                self.co.update(dict.fromkeys(ten, px))

    def doc(self, tep):
        return json.loads((self.cau_hinh / tep).read_bytes())

    def _tam(self):
        """{nhóm/tấm: {kho, luoi, ghi, mon, ve}}. Trống khi style chỉ nộp hình đã cắt."""
        ra = {}
        for nhom in self.nhom:
            if (self.cau_hinh / f'tam/{nhom}.json').exists():
                d = self.doc(f'tam/{nhom}.json')
                for t in d['tam']:
                    ghi = t.get('ghi', '')
                    ra[f'{nhom}/{t["ten"]}'] = {**t, 've': d.get('ve') or self.__dict__.get('ve'), 'ghi': d['ghi_chung'][ghi[1:]] if ghi[:1] == '@' else ghi}
        return ra

    def mon(self, nhom):
        """Tên món mà nhóm phải có, đúng thứ tự."""
        if nhom == 'icon':                              # mỗi style tự đặt phương án icon ứng dụng
            return [self.icon['nen'], *self.icon['phuong_an'].values()]
        return self.quy_uoc.nhom[nhom]

    def dac(self, nhom, ten):
        """Món là ảnh nền đặc, không có vùng trong suốt."""
        return f'{nhom}/{ten}' in self.quy_uoc.nen_dac or nhom == 'icon' and ten == self.icon['nen']

    def tep_font(self, kieu):
        return self.asset / 'font' / f'{self.font[kieu]}.ttf'

    def bang(self, nhom):
        return json.loads((self.asset / nhom / 'ui.json').read_bytes())
