"""Tóm tắt từ số đo thực tế. Đo tại T-pose."""

from collections import Counter
import re


def cell(value):
    if isinstance(value, float):
        return f"{value:.6g}"
    return re.sub(r"[|\r\n@<>\[\]`*_!\\]", " ", str(value))[:110]


def number(value, n=4):
    return f"{value:.{n}f}".replace(".", ",")


def expand(label, content):
    return [
        "",
        "<details><summary>" + label + "</summary>",
        "",
        *content,
        "",
        "</details>",
        "",
    ]


def span_text(key, s, tolerance):
    diff = number(abs(s["percent"]), 1)
    change = (
        ("dài hơn " if s["delta"] > 0 else "ngắn hơn ") + diff + "%"
        if s["delta"]
        else "bằng chuẩn"
    )
    a, b = s["start"], s["end"]
    if max(abs(a), abs(b)) <= tolerance:
        note = "Hai mốc nằm trong ngưỡng từng đầu."
    elif min(abs(a), abs(b)) <= tolerance:
        note = (
            "Chênh lệch tập trung ở mốc "
            + ("trái" if abs(a) > abs(b) else "phải")
            + " trên ảnh."
        )
    else:
        note = (
            "Hai mốc cùng dịch theo một hướng."
            if a * b > 0
            else "Hai mốc dịch ngược chiều."
        )
    if max(abs(a), abs(b), abs(s["delta"])) > tolerance:
        note += (
            " "
            + {
                "head": "Kiểm tra chóp mũi và gáy vì HEAD gồm cả một phần cổ. Chưa nên scale cả đầu.",
                "shoe": "Đối chiếu phom giày trước khi kết luận bàn chân lệch.",
                "hand": "Kiểm tra độ xòe ngón và đường cắt cổ tay.",
            }[key.split(".")[0]]
        )
    return f"{s['title']} · Khoảng đo {change}", note


def overview(data, image):
    preview = data.get("preview", {})
    target = cell(data["asset"])
    dst = target.removeprefix("armor")
    if dst == "00":
        dst = "PR"
    lines = [
        "### Tổng quan T-pose",
        "",
        f"**Trái · Armor00 chuẩn**　|　**Phải · {target} trên PR**",
        "",
        "Đường trắng là xương ở tư thế nghỉ, chấm đỏ là khớp. Màu trên mesh biểu thị nhóm xương chi phối từng vùng.",
        "",
        image("skeleton")
        if preview.get("rig")
        else "⚠️ Chưa dựng được ảnh rig. Xem log workflow.",
        "",
        "### Preview · FreeNormalStand · 8 hướng",
        "",
        "Mỗi hướng có 4 cột, đọc từ trái sang phải.",
        "",
        f"| 00 | {dst if dst != 'PR' else '00 PR'} | {dst} suit | 00 suit |",
        "|---|---|---|---|",
        f"| Armor00 chuẩn | {target} trên PR | 00 mặc giáp {dst} | {dst} mặc giáp 00 |",
        "",
        image("stand")
        if preview.get("gif")
        else "⚠️ Chưa dựng được GIF. Xem log workflow.",
        "",
        "GIF dùng texture và lớp Client để xem nhanh chuyển động. Chỉ kích thước và vị trí ráp được đánh giá ở T-pose.",
        "",
        "---",
        "",
    ]
    return lines


