"""Chọn con thú và động tác cần kiểm theo file mà PR đã sửa. In các dòng tên=JSON cho GITHUB_OUTPUT."""
import json
import re
import subprocess
import sys
from pathlib import Path

ROOT = Path("CharacterActionSet/Rider")
MODEL = {"model.yml", "rig.yml", "parts.json", "bundle-groups.json"}


def horses(root):
    return sorted(p.name for p in (root / ROOT / "Horse").glob("horse*") if re.fullmatch("horse[0-9]+", p.name))


def species(root, horse):
    path = root / ROOT / "Horse" / horse / "model.yml"
    found = re.search(r"^species: ([a-z]+)$", path.read_text(), re.M) if path.is_file() else None
    return found and found[1]


def plan(root, changed):
    """(con cần CI1, con cần kiểm model, {con: động tác cần dựng})."""
    actions = list(json.loads((root / ROOT / "Baseline3D/actions.json").read_text())["actions"])
    concept, rig, build = set(), set(), {}
    for line in changed:
        path = Path(line)
        if not path.is_relative_to(ROOT):
            continue
        part = path.relative_to(ROOT).parts
        if part[0] == "Horse" and len(part) > 3 and part[2] == "concept":
            concept.add(part[1])
        elif part[0] == "Horse" and len(part) == 3 and part[2] in MODEL:
            rig.add(part[1])
            build.setdefault(part[1], set()).update(actions)
        elif part[0] == "Horse" and len(part) == 4 and part[2] == "actions":
            build.setdefault(part[1], set()).add(part[3].split(".")[0])
        elif part[0] == "Baseline3D" and len(part) > 2:
            # Đổi bộ xương của loài thì dựng lại mọi con cùng loài, đổi một động tác mẫu thì chỉ dựng động tác đó.
            whole = part[2] == "skeleton.yml"
            for horse in horses(root):
                if species(root, horse) == part[1]:
                    build.setdefault(horse, set()).update(actions if whole else [part[-1].split(".")[0]])
                    if whole:
                        rig.add(horse)
    ready = set(horses(root))
    done = {h: [a for a in actions if a in names] for h, names in build.items() if h in ready and species(root, h)}
    return sorted(concept & ready), sorted(h for h in rig if h in done), done


def main():
    root = Path(sys.argv[1])
    changed = subprocess.check_output(["git", "-C", root, "diff", "--name-only", sys.argv[2] + "...HEAD"], text=True).splitlines()
    concept, rig, build = plan(root, changed)
    jobs = [dict(horse=h, action=a) for h, names in build.items() for a in names]
    if len(jobs) > 256:
        raise SystemExit(f"{len(jobs)} bản dựng vượt giới hạn 256 của một lượt. Hãy chia nhỏ PR.")
    for name, value in (("concept", concept), ("rig", rig), ("build", jobs)):
        print(f"{name}={json.dumps(value)}")


if __name__ == "__main__":
    main()
