#!/usr/bin/env python3
"""Tạo tấm hình bằng công cụ ảnh có sẵn của Codex CLI. Dùng: gen.py UI/<Style> [<nhóm/tấm> ...] [--luong 6]. Bỏ qua tấm đã có, trừ khi thêm --lai."""
import argparse,re,shutil,subprocess,sys,tempfile,time
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path
from bo import Bo
def prompt(b,khoa,tep):
    t=b.tam[khoa]; c,r=t['luoi']; ds=list(t['mon'].items())
    if b.dac(khoa.split('/')[0],ds[0][0]): return f'{tep} - {t["kho"]}, OPAQUE full-bleed painting: {ds[0][1]}. {t["ghi"]}'
    mo='; '.join(f'({i+1}) {m}' for i,(_,m) in enumerate(ds))
    return (f'{tep} - {t["kho"]} sprite sheet with a genuinely transparent background (real alpha). Strict grid of {c} columns x {r} rows, exactly {len(ds)} separate objects in reading order, each centred in its cell with at least 40 px of empty transparent space around it, never touching a neighbour or the canvas edge: {mo}. {t["ghi"]}')
def chay(b,cap):
    t0=time.time(); d=Path(tempfile.mkdtemp(prefix='ui-')); shutil.copy(b.goc/b.ve['anh_mau'],d/'mau.png'); ten={k:f'tam{i}.png' for i,k in enumerate(cap)}
    p=(b.ve['phong_cach']+' Use the built-in image generation tool exactly once per image below, matching that style precisely, flat front view, NO text, NO letters, NO numbers unless an item asks for exact wording, NO watermark. Do not redraw the reference sheet itself. '
       'Save the untouched outputs (no resize, no re-encode) in the current directory under the given names, then stop. No inspection steps.\n'+'\n'.join(prompt(b,k,n) for k,n in ten.items()))
    r=subprocess.run(['codex','exec','--ignore-user-config','-m','gpt-6.2-sol','--effort','low','--skip-git-repo-check','-C',str(d),'-s','workspace-write','--json','-i',str(d/'mau.png'),'--',p],stdin=subprocess.DEVNULL,capture_output=True,text=True,timeout=420)
    for k,n in ten.items():
        ok=(d/n).exists(); o=b.nguon/'tam'/f'{k}.png'; o.parent.mkdir(parents=True,exist_ok=True)
        if ok: shutil.copy(d/n,o)
        print(('xong ' if ok else 'HỎNG ')+k,f'{time.time()-t0:.0f}s','' if ok else (r.stdout+r.stderr)[-300:],flush=True)
    shutil.rmtree(d)
if __name__=='__main__':
    a=argparse.ArgumentParser(); a.add_argument('style'); a.add_argument('tam',nargs='*'); a.add_argument('--luong',type=int,default=6); a.add_argument('--lai',action='store_true'); a=a.parse_args(); b=Bo(a.style)
    ks=[k for k in (a.tam or b.tam) if a.lai or not (b.nguon/'tam'/f'{k}.png').exists()]
    print(len(ks),'tấm'); caps=[ks[i:i+2] for i in range(0,len(ks),2)]
    with ThreadPoolExecutor(a.luong) as e: list(e.map(lambda c:chay(b,c),caps))
