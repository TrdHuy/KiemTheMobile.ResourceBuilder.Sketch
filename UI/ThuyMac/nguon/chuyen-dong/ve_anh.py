#!/usr/bin/env python3
"""Vẽ hai món của nhóm chuyển động: vet_muc.png (nhiễu lặp cho mực loang) và dau_an.png (con dấu hoàn thành).
Chạy trong UI/: python ThuyMac/nguon/chuyen-dong/ve_anh.py. Cùng hạt giống nên chạy lại ra đúng ảnh cũ."""
from pathlib import Path
import numpy as np
from PIL import Image, ImageDraw, ImageFont

BO = Path(__file__).resolve().parents[2]
RA = BO / 'asset/chuyen-dong/mon'


def nhieu(co, song, rng, bep=(1, 1)):
    """Nhiễu mượt lặp khít hai chiều, giá trị trải đều 0..1. song: bước sóng trung bình theo px, bep: kéo dài theo từng trục."""
    fy, fx = np.meshgrid(np.fft.fftfreq(co) * bep[1], np.fft.fftfreq(co) * bep[0], indexing='ij')
    f = np.hypot(fx, fy) * song
    pho = np.where(f > 0, 1 / np.maximum(f, .5) ** 1.9, 0)
    v = np.fft.ifft2(np.fft.fft2(rng.standard_normal((co, co))) * pho).real
    return v.ravel().argsort().argsort().reshape(co, co) / (co * co - 1)


def vet_muc():
    """R: vệt loang. G: thớ chổi kéo ngang."""
    rng = np.random.default_rng(416)
    r, g = nhieu(128, 40, rng), nhieu(128, 30, rng, (7, .8))
    Image.fromarray(np.uint8(np.dstack([r, g, r * 0, r * 0 + 1]) * 255)).save(RA / 'vet_muc.png', optimize=True)


def dau_an():
    co, son = 288, (176, 34, 28)
    mat = Image.new('L', (co, co), 0)
    d = ImageDraw.Draw(mat)
    d.rounded_rectangle((14, 14, co - 14, co - 14), 26, fill=255)
    d.rounded_rectangle((26, 26, co - 26, co - 26), 18, outline=0, width=6)
    for chu, y in (('Hoàn', 100), ('Thành', 188)):
        d.text((co / 2 - 4, y), chu, fill=0, font=ImageFont.truetype(str(BO / 'asset/font/ChiTangBong-Title.ttf'), 88), anchor='mm')
    rng = np.random.default_rng(7)
    a = np.asarray(mat) / 255.
    lon, min_ = (np.tile(nhieu(co, s, rng), (1, 1)) for s in (90, 7))
    # mực son không đều tay: chỗ dày chỗ mỏng, mép sứt nhẹ
    day = np.clip((lon * .55 + min_ * .45 - .05) * 7, 0, 1) * (.8 + .2 * lon)
    Image.fromarray(np.uint8(np.dstack([np.full((co, co, 3), son), a * day * 255]))).save(RA / 'dau_an.png', optimize=True)


vet_muc()
dau_an()
