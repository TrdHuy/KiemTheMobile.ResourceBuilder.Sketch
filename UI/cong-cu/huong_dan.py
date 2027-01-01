#!/usr/bin/env python3
"""Kiểm kịch bản hướng dẫn: huong_dan.py [tutorial.json …], không ghi file thì kiểm mọi style. Tên điều kiện, chỗ chỉ và bảng phải có trong UI/huong-dan/quy-uoc.json, chép từ contract của ktmcli."""
import json
import sys
from pathlib import Path

UI = Path(__file__).resolve().parents[1]


def kiem(d, q, hinh):
    """Danh sách lỗi; rỗng là đạt. hinh: tên các chân dung có thật."""
    loi, da_co = [], set()

    def truong(x, can, cho):
        if not isinstance(x, dict) or set(x) != set(can):
            loi.append(f'{cho}: phải có đúng các trường {", ".join(can)}')
            return False
        return True

    def dieu_kien(x, cho, trong_done=False):
        ten = x.get('is')
        if ten not in q['conditions']:
            return loi.append(f'{cho}: không có loại điều kiện {ten}')
        if set(x) - {'not'} != {'is', *q['conditions'][ten]} or x.get('not', True) is not True:
            return loi.append(f'{cho}: {ten} sai trường')
        for k in q['conditions'][ten]:
            hop = x[k] in q['quest_states'] if k == 'state' else x[k] in q['panels'] if k == 'name' else type(x[k]) is int and x[k] >= 0
            if not hop:
                loi.append(f'{cho}: {ten}.{k} không nhận {x[k]!r}')
        if ten == 'read' and not trong_done:
            loi.append(f'{cho}: read chỉ dùng trong done')

    if not truong(d, ['schema', 'speakers', 'guides'], 'file'):
        return loi
    if d['schema'] != q['schema']:
        loi.append(f'schema phải là {q["schema"]}')
    for ma, s in d['speakers'].items():
        if truong(s, ['name', 'portrait'], f'người {ma}') and s['portrait'] and s['portrait'] not in hinh:
            loi.append(f'người {ma}: không có hình {s["portrait"]}')
    for g in d['guides']:
        if not truong(g, q['guide'], 'guide'):
            continue
        for x in g['stop']:
            dieu_kien(x, f'{g["id"]}.stop')
        for s in g['steps']:
            if not truong(s, q['step'], f'bước trong {g["id"]}'):
                continue
            ten = s['id']
            if ten in da_co:
                loi.append(f'{ten}: trùng id')
            da_co.add(ten)
            for x in s['when']:
                dieu_kien(x, f'{ten}.when')
            for x in s['done']:
                dieu_kien(x, f'{ten}.done', True)
            if any(x.get('is') == 'started' for x in s['done']):
                loi.append(f'{ten}: started chỉ dùng trong when')
            if not s['when'] or not s['done']:
                loi.append(f'{ten}: when và done không được rỗng')
            if s['speaker'] and s['speaker'] not in d['speakers']:
                loi.append(f'{ten}: không có người {s["speaker"]}')
            for t in s['targets']:
                if t not in q['targets']:
                    loi.append(f'{ten}: không có chỗ chỉ {t}')
            if s['gesture'] not in q['gestures'] or (s['gesture'] and not s['targets']):
                loi.append(f'{ten}: gesture sai hoặc không có chỗ để chỉ')
            if type(s['times']) is not int or s['times'] < 0 or type(s['dim']) is not bool:
                loi.append(f'{ten}: times hoặc dim sai kiểu')
            if not 0 < len(s['text']) <= 120:
                loi.append(f'{ten}: câu dẫn phải từ 1 tới 120 chữ cái')
            dang = json.dumps(s['when'], sort_keys=True)
            if any(json.dumps([x], sort_keys=True)[1:-1] in dang for x in s['done']):
                loi.append(f'{ten}: vừa hiện đã xong, done có điều kiện trùng when')
    return loi


if __name__ == '__main__':
    q = json.loads((UI / 'huong-dan/quy-uoc.json').read_bytes())
    hinh = set(json.loads((UI / 'quy-uoc/mon.json').read_bytes())['nhom']['nguoi-dan'])
    hong = False
    for tep in [Path(a) for a in sys.argv[1:]] or sorted(UI.glob('*/asset/huong-dan/tutorial.json')):
        d = json.loads(tep.read_bytes())
        loi = kiem(d, q, hinh)
        hong |= bool(loi)
        print(tep)
        print('\n'.join('LỖI ' + x for x in loi) or f'ĐẠT | {sum(len(g["steps"]) for g in d["guides"])} bước, {len(d["speakers"])} người dẫn')
    sys.exit(hong)
