"""Route Sketch PRs and measure their PNG blobs with the pinned Character Concept QA."""
import argparse
import base64
from collections import Counter
import hashlib
import io
import json
import os
from pathlib import Path
import re
import subprocess
import sys

VIEWS = ('front', 'side', 'back')
BASELINE = 'CharacterActionSet/Male/Baseline'
BASELINE_FILES = {'manifest.json', *(f'{v}.png' for v in VIEWS)}
INFRA = {'.github/workflows/ci.yml', '.github/workflows/export-godot.yml',
         '.github/workflows/export-ui-godot.yml', '.github/scripts/ruler_qa.py', 'README.md'}
UI_WORKFLOW = '.github/workflows/ui-qa.yml'
SPRITE_WORKFLOW = '.github/workflows/build-character-sprites.yml'
SPRITE_SCRIPTS = '.github/scripts/character_sprites/'
# Thư mục dùng lại model của bộ khác, không chứa ảnh.
ASSET_LINK = re.compile(r'CharacterActionSet(?:/[A-Za-z0-9_-]+){3}/asset\.yml')
# Adapter Legacy chỉ dùng khi ghép lớp, không phải ảnh concept hay action mới.
LEGACY_ADAPTER = re.compile(
    r'CharacterActionSet/Male/Armor/armor[0-9]+/(?:actions/[A-Za-z0-9_]+\.)?legacy-adapter\.yml'
)
CONCEPT = re.compile(r'(CharacterActionSet/[A-Za-z0-9_-]+/[A-Za-z0-9_-]+/[A-Za-z0-9_-]+/concept)/[^/]+')
DRAWING = re.compile(r'CharacterActionSet/(?:Male/Baseline/|.*/concept/|.*\.(?:png|jpe?g|webp)$|.*landmarks\.json$)', re.I)
PNG_LIMIT = 1200 * 1200 * 5
COMMENT_MARKER = '<!-- sketch-ruler-qa-ci:v1 -->'


def api(path, *flags):
    return json.loads(subprocess.check_output(['gh', 'api', path, *flags], text=True))


