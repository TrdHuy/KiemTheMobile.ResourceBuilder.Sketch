"""Bật map mới: cho map đang chạy trong game dùng gói mới, đổi tên và tọa độ ở mọi chỗ còn ghi map cũ.

Khai báo nằm trong map.json, khóa "thay". Bỏ khóa đó thì lượt sau trả lại map cũ:
  ten   tên cũ trong game             cu    cỡ cũ [rộng, cao]
  goi   thư mục gói cũ trong map/     diem  {tên điểm trong diem-vao.json: tọa độ cũ của điểm tới đó}

Chỗ được đổi: index/map/<id>.json, index/previews.json, lưới của các map có cổng dẫn tới, và trong base/world.zip:
bảng maps, đường đi tự động (travel.json), mọi câu chữ có tên cũ. index/map/<id>.json có thêm khóa "layers" trỏ tới gói cây và hiệu ứng.
Từng giá trị cũ và mới được ghi vào map/<goi>/thay.json, giá trị cũ null là trước đó chưa có khóa.
Lượt sau hoàn tác theo sổ đó rồi mới đổi lại từ đầu, nên chạy bao nhiêu lần cũng ra một kết quả.

Terrain/sua-diem.json sửa mã cổng cho map không dựng từ Sketch, sổ là thay-<id>.json cạnh lưới của map đó, hoàn tác cùng cách.

Terrain/doi-ten.json đổi tên nhân vật trong câu chữ của base/world.zip. Danh sách NPC trong lưới của
mọi map cũng đổi theo (map dựng từ Sketch thì sửa server/npcs.xml). Đổi thẳng, không ghi sổ: bỏ khai báo thì tên mới vẫn còn,
muốn đổi lần nữa thì thêm luật từ tên đang có:
  file  các file trong world.zip được đổi     luat  [[biểu thức chính quy, tên mới], ...], áp dụng theo thứ tự

Terrain/doi-gia.json đổi giá gốc của vật phẩm trong items.json của base/world.zip, cũng đổi thẳng, không ghi sổ:
  ma, ten  món cần đổi, tên phải đúng     cu, moi  giá đang có và giá mới, gặp giá khác thì dừng
"""
from collections import Counter
import copy
import hashlib
import io
import json
import re
from pathlib import PurePosixPath
from zipfile import ZIP_DEFLATED, ZipFile

WORLD, CATALOG, PREVIEWS = "base/world.zip", "base/catalog.json", "index/previews.json"
CELL = 20
# Các kiểu ghi JSON đang có trên nhánh đích. Ghi lại đúng kiểu cũ thì phần không đổi giữ nguyên từng byte.
STYLES = [(kind, end) for end in ("", "\n") for ascii in (False, True) for kind in (
    {"ensure_ascii": ascii, "separators": (",", ":")}, {"ensure_ascii": ascii}, {"ensure_ascii": ascii, "indent": 1},
    {"ensure_ascii": ascii, "indent": 2}, {"ensure_ascii": ascii, "indent": 2, "sort_keys": True})]


def fail(text):
    raise SystemExit("Bật map: " + text)


def repack(data, changes):
    """Thay vài file trong ZIP. Các file còn lại chép nguyên khối đã nén, không nén lại."""
    out = io.BytesIO()
    with ZipFile(io.BytesIO(data)) as source, ZipFile(out, "w") as target:
        for info in source.infolist():
            row = copy.copy(info)
            if info.filename in changes:
                target.writestr(row, changes[info.filename], compresslevel=9 if info.compress_type == ZIP_DEFLATED else None)
                continue
            if info.flag_bits & 8:
                fail(f"{info.filename} trong ZIP không ghi sẵn dung lượng, chưa chép nguyên khối được")
            start = info.header_offset
            head = 30 + sum(int.from_bytes(data[start + at:start + at + 2], "little") for at in (26, 28))
            row.header_offset = target.start_dir
            target.fp.seek(target.start_dir)
            target.fp.write(data[start:start + head + info.compress_size])
            target.start_dir = target.fp.tell()
            target.filelist.append(row)
            target.NameToInfo[row.filename] = row
            target._didModify = True
    return out.getvalue()


