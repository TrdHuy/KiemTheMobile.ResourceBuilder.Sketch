#!/usr/bin/env python3
"""Tạo tấm hình bằng công cụ ảnh có sẵn của Codex CLI. Dùng: gen.py UI/<Style> [<nhóm/tấm> ...] [--luong 6]. Bỏ qua tấm đã có, trừ khi thêm --lai.
--goc <thư mục>: vẽ lại theo hình gốc <tên món>.png, giữ dáng, màu và chi tiết của từng món. Không commit hình gốc của game.
--kem <ảnh> ...: gửi thêm ảnh tham khảo (phác thảo màn, món cùng bộ) cho mọi tấm của lần chạy. Che tên người chơi trước khi gửi, không commit ảnh chụp game."""
import argparse,re,shutil,subprocess,sys,tempfile,time
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path
from PIL import Image
from bo import Bo
def prompt(b,khoa,tep):
    t=b.tam[khoa]; c,r=t['luoi']; ds=list(t['mon'].items())
    if b.dac(khoa.split('/')[0],ds[0][0]): return f'{tep} - {t["kho"]}, OPAQUE full-bleed painting: {ds[0][1]}. {t["ghi"]}'
    mo='; '.join(f'({i+1}) {m}' for i,(_,m) in enumerate(ds))
    return (f'{tep} - {t["kho"]} sprite sheet with a genuinely transparent background (real alpha). Strict grid of {c} columns x {r} rows, exactly {len(ds)} separate objects in reading order, each centred in its cell with at least 40 px of empty transparent space around it, never touching a neighbour or the canvas edge: {mo}. {t["ghi"]}')
GIU=(' The attached image {} shows the ORIGINAL items on a grey backdrop, in the same grid order as this sheet. Each new object must be recognisably THE SAME ITEM redrawn: identical silhouette, pose, orientation, proportions, number and placement of parts, and the same colour on the same part. '
     'Missing pieces stay missing, bare gaps between parts stay open. Do not add tassels, ribbons, sleeves, wings, faces, gems or ornaments that the original lacks, and do not drop any it has. Plain surfaces stay plain: never borrow bamboo, leaves, mountains, clouds or other motifs from the style reference. Only the rendering changes to the reference style. Ignore the backdrop and any soft glow around an original. The short texts only help to read the small original; when text and picture differ, follow the picture.')
KEM=(' The other attached images ({}) are mock-ups and finished pieces of the same UI. Match their motifs, proportions, line weight and material for the matching objects; ignore any game scenery behind them and never copy their text, bars or numbers.')
def bang_goc(t,goc,ra):
    """Xếp hình gốc thành lưới đúng thứ tự của tấm."""
    c,r=t['luoi']; o=340; W=Image.new('RGB',(c*o,r*o),'#7d8286')
    for i,n in enumerate(t['mon']):
        im=Image.open(Path(goc)/f'{n}.png').convert('RGBA'); k=270/max(im.size); im=im.resize((round(im.width*k),round(im.height*k)),Image.LANCZOS); W.paste(im,(i%c*o+(o-im.width)//2,i//c*o+(o-im.height)//2),im)
    W.save(ra)
def chay(b,cap,goc=None,kem=()):
    t0=time.time(); d=Path(tempfile.mkdtemp(prefix='ui-')); ve=b.tam[cap[0]]['ve']; shutil.copy(b.goc/ve['anh_mau'],d/'mau.png'); ten={k:f'tam{i}.png' for i,k in enumerate(cap)}
    anh=['mau.png']
    if goc: anh+=[f'goc{i}.png' for i in range(len(cap))]; [bang_goc(b.tam[k],goc,d/f'goc{i}.png') for i,k in enumerate(cap)]
    for i,x in enumerate(kem): n=f'kem{i}{Path(x).suffix}'; shutil.copy(x,d/n); anh.append(n)
    p=(ve['phong_cach']+(KEM.format(', '.join(anh[-len(kem):])) if kem else '')+' Use the built-in image generation tool exactly once per image below, matching that style precisely, flat front view, NO text, NO letters, NO numbers unless an item asks for exact wording, NO watermark. Do not redraw the reference sheet itself. '
       'Save the untouched outputs (no resize, no re-encode) in the current directory under the given names, then stop. No inspection steps.\n'+'\n'.join(prompt(b,k,n)+(GIU.format(f'goc{i}.png') if goc else '') for i,(k,n) in enumerate(ten.items())))
    lenh=['codex','exec','--ignore-user-config','-m','gpt-6.2-sol','--effort','low','--skip-git-repo-check','-C',str(d),'-s','workspace-write','--json',*(x for a in anh for x in ('-i',str(d/a))),'--',p]; loi=''
    for _ in range(2):   # công cụ ảnh thỉnh thoảng treo, thử lại một lần
        try: r=subprocess.run(lenh,stdin=subprocess.DEVNULL,capture_output=True,text=True,timeout=240); loi=(r.stdout+r.stderr)[-300:]
        except subprocess.TimeoutExpired: loi='quá 240 giây'
        if all((d/n).exists() for n in ten.values()): break
    for k,n in ten.items():
        ok=(d/n).exists(); o=b.nguon/'tam'/f'{k}.png'; o.parent.mkdir(parents=True,exist_ok=True)
        if ok: shutil.copy(d/n,o)
        print(('xong ' if ok else 'HỎNG ')+k,f'{time.time()-t0:.0f}s','' if ok else loi,flush=True)
    shutil.rmtree(d)
if __name__=='__main__':
    a=argparse.ArgumentParser(); a.add_argument('style'); a.add_argument('tam',nargs='*'); a.add_argument('--luong',type=int,default=6); a.add_argument('--lai',action='store_true'); a.add_argument('--goc'); a.add_argument('--kem',nargs='+',default=[]); a=a.parse_args(); b=Bo(a.style)
    ks=[k for k in (a.tam or b.tam) if a.lai or not (b.nguon/'tam'/f'{k}.png').exists()]
    print(len(ks),'tấm'); m=1 if a.goc or a.kem else 2; nhom={}; [nhom.setdefault(k.split('/')[0],[]).append(k) for k in ks]; caps=[v[i:i+m] for v in nhom.values() for i in range(0,len(v),m)]   # mỗi nhóm có thể có ảnh mẫu riêng
    with ThreadPoolExecutor(a.luong) as e: list(e.map(lambda c:chay(b,c,a.goc,a.kem),caps))