def summary(data, image):
    status = data["status"]
    errors = data["errors"]
    review = data.get("review")
    title = {"PASS": "🟢 PASS", "FAIL": "🔴 FAIL"}[status]
    if status == "PASS" and errors:
        title = "🟡 WARN"
    lines = [f"## {title} · {cell(data['asset'])} · {data['seconds']} s", ""]
    if review:
        focus = review["focus"]
        lim = review["limits"]
        zones = list(dict.fromkeys(item["title"].lower() for item in focus))
        if status == "PASS":
            lines += [
                "Kích thước cơ thể và vị trí ráp trong ngưỡng."
                + (
                    " **Cần xem thêm "
                    + ", ".join(zones)
                    + "** vì ảnh ghép có vùng lộ nền."
                    if zones
                    else ""
                ),
                "",
            ]
        lines += overview(data, image)
        if zones:
            lines.extend(
                [
                    "### Lộ nền khi ghép · " + ", ".join(zones),
                    "",
                    "Nhìn cột bên phải. Vùng hồng trong vòng tròn là nơi cả hai mẫu gốc đều che kín nhưng bản ghép lộ nền.",
                    "",
                    image("compare"),
                    "",
                    "Kiểm tra đường cắt trong `parts.json`. Ảnh chỉ dựng hai bộ phận đang ráp. Lớp khác có thể che khe trong game.",
                ]
            )
        else:
            lines.append(
                "Không có vùng cần khoanh ở góc ngang của cổ và cổ tay ở T-pose."
                if len(review["joints"]) == 5
                else "Thiếu đường ráp để minh họa đầy đủ. Xem chẩn đoán bên dưới."
            )
        lines += [
            "",
            "Trong các ảnh đo bên dưới, cam là mẫu đang kiểm tra, xanh là chuẩn Armor00. Đo ở T-pose. Thứ tự ghép là thân + đầu, thân + cánh tay hoặc cánh tay + bàn tay.",
            "",
        ]
        spans = review["spans"]
        if spans:
            lines += ["### Kích thước cơ thể", ""]
            for key, s in spans.items():
                label, note = span_text(key, s, lim["surface"])
                if key == "head":
                    lines.extend(["**" + label + "**. " + note, "", image(key), ""])
                else:
                    lines.extend(expand(label, [note, "", image(key)]))
        lines += ["### Vị trí ráp", ""]
        numbers = ["|Vùng|Chuẩn → mẫu (BU)|Chênh lệch|", "|---|---:|---:|"]
        for s in spans.values():
            numbers.append(
                f"|{s['title']}|{number(s['expected'])} → {number(s['actual'])}|{number(s['percent'], 1)}%|"
            )
        numbers += [
            "",
            f"Đầu và tay đo P1–P99, giày đo min–max theo Y. Ngưỡng thử {number(lim['surface'], 3)} BU.",
            "",
        ]
        for key, s in review["joints"].items():
            offset = max(abs(v) for v in s["delta"])
            label = (
                s["title"]
                + " · "
                + (
                    "Trung vị vượt ngưỡng"
                    if offset > lim["join"]
                    else "Trung vị trong ngưỡng"
                )
            )
            if s["title"].lower() in zones:
                label += " · Lộ nền"
            text = "Lệch X / Y / Z (BU) = " + " / ".join(number(v) for v in s["delta"])
            if not key.startswith("shoulder"):
                text += ". P95 hai chiều ghép (BU) = " + " / ".join(
                    number(v, 5) for v in s["p95"]
                )
            lines.extend(expand(label, [text, "", image("join-" + key)]))
        numbers += [
            f"Ngưỡng trung vị từng trục khi nghỉ {number(lim['join'], 3)} BU. P95 đo độ lệch hai đường ráp, mốc tham khảo {number(lim['swap_p95'], 3)} BU. Giá trị này không phải bề rộng khe. Script khoanh tối đa ba vùng lộ nền ở góc ngang từ 4 pixel liên thông."
        ]
        lines += expand("Số đo và ngưỡng", numbers)
    else:
        if data.get("preview"):
            lines += overview(data, image)
        lines += [
            "Phạm vi lần chạy · "
            + cell(data["scope"])
            + ". "
            + (
                "Xem lỗi bên dưới."
                if errors
                else "Không phát hiện lỗi trong phạm vi đã chạy."
            )
        ]
    if errors:
        groups = Counter((e["severity"], e["id"], e["file"]) for e in errors)
        details = []
        for (severity, code, file), count in groups.items():
            e = next(
                v
                for v in errors
                if (v["severity"], v["id"], v["file"]) == (severity, code, file)
            )
            details.append(
                f"- **{cell(severity)}** · `{cell(code)}` × {count} · `{cell(file)}` · {cell(e['region'])} · {cell(e['hint'])}"
            )
        details += [
            "",
            "Xem từng vùng và sai số trong diagnostics.yml.",
        ]
        lines += expand(
            f"Kiểm tra kỹ thuật và chẩn đoán · {len(errors)} phát hiện", details
        )
    return lines