def route(title, files):
    paths = {path for row in files for field in ('filename', 'previous_filename')
             if (path := row.get(field))}
    # Bộ UI có gate riêng ở ui-qa.yml, không chứa ảnh concept nhân vật.
    if re.match(r'^\[ui\](?:\s|$)', title):
        if not paths or not all(p.startswith('UI/') or p in INFRA or p == UI_WORKFLOW for p in paths):
            raise ValueError('PR [ui] chỉ được sửa file trong UI/ và hạ tầng QA.')
        return 'infrastructure', []
    # Concept thú cưỡi có bộ kiểm riêng ở build-rider.yml.
    paths = {p for p in paths if not p.startswith('CharacterActionSet/Rider/')}
    # Chỉ đo concept 2D: PR có ảnh, landmarks, file trong concept/ hay Baseline/, hoặc tự nhận nhãn concept.
    if not re.search(r'\[(?:skill|baseline\])', title) and not any(map(DRAWING.match, paths)):
        return 'infrastructure', []
    if '[sprite-build]' in title.lower().split():
        # Chỉ loại đầu vào/build script sprite khỏi danh sách ảnh cần đo.
        recipe = re.compile(r'CharacterActionSet/Male/Armor/armor00/(?:model\.yml|rig\.yml|parts\.json|bundle-groups\.json|actions/[A-Za-z0-9_]+\.(?:action\.yml|render\.json))')
        # Khi gỡ metadata sprite, tiếp tục đo mọi ảnh và landmarks của concept trong diff.
        removed_metadata = {r['filename'] for r in files if r.get('status') == 'removed' and
                            re.fullmatch(r'CharacterActionSet/Male/(?:Armor/armor00/[^/]+\.json|[A-Za-z0-9_]+/[A-Za-z0-9_]+\.animation\.json)', r['filename'])}
        paths = {p for p in paths - removed_metadata if p != SPRITE_WORKFLOW and not p.startswith(SPRITE_SCRIPTS) and not recipe.fullmatch(p) and not ASSET_LINK.fullmatch(p)}
        if paths <= INFRA:
            return 'infrastructure', []
        title = ' '.join(t for t in title.split() if t.lower() != '[sprite-build]')
    # Gate 3D tự nhận YAML theo diff. Giữ lại ảnh và landmarks cho Ruler.
    model = re.compile(r'CharacterActionSet/Male/Armor/[A-Za-z0-9_-]+/(?:model\.yml|rig\.yml|parts\.json|bundle-groups\.json|actions/[A-Za-z0-9_]+\.(?:action\.yml|render\.json))')
    paths = {p for p in paths if not model.fullmatch(p) and not p.startswith('.github/scripts/model_qa/')
             and p != '.github/workflows/model-qa.yml'}
    paths = {p for p in paths if not LEGACY_ADAPTER.fullmatch(p)}
    if not paths:
        return 'infrastructure', []
    if re.match(r'^\[baseline\](?:\s|$)', title):
        allowed = {f'{BASELINE}/{name}' for name in BASELINE_FILES}
        if not paths or not paths <= allowed:
            raise ValueError('PR [baseline] chỉ được sửa file trong Male/Baseline.')
        if any(row.get('status') in ('removed', 'renamed') or row.get('previous_filename') for row in files):
            raise ValueError('Không xóa hoặc đổi tên file baseline trong PR này.')
        return 'baseline', [BASELINE]
    if paths and not title.startswith('[skill') and all(
            p in INFRA or p == SPRITE_WORKFLOW or p.startswith(SPRITE_SCRIPTS) or ASSET_LINK.fullmatch(p) for p in paths):
        return 'infrastructure', []
    tag = re.match(r'^\[([^\]]+)\](?:\s|$)', title)
    if tag and tag[1] == 'skill131':
        concepts = set()
        names = {'landmarks.json'} | {view + suffix for view in VIEWS for suffix in ('.png', '-layer.png', '-plan.json')}
        for path in paths:
            matched = CONCEPT.fullmatch(path)
            if not matched or Path(path).name not in names or Path(path).parts[1:3] not in (
                    ('Male', 'Armor'), ('Male', 'Helm'), ('Male', 'Hair')):
                raise ValueError('PR [skill131] chỉ nhận ảnh, landmarks.json, layer và plan của một bộ concept.')
            concepts.add(matched[1])
        if len(concepts) != 1:
            raise ValueError('Cần đúng một bộ ảnh skill131.')
        return 'skill131', sorted(concepts)
    if not tag or tag[1] != 'skill125':
        raise ValueError('PR concept phải bắt đầu bằng [skill125].')
    concepts = sorted({match[1] for path in paths if (match := CONCEPT.fullmatch(path))})
    if not concepts:
        raise ValueError('Không tìm thấy thư mục CharacterActionSet/<giới>/<loại>/<asset>/concept trong thay đổi.')
    return 'skill125', concepts


def route_pr(args):
    repo = args.repo
    endpoint = f'repos/{repo}/pulls/{args.number}'
    pr = api(endpoint)
    if pr['head']['sha'] != args.sha or pr['title'] != args.title or pr['base']['ref'] != 'master':
        raise ValueError('PR đã đổi trong lúc CI bắt đầu. Lượt kiểm tra mới sẽ xử lý nội dung hiện tại.')
    pages = api(f'{endpoint}/files?per_page=100', '--paginate', '--slurp')
    files = [row for page in pages for row in page]
    if len(files) != pr['changed_files']:
        raise ValueError('GitHub chưa cung cấp đủ danh sách file đã đổi.')
    mode, concepts = route(args.title, files)
    args.plan.write_text(json.dumps(concepts), encoding='utf-8')
    with Path(os.environ['GITHUB_OUTPUT']).open('a', encoding='utf-8') as stream:
        print(f'mode={mode}', file=stream)
    if mode == 'infrastructure':
        report(args, 'PR hạ tầng CI. Không có ảnh concept trong phạm vi kiểm tra.\n')


