#!/usr/bin/env python3
"""Lời bài hát cho widget Đang phát (components/NowPlayingWidget.qml), từ LRCLIB (lrclib.net:
miễn phí, không cần tài khoản). Chỉ gửi tên bài, ca sĩ, album và độ dài bài.

  lyrics.py "<ca sĩ>" "<tên bài>" "<album>" <giây>

In JSON: {"synced": [[giây, "dòng"], …], "plain": "…"}; không tìm thấy thì cả hai rỗng.
Kết quả (kể cả "không có") lưu ở ~/.cache/cupertino-plasma/lyrics/ để không hỏi lại.
"""
import hashlib
import json
import os
import re
import sys
import urllib.error
import urllib.parse
import urllib.request
from pathlib import Path

API = "https://lrclib.net/api"
UA = "cupertino-plasma lyrics widget"
CACHE = Path(os.environ.get("XDG_CACHE_HOME", Path.home() / ".cache")) / "cupertino-plasma/lyrics"
TAG = re.compile(r"\[(\d+):(\d+(?:\.\d+)?)\]")


OFFLINE = False   # có lần gọi API lỗi mạng → không lưu "không có lời"


def fetch(path, params):
    global OFFLINE
    url = f"{API}/{path}?{urllib.parse.urlencode(params)}"
    req = urllib.request.Request(url, headers={"User-Agent": UA})
    try:
        with urllib.request.urlopen(req, timeout=8) as r:
            return json.load(r)
    except urllib.error.HTTPError as e:
        if e.code != 404:
            OFFLINE = True
        return None
    except Exception:
        OFFLINE = True
        return None


def parse_synced(text):
    out = []
    for line in (text or "").splitlines():
        stamps = TAG.findall(line)
        words = TAG.sub("", line).strip()
        for m, s in stamps:
            out.append([round(int(m) * 60 + float(s), 2), words])
    out.sort(key=lambda x: x[0])
    return out


def clean(title):
    """bỏ phần thừa hay gặp ở tên bài trên YouTube: (Official Video), [MV], ft. …"""
    t = re.sub(r"\s*[\(\[][^)\]]*(official|video|mv|lyrics?|audio|visualizer|m/v)[^)\]]*[\)\]]", "", title, flags=re.I)
    return re.sub(r"\s+(ft\.?|feat\.?)\s.*$", "", t, flags=re.I).strip() or title


def main():
    if len(sys.argv) < 3:
        sys.exit(__doc__)
    artist, title = sys.argv[1].strip(), sys.argv[2].strip()
    album = sys.argv[3].strip() if len(sys.argv) > 3 else ""
    try:
        dur = round(float(sys.argv[4])) if len(sys.argv) > 4 else 0
    except ValueError:
        dur = 0
    if not title:
        print('{"synced":[],"plain":""}')
        return
    key = hashlib.sha1(f"{artist}\n{title}\n{album}\n{dur}".encode()).hexdigest()
    cached = CACHE / f"{key}.json"
    if cached.exists():
        sys.stdout.write(cached.read_text(encoding="utf-8"))
        return

    hit = None
    if artist and dur:
        hit = fetch("get", {"artist_name": artist, "track_name": title, "album_name": album, "duration": dur})
    if not hit or not (hit.get("syncedLyrics") or hit.get("plainLyrics")):
        found = fetch("search", {"q": f"{artist} {clean(title)}".strip()}) or []
        # ưu tiên bài có lời đồng bộ và độ dài gần nhất
        found = [f for f in found if f.get("syncedLyrics") or f.get("plainLyrics")]
        if dur:
            found.sort(key=lambda f: (not f.get("syncedLyrics"), abs((f.get("duration") or 0) - dur)))
        hit = found[0] if found and (not dur or abs((found[0].get("duration") or 0) - dur) <= 8) else None

    result = {"synced": parse_synced(hit.get("syncedLyrics")) if hit else [],
              "plain": (hit.get("plainLyrics") or "") if hit else ""}
    out = json.dumps(result, ensure_ascii=False)
    # lưu cả "không có lời" để khỏi hỏi lại mỗi lần đổi bài (trừ khi lỗi mạng)
    if hit is not None or not OFFLINE:
        CACHE.mkdir(parents=True, exist_ok=True)
        cached.write_text(out, encoding="utf-8")
    sys.stdout.write(out)


if __name__ == "__main__":
    main()
