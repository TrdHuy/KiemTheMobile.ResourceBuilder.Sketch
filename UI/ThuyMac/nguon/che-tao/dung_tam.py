#!/usr/bin/env python3
"""Dựng tấm linh_tran: hình Codex vẽ trên nền đen (linh_tran.png ở đây) đổi độ sáng thành độ trong, để đặt được lên cảnh núi sáng. Chạy trước cat.py."""
from pathlib import Path
import numpy as np
from PIL import Image

O = Path(__file__).parent
a = np.asarray(Image.open(O / 'linh_tran.png').convert('RGB')).astype(float)
sang = a.max(2)
mau = np.where(sang[..., None] > 0, a * 255 / np.maximum(sang, 1)[..., None], 255)
ra = np.dstack([mau, np.clip((sang - 10) * 1.25, 0, 255)])
Image.fromarray(np.uint8(np.clip(ra, 0, 255)), 'RGBA').save(O.parent / 'tam/che-tao/linh_tran.png', optimize=True)