def tree_reader(repo, sha):
    endpoint = f'repos/{repo}/git'
    trees = {}

    def read(path):
        tree_sha = sha
        for index, component in enumerate(path.parts):
            if tree_sha not in trees:
                tree = api(f'{endpoint}/trees/{tree_sha}')
                if tree.get('truncated'):
                    raise ValueError('Cây Git không đầy đủ.')
                trees[tree_sha] = {entry['path']: entry for entry in tree['tree']}
            entry = trees[tree_sha].get(component)
            if not entry:
                raise ValueError('Thiếu ảnh.')
            tree_sha = entry['sha']
            if index < len(path.parts) - 1 and entry['type'] != 'tree':
                raise ValueError('Thư mục ảnh phải nằm trực tiếp trong cây Git.')
        if entry['mode'] != '100644' or not 0 < entry.get('size', 0) <= PNG_LIMIT:
            raise ValueError('Dữ liệu phải là file thường trong Git, dung lượng tối đa 7.200.000 byte.')
        blob = api(f'{endpoint}/blobs/{tree_sha}')
        if blob.get('encoding') != 'base64' or blob['size'] != entry['size']:
            raise ValueError('GitHub trả dữ liệu ảnh không đầy đủ.')
        data = base64.b64decode(blob['content'])
        if len(data) != entry['size']:
            raise ValueError('Số byte nhận được không khớp.')
        return data

    return read


def report(args, message):
    args.out.mkdir(parents=True, exist_ok=True)
    path = args.out / 'summary.md'
    with path.open('a', encoding='utf-8') as stream:
        stream.write(message)
    summary = os.environ.get('GITHUB_STEP_SUMMARY')
    if summary:
        with Path(summary).open('a', encoding='utf-8') as stream:
            stream.write(message)


def rows(data):
    for group in ('metrics', 'anatomical_measurements', 'landmark_measurements'):
        for name, metric in data[group].items():
            values = [json.dumps(metric[key], ensure_ascii=False) for key in ('target', 'actual', 'delta', 'status')]
            yield f"| `{name}` | {' | '.join(values)} |"
    for name, status in data['visual_checks'].items():
        yield f'| `{name}` | — | — | — | {status} |'


def measure(args):
    reader = tree_reader(args.repo, args.sha) if args.repo else lambda path: (args.input / path).read_bytes()
    concepts = json.loads(args.plan.read_text(encoding='utf-8'))
    if not concepts or any(not CONCEPT.fullmatch(f'{folder}/front.png') for folder in concepts):
        raise ValueError('Thiếu đường dẫn concept hợp lệ.')
    report(args, f'# Ruler QA ảnh bàn giao\n\nPR SHA `{args.sha}` · Skill QA SHA `{args.skill_sha}`\n\n')
    failed = False
    for concept in concepts:
        out = args.out / Path(concept).parent
        for view in VIEWS:
            candidate = Path(concept) / f'{view}.png'
            view_summary = [f'## {view.title()} · `{concept}`', '']
            try:
                data = reader(candidate)
            except (ValueError, OSError, subprocess.CalledProcessError) as error:
                failed = True
                reason = 'GitHub không đọc được blob tại SHA đã chốt.' if isinstance(error, subprocess.CalledProcessError) else str(error)
                view_summary.extend([f'**FAIL** · {reason}', ''])
            else:
                temporary_input = args.scratch / candidate
                temporary_input.parent.mkdir(parents=True, exist_ok=True)
                temporary_input.write_bytes(data)
                result = subprocess.run(
                    [sys.executable, str(args.pipeline), 'qa-submission', '--view', view,
                     '--candidate', str(temporary_input), '--out', str(out)],
                    text=True, capture_output=True, check=False,
                    env={key: value for key, value in os.environ.items()
                         if key not in ('GH_TOKEN', 'GITHUB_TOKEN')},
                )
                if result.returncode:
                    failed = True
                view_report = out / f'{view}-report.json'
                if view_report.is_file():
                    payload = json.loads(view_report.read_text(encoding='utf-8'))
                    status = 'FAIL' if result.returncode else 'PASS raster · Chờ Owner duyệt'
                    view_summary.extend([f'**{status}**', '', '| Metric | Target | Actual | Delta | Status |',
                                         '| --- | --- | --- | --- | --- |', *rows(payload), ''])
                else:
                    failed = True
                    view_summary.extend(['**FAIL** · Ảnh hỏng, sai format/canvas hoặc QA không tạo được báo cáo.', ''])
                    print(result.stderr, file=sys.stderr)
            report(args, '\n'.join(view_summary) + '\n\n')
    return int(failed)