class Docs:
    """Các file JSON trên nhánh đích, nằm riêng hoặc nằm trong ZIP, và sổ ghi từng giá trị đã đổi."""

    def __init__(self, read):
        self.read, self.raw, self.docs, self.edits = read, {}, {}, []

    def data(self, path):
        if path not in self.raw:
            self.raw[path] = self.read(path)
            if self.raw[path] is None:
                fail(f"nhánh đích không có {path}")
        return self.raw[path]

    def open(self, path, entry=None):
        if (path, entry) not in self.docs:
            data = self.data(path)
            if entry:
                with ZipFile(io.BytesIO(data)) as package:
                    data = package.read(entry)
            value = json.loads(data)
            style = next((s for s in STYLES if (json.dumps(value, **s[0]) + s[1]).encode() == data), None)
            if not style:
                fail(f"{path} {entry or ''} ghi theo kiểu JSON lạ, sửa vào sẽ đổi cả phần khác")
            self.docs[path, entry] = value, style, data
        return self.docs[path, entry][0]

    def put(self, path, entry, keys, new, old, log=True):
        """Đổi một giá trị. old là các giá trị được phép có ở đó. None là không có khóa: old có None thì được thêm, new là None thì gỡ."""
        place = self.open(path, entry)
        try:
            for key in keys[:-1]:
                place = place[key]
            now = place.get(keys[-1]) if None in old else place[keys[-1]]
        except (KeyError, IndexError):
            fail(f"{path} {entry or ''} không còn {'/'.join(map(str, keys))}")
        if now not in old:
            fail(f"{path} {entry or ''} {'/'.join(map(str, keys))} là {now!r}, chờ đợi {old[0]!r}")
        if new is None:
            place.pop(keys[-1], None)
        else:
            place[keys[-1]] = new
        if log and now != new:
            self.edits.append([path, entry, list(keys), now, new])

    def output(self):
        """{đường dẫn: byte} của những file có nội dung khác nhánh đích."""
        packs, files = {}, {}
        for path, entry in self.docs:
            data = self.dump(path, entry)
            if data and entry:
                packs.setdefault(path, {})[entry] = data
            elif data:
                files[path] = data
        files.update((path, repack(self.raw[path], changes)) for path, changes in packs.items())
        # Mã băm và dung lượng trong catalog.json, cùng cách tính với content_tree.py của ktmcli.
        world, row = files.get(WORLD) or self.data(WORLD), self.open(CATALOG)["packs"]["world"]
        row.update({k: hashlib.new(k, world).hexdigest() for k in ("sha256", "md5") if k in row}, size=len(world))
        table = self.dump(CATALOG)
        return {**files, CATALOG: table} if table else files

    def dump(self, path, entry=None):
        value, (kind, end), before = self.docs[path, entry]
        data = (json.dumps(value, **kind) + end).encode()
        return data if data != before else None


def strings(value, trail=()):
    """Mọi chuỗi trong JSON kèm đường đi tới nó."""
    if isinstance(value, (dict, list)):
        for key, item in value.items() if isinstance(value, dict) else enumerate(value):
            yield from strings(item, (*trail, key))
    elif isinstance(value, str):
        yield trail, value


def members(data):
    with ZipFile(io.BytesIO(data)) as package:
        return {name: package.read(name) for name in package.namelist() if name.endswith(".json")}


