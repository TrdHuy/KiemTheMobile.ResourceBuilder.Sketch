#!/usr/bin/env python3
"""Ghi quy-uoc/BANG-MAN.md từ mon.json và man.json. Thêm --kiem để chỉ báo lệch, không ghi."""
import sys
from pathlib import Path
from bo import QuyUoc
D = Path(__file__).resolve().parents[1] / 'quy-uoc'
q = QuyUoc(D)
s = ('# Món nào dùng cho màn nào\n\nSố màn theo KiemTheMobile#315. File này do `cong-cu/bang_man.py` tạo từ `man.json`, '
     'cùng dữ liệu với khóa `man` trong các `ui.json`.\n\n| Màn | Tên | Món |\n|---|---|---|\n')
s += ''.join(f'| {m} | {q.ten_man[m]} | ' + ', '.join(f'`{x}`' for x in ds) + ' |\n' for m, ds in q.man.items())
if '--kiem' in sys.argv:
    dung = (D / 'BANG-MAN.md').read_text() == s
    print('BANG-MAN.md', 'ĐẠT' if dung else 'lệch man.json, chạy lại bang_man.py')
    sys.exit(not dung)
(D / 'BANG-MAN.md').write_text(s)
