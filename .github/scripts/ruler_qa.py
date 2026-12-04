"""Route Sketch PRs and measure their PNG blobs with the pinned Character Concept QA."""
import argparse
import base64
import json
import os
from pathlib import Path
import re
import subprocess
import sys

VIEWS = ('front', 'side', 'back')
INFRA = {'.github/workflows/ci.yml', '.github/scripts/ruler_qa.py', 'README.md'}
CONCEPT = re.compile(r'(CharacterActionSet/[A-Za-z0-9_-]+/[A-Za-z0-9_-]+/[A-Za-z0-9_-]+/concept)/[^/]+')
PNG_LIMIT = 1200 * 1200 * 5


def api(path, *flags):
    return json.loads(subprocess.check_output(['gh', 'api', path, *flags], text=True))


def route(title, files):
    paths = {path for row in files for field in ('filename', 'previous_filename')
             if (path := row.get(field))}
    if paths and paths <= INFRA and not title.startswith('[skill'):
        return 'infrastructure', []
    tag = re.match(r'^\[([^\]]+)\](?:\s|$)', title)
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
            raise ValueError('Ảnh phải là file PNG thường trong Git, dung lượng tối đa 7.200.000 byte.')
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


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument('command', choices=('route', 'measure'))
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
        return measure(args)
    except (ValueError, OSError, subprocess.CalledProcessError) as error:
        report(args, f'**FAIL** · {error}\n')
        return 1


if __name__ == '__main__':
    sys.exit(main())