def turn_on(docs, key, info, row, pack, spots, grids):
    """Đổi map `key` sang gói mới. pack là lưới mới, spots là diem-vao.json, grids là {mã map: gói lưới} của nhánh đích."""
    old, name, code = info["thay"], row["name"], int(key)
    area = f"index/map/{key}.json"
    before = copy.deepcopy(docs.open(area))
    folder = f"map/{old['goi']}/"
    if before["map"] != code or not all(before[k].startswith(folder) for k in ("grid", "images")):
        fail(f"{area} không trỏ tới gói cũ {folder}")
    if row["images"].startswith(folder):
        fail(f"gói mới trùng thư mục gói cũ {folder}")
    preview = docs.open(PREVIEWS).get(key, "")
    if not preview.startswith(folder):
        fail(f"{PREVIEWS} mục {key} là {preview!r}, không thuộc gói cũ {folder}")
    row["replaces"] = {"name": old["ten"], "grid": before["grid"], "images": before["images"], "preview": preview}

    # Điểm cũ và mới đi theo cặp: cùng thứ tự, cùng mã. Lệch là dữ liệu map mới không phải của map này.
    was, now = docs.open(before["grid"], "points.json"), json.loads(members(pack)["points.json"])
    same = {"npc": lambda p: p[:2], "portal": lambda p: (p[0], *p[4:])}
    moves = {}
    for kind, sign in same.items():
        if list(map(sign, was[kind])) != list(map(sign, now[kind])):
            fail(f"map {key}: {kind} của gói mới khác gói cũ về số lượng, mã, tên hoặc đích đến")
        for a, b in zip(was[kind], now[kind]):
            if moves.setdefault(tuple(a[2:4]), b[2:4]) != b[2:4]:
                fail(f"map {key}: hai điểm cũ cùng nằm ở {a[2:4]}")
    with ZipFile(io.BytesIO(pack)) as package:
        land = package.read("land.bin")

    def landing(point):
        x, y = (n // CELL for n in point)
        if not (0 <= x < row["side"] and 0 <= y < row["side"] and land[x * row["side"] + y]):
            fail(f"điểm tới {point} nằm ở ô không đi được của map mới")
        for gate in now["portal"]:
            if (gate[2] - point[0]) ** 2 + (gate[3] - point[1]) ** 2 <= gate[8] ** 2:
                fail(f"điểm tới {point} nằm trong cổng {gate[1]}, nhân vật sẽ bị hút ngược lại")
        return list(point)

    for field in ("bounds", "grid", "images", "side", "layers"):
        docs.put(area, None, [field], row[field], [before.get(field)])
    docs.put(PREVIEWS, None, [key], row["preview"], [preview])
    width, height = old["cu"]
    for field, new, past in (("Name", name, old["ten"]), ("Width", row["width"], width), ("Height", row["height"], height),
                             ("PartWidth", row["part"], row["part"]), ("PartHeight", row["part"], row["part"]),
                             ("HorizontalCount", row["columns"], -(-width // row["part"])),
                             ("VerticalCount", row["rows"], -(-height // row["part"]))):
        docs.put(WORLD, "tables.json", ["maps", key, field], new, [past])

    # Cổng của map khác dẫn tới map này.
    gates = {}
    for source, grid in grids.items():
        if source == key:
            continue
        for i, gate in enumerate(docs.open(grid, "points.json")["portal"]):
            if gate[4] != code:
                continue
            if source not in spots["tu_map"]:
                fail(f"map {source} có cổng tới map {key} mà diem-vao.json không ghi trong tu_map")
            new = landing(spots["tu_map"][source])
            gates[int(source), gate[6], gate[7]] = new
            docs.put(grid, "points.json", ["portal", i, 1], gate[1].replace(old["ten"], name), [gate[1]])
            for at, value in zip((6, 7), new):
                docs.put(grid, "points.json", ["portal", i, at], value, [gate[at]])
    if {str(source) for source, *_ in gates} != set(spots["tu_map"]):
        fail(f"tu_map ghi {sorted(spots['tu_map'])}, cổng tới map {key} có ở {sorted(str(g[0]) for g in gates)}")

    # Đường đi tự động: [từ map, tới map, x đi, y đi, x tới, y tới, trọng số]. x đi là -1 khi dùng vật phẩm.
    arrivals = {tuple(point): landing(spots[spot]) for spot, point in old["diem"].items()}
    travel = docs.open(WORLD, "travel.json")
    for trail, rows in [(["common"], travel["common"]), *((["sets", i], rows) for i, rows in enumerate(travel["sets"]))]:
        for i, edge in enumerate(rows):
            for mine, at, find in ((edge[0], 2, lambda p: moves.get(p)),
                                   (edge[1], 4, lambda p: gates.get((edge[0], *p)) or arrivals.get(p))):
                point = tuple(edge[at:at + 2])
                if mine != code or point == (-1, -1):
                    continue
                new = find(point)
                if not new:
                    fail(f"travel.json có đường {edge} ghi điểm {point} của map {key} mà không biết điểm mới")
                for k in (0, 1):
                    docs.put(WORLD, "travel.json", [*trail, i, at + k], new[k], [point[k]])

    needles = [old["ten"].encode(), json.dumps(old["ten"])[1:-1].encode()]
    for entry, data in members(docs.data(WORLD)).items():
        # File đã mở có thể vừa được trả lại tên cũ khi hoàn tác.
        if (WORLD, entry) in docs.docs or any(needle in data for needle in needles):
            for trail, text in list(strings(docs.open(WORLD, entry))):
                if old["ten"] in text:
                    docs.put(WORLD, entry, trail, text.replace(old["ten"], name), [text])


def fix_gate(docs, grid, fix):
    """Đổi mã một cổng. Nguồn xuất gói đã ghi mã mới thì không còn gì để đổi."""
    codes = fix["ma_cu"], fix["ma_moi"]
    found = [i for i, gate in enumerate(docs.open(grid, "points.json")["portal"]) if gate[4] == fix["toi"] and gate[5] in codes]
    if len(found) != 1:
        fail(f"sua-diem.json: map {fix['map']} có {len(found)} cổng tới map {fix['toi']} mang mã {codes[0]} hoặc {codes[1]}, cần đúng một")
    for at in (0, 5):  # Code và Key trong teleports.xml
        docs.put(grid, "points.json", ["portal", found[0], at], codes[1], codes)


def rename(docs, names, past):
    """Đổi tên nhân vật trong câu chữ, và trong sổ đổi map để hoàn tác vẫn khớp. Tên đã đổi từ trước thì bỏ qua. Trả về số câu vừa đổi.

    Luật không khớp câu nào mà tên mới cũng chưa có là khai sai, dừng để người khai xem lại.
    """
    used, texts, total = Counter(), [], 0

    def fresh(text):
        for rule, name in names["luat"]:
            text, count = re.subn(rule, name, text)
            used[rule] += count
        return text

    for entry in names["file"]:
        for trail, text in list(strings(docs.open(WORLD, entry))):
            new = fresh(text)
            texts.append(new)
            if new != text:
                docs.put(WORLD, entry, trail, new, [text], log=False)
                total += 1
    idle = [rule for rule, name in names["luat"] if not used[rule] and not any(name in text for text in texts)]
    if idle:
        fail(f"doi-ten.json: không có câu nào khớp {idle}")
    for edit in (edit for book in past for edit in book["edits"]):
        if edit[0] == WORLD and edit[1] in names["file"]:
            edit[3:] = [fresh(value) if isinstance(value, str) else value for value in edit[3:]]
    return total


def reprice(docs, rows):
    """Đổi giá gốc trong items.json. Trả về số món vừa đổi, món đã mang giá mới thì bỏ qua."""
    items, total = docs.open(WORLD, "items.json") if rows else {}, 0
    for row in rows:
        key = str(row["ma"])
        if items.get(key, {}).get("Name") != row["ten"]:
            fail(f"doi-gia.json: items.json không có món {key} tên {row['ten']!r}")
        total += items[key]["Price"] != row["moi"]
        docs.put(WORLD, "items.json", [key, "Price"], row["moi"], [row["cu"], row["moi"]], log=False)
    return total


def rename_points(docs, names, grids):
    """Đổi tên trong danh sách NPC của bảng Bản Đồ, nằm ở points.json của từng lưới. Trả về số tên vừa đổi."""
    total = 0
    for grid in sorted(set(grids)):
        for i, npc in enumerate(docs.open(grid, "points.json")["npc"]):
            new = npc[1]
            for rule, name in names["luat"]:
                new = re.sub(rule, name, new)
            if new != npc[1]:
                docs.put(grid, "points.json", ["npc", i, 1], new, [npc[1]], log=False)
                total += 1
    return total


def swap(tree, load, read, maps, index, packs, fixes=(), names=None, prices=()):
    """({file cần đổi so với nhánh đích: byte, None là xóa}, {mã map: các chỗ đã đổi}).

    maps là {mã map: (map.json, diem-vao.json)}, fixes là các dòng "cong" trong sua-diem.json,
    names là doi-ten.json, prices là các dòng "gia" trong doi-gia.json.
    """
    ledgers = [p for p in tree if PurePosixPath(p).match("map/*/thay*.json")]
    wanted = {key: value for key, value in maps.items() if "thay" in value[0]}
    if not ledgers and not wanted and not fixes and not names and not prices:
        return {}, {}
    load([PREVIEWS, WORLD, CATALOG, *ledgers, *(p for p in tree if PurePosixPath(p).match("index/map/*.json"))])
    areas = {PurePosixPath(p).stem: json.loads(read(p)) for p in tree if PurePosixPath(p).match("index/map/*.json")}
    past = [json.loads(read(path)) for path in ledgers]
    load({area["grid"] for area in areas.values()} | {edit[0] for book in past for edit in book["edits"]})
    docs = Docs(read)
    renamed = rename(docs, names, past) if names else 0
    priced = reprice(docs, prices)
    for book in past:
        for path, entry, keys, old, new in reversed(book["edits"]):
            # Gói vừa được xuất lại từ nguồn thì đã mang giá trị cũ sẵn.
            docs.put(path, entry, keys, old, [new, old], log=False)
    grids = {key: docs.open(f"index/map/{key}.json")["grid"] for key in areas}
    load(grids.values())  # hoàn tác xong mới biết lưới của map cũ
    labels = rename_points(docs, names, set(grids.values()) - packs.keys()) if names else 0
    books, done = dict.fromkeys(ledgers), {"doi-ten": (renamed, labels)} if renamed or labels else {}
    if priced:
        done["doi-gia"] = priced

    def book(key, path):
        lines = ",\n".join(json.dumps(edit, ensure_ascii=False) for edit in done[key])
        books[path] = f'{{"schema":1,"map":{key},"edits":[\n{lines}\n]}}\n'.encode()

    for key, (info, spots) in wanted.items():
        if key not in areas:
            fail(f"nhánh đích không có index/map/{key}.json để thay")
        docs.edits = done[key] = []
        turn_on(docs, key, info, index[key], packs[index[key]["grid"]], spots, grids)
        book(key, f"map/{info['goi']}/thay.json")
    for key in dict.fromkeys(str(fix["map"]) for fix in fixes):
        if key not in grids or key in wanted:
            fail(f"sua-diem.json: map {key} không có trên nhánh đích hoặc dựng từ Sketch, khi đó sửa thẳng server/teleports.xml")
        docs.edits = edits = []
        for fix in fixes:
            if str(fix["map"]) == key:
                fix_gate(docs, grids[key], fix)
        if edits:
            done[key] = edits
            book(key, str(PurePosixPath(grids[key]).with_name(f"thay-{key}.json")))
    for key in areas:
        grid = docs.open(f"index/map/{key}.json")["grid"]
        gates = json.loads(members(packs[grid])["points.json"]) if grid in packs else docs.open(grid, "points.json")
        for code, count in Counter(gate[5] for gate in gates["portal"]).items():
            if count > 1:  # không dừng, để bỏ được khai báo khi nguồn vẫn còn trùng
                print(f"::warning::Map {key} có {count} cổng cùng mã {code}, server chỉ nhận một. Khai mã mới trong Terrain/sua-diem.json.")
    return {**docs.output(), **books}, done
