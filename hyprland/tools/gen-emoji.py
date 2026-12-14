#!/usr/bin/env python3
"""Sinh quickshell/assets/emoji.json cho bảng Emoji (Super+.).

Nguồn (giấy phép Unicode, dùng tự do):
  emoji-test.txt   https://unicode.org/Public/emoji/latest/emoji-test.txt  (thứ tự + nhóm)
  CLDR annotations /usr/share/unicode/cldr/common/annotations{,Derived}/{en,vi}.xml
                   (gói cldr-emoji-annotation: tên và từ khoá tiếng Anh, tiếng Việt)

Chạy:  tools/gen-emoji.py emoji-test.txt [phiên-bản-tối-đa]
Mặc định bỏ emoji mới hơn 17.0 (font Noto Color Emoji của Fedora chưa có thì hiện ô trống)
và bỏ biến thể màu da (bảng chọn hiện bản gốc, như macOS).
"""
import json
import unicodedata
import re
import sys
import xml.etree.ElementTree as ET
from pathlib import Path

CLDR = Path("/usr/share/unicode/cldr/common")
OUT = Path(__file__).resolve().parent.parent / "quickshell/assets/emoji.json"
SKIN = {chr(c) for c in range(0x1F3FB, 0x1F400)}
GROUP_VI = {
    "Smileys & Emotion": "Mặt cười & cảm xúc",
    "People & Body": "Người & cơ thể",
    "Animals & Nature": "Động vật & thiên nhiên",
    "Food & Drink": "Đồ ăn & thức uống",
    "Travel & Places": "Du lịch & địa điểm",
    "Activities": "Hoạt động",
    "Objects": "Đồ vật",
    "Symbols": "Biểu tượng",
    "Flags": "Cờ",
}


def unaccent(t):
    """bỏ dấu tiếng Việt: gõ 'cuoi' vẫn ra 'cười'"""
    t = unicodedata.normalize("NFD", t.replace("đ", "d").replace("Đ", "D"))
    return "".join(c for c in t if unicodedata.category(c) != "Mn")


def annotations(lang):
    names, words = {}, {}
    for sub in ("annotations", "annotationsDerived"):
        f = CLDR / sub / f"{lang}.xml"
        if not f.exists():
            continue
        for a in ET.parse(f).getroot().iter("annotation"):
            cp = a.get("cp", "").replace("\ufe0f", "")
            text = (a.text or "").strip()
            if not cp or not text or text == "↑↑↑":
                continue
            if a.get("type") == "tts":
                names.setdefault(cp, text)
            else:
                words.setdefault(cp, text.replace(" | ", " "))
    return names, words


def main():
    src = Path(sys.argv[1])
    vmax = float(sys.argv[2]) if len(sys.argv) > 2 else 17.0
    en_n, en_w = annotations("en")
    vi_n, vi_w = annotations("vi")
    groups, cur = [], None
    line_re = re.compile(r"^([0-9A-F ]+?)\s*;\s*fully-qualified\s*#\s*(\S+)\s+E(\d+\.\d+)\s+(.*)$")
    for line in src.read_text(encoding="utf-8").splitlines():
        if line.startswith("# group:"):
            name = line.split(":", 1)[1].strip()
            cur = None if name == "Component" else {"en": name, "vi": GROUP_VI.get(name, name), "items": []}
            if cur:
                groups.append(cur)
            continue
        m = line_re.match(line)
        if not m or cur is None:
            continue
        _, ch, ver, en_name = m.groups()
        if float(ver) > vmax or SKIN & set(ch):
            continue
        k = ch.replace("\ufe0f", "")
        name_en = en_n.get(k, en_name)
        name_vi = vi_n.get(k, "")
        words = " ".join(filter(None, [name_en, en_w.get(k, ""), name_vi, vi_w.get(k, "")])).lower().split()
        words += [unaccent(w) for w in words]
        search = " ".join(dict.fromkeys(words))   # bỏ từ trùng, giữ thứ tự
        cur["items"].append([ch, name_en, name_vi, search])
    OUT.write_text(json.dumps(groups, ensure_ascii=False, separators=(",", ":")) + "\n", encoding="utf-8")
    print(f"{OUT}: {sum(len(g['items']) for g in groups)} emoji, {len(groups)} nhóm")


if __name__ == "__main__":
    main()