def measure_fixed(args):
    concepts = json.loads(args.plan.read_text())
    folder = Path(concepts[0])
    profile = folder.parts[2]
    raw = args.scratch / 'raw'
    baseline = args.scratch / 'baseline'
    raw.mkdir(parents=True)
    baseline.mkdir()
    reference = args.pipeline.resolve().parents[2] / 'references/concept-landmarks.json'
    baseline_sha = json.loads(reference.read_text())['source_commit']
    if not re.fullmatch('[0-9a-f]{40}', baseline_sha):
        raise ValueError('Skill phải ghim một commit đầy đủ cho baseline.')
    base_reader = tree_reader(args.repo, baseline_sha)
    for name in BASELINE_FILES:
        (baseline / name).write_bytes(base_reader(Path(BASELINE) / name))
    reader = tree_reader(args.repo, args.sha)
    listing = api(f'repos/{args.repo}/contents/{folder}?ref={args.sha}')
    names = {entry['name'] for entry in listing}
    required = ['landmarks.json', *(view + '.png' for view in VIEWS)]
    missing = sorted(set(required) - names)
    if missing:
        raise ValueError('Thiếu file bắt buộc: ' + ', '.join(missing))
    for name in required:
        (raw / name).write_bytes(reader(folder / name))
    process = subprocess.run(
        [sys.executable, str(args.pipeline), '--stage', 'concept', '--baseline', str(baseline),
         '--raw', str(raw), '--profile', profile, '--out', str(args.out),
         '--landmarks', str(raw / 'landmarks.json')],
        env={k: v for k, v in os.environ.items() if k not in ('GH_TOKEN', 'GITHUB_TOKEN')})
    review = json.loads((args.out / 'qa.json').read_text())
    if review.get('schema') != 'concept.v2':
        raise ValueError('Phiên bản skill không xuất report concept.v2.')
    labels = {'size': 'Kích thước', 'body': 'Tỉ lệ cơ thể',
              'symmetry': 'Đối xứng', 'face': 'Tỉ lệ khuôn mặt'}
    states = {'NOT_APPLICABLE': 'Không áp dụng', 'NO_REFERENCE': 'Baseline che mốc',
              'BLOCKED': 'Chưa đủ dữ liệu', 'UNMEASURABLE': 'Không đo được'}
    report(args, f"**{review['status']}** · {profile} · PR `{args.sha[:7]}` · skill131 `{args.skill_sha}` · baseline `{baseline_sha[:7]}`\n\n")
    if 'error' in review:
        report(args, review['error'] + '\n')
    counts = Counter(metric['status'] for view in review['views'].values()
                     for group in view['groups'].values() for metric in group['metrics'].values())
    if review['views']:
        marks = sum(len(view['observed']) for view in review['views'].values())
        report(args, f"{marks} mốc · {counts['PASS']} phép đạt · {counts['FAIL']} vượt ngưỡng · "
               f"{counts['UNMEASURABLE']} không đo được\n\n")
    for view, details in review['views'].items():
        table = ['## ' + view.title(), '', '| Nhóm | Phép đo | Baseline | Ảnh PR | Chênh lệch | Dung sai ± | Kết quả |',
                 '|---|---|---:|---:|---:|---:|---|']
        for group, section in details['groups'].items():
            status = section['status']
            table.append(f"| **{labels[group]}** | | | | | | **{states.get(status, status)}** |")
            for name, metric in section['metrics'].items():
                cells = ['—' if metric[k] is None else f"{metric[k]:.4f}".rstrip('0').rstrip('.')
                         for k in ('baseline', 'actual', 'delta', 'tolerance')]
                status = metric['status']
                table.append('| | `' + name + '` | ' + ' | '.join([*cells, states.get(status, status)]) + ' |')
        report(args, '\n'.join(table) + '\n\n')
    return process.returncode


def validate_baseline(reader, names):
    """Check original reference bytes, not ruler alignment or outfit QA."""
    from PIL import Image

    names = set(names)
    if not {'front.png', 'manifest.json'} <= names or not names <= BASELINE_FILES:
        raise ValueError('Baseline phải có front.png và manifest.json; chỉ cho phép thêm side.png/back.png.')
    manifest_data = reader(Path(BASELINE) / 'manifest.json')
    if len(manifest_data) > 65536:
        raise ValueError('Manifest quá lớn.')
    manifest = json.loads(manifest_data)
    if not isinstance(manifest, dict) or manifest.get('schema') != 'kiemthe.sketch.baseline.v1':
        raise ValueError('Sai schema manifest.')
    if (manifest.get('character') != 'Male' or type(manifest.get('version')) is not int
            or manifest['version'] < 1 or manifest.get('status') != 'source-reference'
            or not isinstance(manifest.get('source'), str) or not manifest['source'].strip()):
        raise ValueError('Thiếu phiên bản, nhân vật, nguồn hoặc trạng thái ảnh nguồn.')
    declared = manifest.get('files')
    if not isinstance(declared, dict) or set(declared) != names - {'manifest.json'}:
        raise ValueError('Danh sách ảnh trong manifest không khớp thư mục baseline.')
    results = {}
    allowed_modes = ('RGB', 'RGBA') if manifest['version'] >= 3 else ('RGBA',)
    for name in sorted(declared):
        data = reader(Path(BASELINE) / name)
        if not 0 < len(data) <= PNG_LIMIT:
            raise ValueError(f'{name}: dung lượng không hợp lệ.')
        with Image.open(io.BytesIO(data)) as im:
            if (im.format != 'PNG' or im.mode not in allowed_modes or getattr(im, 'n_frames', 1) != 1
                    or not all(0 < d <= 4096 for d in im.size)):
                raise ValueError(f'{name}: yêu cầu PNG tĩnh ({", ".join(allowed_modes)}), mỗi chiều không quá 4096 px.')
            width, height = im.size
            mode = im.mode
            im.verify()
        with Image.open(io.BytesIO(data)) as im:
            im.load()
            if mode == 'RGBA':
                minimum, maximum = im.getchannel('A').getextrema()
                if minimum != 0 or maximum == 0:
                    raise ValueError(f'{name}: thiếu nền trong suốt hoặc ảnh rỗng.')
        actual = {
            'format': 'PNG', 'mode': mode, 'width': width, 'height': height,
            'bytes': len(data), 'sha256': hashlib.sha256(data).hexdigest(),
            'git_blob_sha1': hashlib.sha1(f'blob {len(data)}'.encode('ascii') + b'\x00' + data).hexdigest(),
        }
        if declared[name] != actual:
            raise ValueError(f'{name}: metadata hoặc checksum không khớp byte gốc.')
        results[name] = actual
    return results


def measure_baseline(args):
    if json.loads(args.plan.read_text(encoding='utf-8')) != [BASELINE]:
        raise ValueError('Sai đường dẫn baseline trong kế hoạch QA.')
    if args.repo:
        listing = api(f'repos/{args.repo}/contents/{BASELINE}?ref={args.sha}')
        if not isinstance(listing, list) or any(row.get('type') != 'file' for row in listing):
            raise ValueError('Baseline chỉ chứa file thường.')
        names = [row['name'] for row in listing]
        reader = tree_reader(args.repo, args.sha)
    else:
        names = [p.name for p in (args.input / BASELINE).iterdir()]
        reader = lambda path: (args.input / path).read_bytes()
    results = validate_baseline(reader, names)
    args.out.mkdir(parents=True, exist_ok=True)
    (args.out / 'baseline-report.json').write_text(json.dumps({
        'status': 'PASS', 'scope': 'source-integrity-only', 'pr_sha': args.sha,
        'files': results,
    }, ensure_ascii=False, indent=2) + '\n', encoding='utf-8')
    report(args, '# QA baseline nguồn\n\n**PASS** — xác minh byte gốc, định dạng PNG và checksum; không xác nhận ruler, pose, mỹ thuật hay đủ ba góc.\n\n'
           + '| File | Kích thước | Byte | SHA-256 |\n| --- | --- | ---: | --- |\n'
           + ''.join(f"| {name} | {v['width']} × {v['height']} | {v['bytes']} | `{v['sha256']}` |\n"
                     for name, v in results.items()))
    return 0


def publish(args):
    run_url = os.environ['RUN_URL']
    result = 'PASS' if os.environ['QA_RESULT'] == 'success' else 'FAIL'
    repo = args.repo
    endpoint = f'repos/{repo}/pulls/{args.number}'

    def is_current():
        pr = api(endpoint)
        return (pr['head']['sha'] == args.sha and pr['title'] == args.title
                and pr['base']['ref'] == 'master' and pr['state'] == 'open')

    if not is_current():
        return 0

    fixed_report = args.out / 'qa.json'
    if result == 'FAIL' and fixed_report.is_file() and json.loads(fixed_report.read_text()).get('status') == 'BLOCKED':
        result = 'BLOCKED'
    parts = [COMMENT_MARKER, '## Ruler QA · Ảnh bàn giao',
             f'Check **{result}** cho commit `{args.sha[:7]}`. '
             f'[Run và artifact]({run_url}).']
    if args.skill_sha:
        parts.append(f'Phiên bản skill: [`{args.skill_sha}`](https://github.com/TrdHuy/KiemTheMobile/commit/{args.skill_sha}).')
    summary = args.out / 'summary.md'
    if summary.is_file():
        body = summary.read_text(encoding='utf-8')
        if len(body.encode('utf-8')) < 48000:
            parts.append('<details>\n<summary>Bảng Target / Actual / Delta / Status</summary>\n\n'
                         + body.replace('\n## ', '\n### ') + '\n</details>')
        else:
            parts.append('Bảng đo đầy đủ nằm trong artifact của run.')
    else:
        parts.append('Run chưa tạo được bảng đo. Xem bước lỗi trong Actions.')

    overlays = sorted(args.out.rglob('*-overlay.png'))
    for overlay in overlays[:50]:
        relative = overlay.relative_to(args.out).as_posix()
        parts.append(f'![{overlay.stem}]({relative})')
    if len(overlays) > 50:
        parts.append('Các overlay còn lại nằm trong artifact của run.')

    args.out.mkdir(parents=True, exist_ok=True)
    draft = args.out / 'pr-comment.md'
    draft.write_text('\n\n'.join(parts) + '\n', encoding='utf-8')
    if not is_current():
        return 0
    command = ['gh', 'pr', 'comment', str(args.number), '-R', repo, '--body-file', str(draft)]
    for overlay in overlays[:50]:
        command.extend(('--attach', str(overlay)))
    subprocess.run(command, check=True)
    return 0


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument('command', choices=('route', 'measure', 'baseline', 'fixed', 'publish'))
    parser.add_argument('--repo')
    parser.add_argument('--number', type=int)
    parser.add_argument('--title')
    parser.add_argument('--sha', required=True)
    parser.add_argument('--skill-sha')
    for arg in ('plan', 'input', 'out', 'scratch', 'pipeline'):
        parser.add_argument(f'--{arg}', type=Path)
    args = parser.parse_args()
    try:
        if args.command == 'route':
            route_pr(args)
            return 0
        if args.command == 'fixed':
            return measure_fixed(args)
        if args.command == 'baseline':
            return measure_baseline(args)
        return publish(args) if args.command == 'publish' else measure(args)
    except (ValueError, OSError, TypeError, KeyError, subprocess.CalledProcessError) as error:
        report(args, f'**FAIL** · {error}\n')
        return 1


if __name__ == '__main__':
    sys.exit(main())
