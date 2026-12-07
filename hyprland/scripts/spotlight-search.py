#!/usr/bin/python3 -I
# Spotlight: tìm tệp theo tên và NỘI DUNG qua chỉ mục LocalSearch (của GNOME, có sẵn trên Fedora).
#   spotlight-search.py files "từ khoá"   → JSON [{ path, name, dir, mime, snippet, content }]
#   spotlight-search.py rates             → làm mới tỷ giá ~/.cache/cupertino-plasma/rates.json
#                                            (open.er-api.com, gốc USD; chỉ tải lại khi cũ hơn 12 giờ)
# Không có LocalSearch → tìm tên tệp bằng plocate trong thư mục nhà.
import json
import os
import re
import subprocess
import sys
import time
import urllib.request
from urllib.parse import unquote, urlparse

HOME = os.path.expanduser("~")
# Thư mục rác của công cụ lập trình: hàng nghìn tệp trùng tên, không ai tìm trong Spotlight
SKIP = re.compile(r"/(node_modules|\.git|\.cache|\.local/share/Trash|__pycache__|\.venv|venv|target|build|dist|"
                  r"\.npm|\.cargo|\.rustup|\.var/app|site-packages|\.gradle|\.m2)/")
LIMIT = 5


def esc(s):
    """Chuỗi an toàn trong literal SPARQL."""
    return s.replace("\\", "\\\\").replace('"', '\\"').replace("\n", " ")


def fts_term(q):
    # từng từ thành tiền tố: "bao cao" → "bao* cao*"; bỏ ký tự cú pháp FTS
    words = [re.sub(r'[^\w\-.]', "", w) for w in q.split()]
    return " ".join(w + "*" for w in words if w)


def tracker(q):
    import gi
    gi.require_version("Tsparql", "3.0")
    from gi.repository import Tsparql
    conn = Tsparql.SparqlConnection.bus_new("org.freedesktop.LocalSearch3", None, None)
    out, seen = [], set()

    def add(url, mime, snippet, content):
        path = unquote(urlparse(url).path)
        if not path.startswith(HOME) or SKIP.search(path) or path in seen or not os.path.exists(path):
            return
        seen.add(path)
        out.append({"path": path, "name": os.path.basename(path),
                    "dir": os.path.dirname(path).replace(HOME, "~", 1), "mime": mime or "",
                    "snippet": (snippet or "").replace("\n", " ").strip(), "content": content})

    # 1) tên tệp chứa từ khoá (ưu tiên tên bắt đầu bằng từ khoá, tệp mới sửa gần đây)
    ql = esc(q.lower())
    cur = conn.query(f'''
        SELECT ?url ?mime WHERE {{
          ?f a nfo:FileDataObject ; nie:url ?url ; nfo:fileName ?n ; nfo:fileLastModified ?m .
          OPTIONAL {{ ?ie nie:isStoredAs ?f ; nie:mimeType ?mime }}
          FILTER (CONTAINS(LCASE(?n), "{ql}"))
        }} ORDER BY DESC(STRSTARTS(LCASE(?n), "{ql}")) DESC(?m) LIMIT 60''', None)
    while cur.next(None) and len(out) < LIMIT:
        add(cur.get_string(0)[0], cur.get_string(1)[0], "", False)
    # 2) nội dung tài liệu
    term = fts_term(q)
    if term and len(out) < LIMIT:
        cur = conn.query(f'''
            SELECT ?url ?mime fts:snippet(?r, "", "", "…", 8) WHERE {{
              ?r fts:match "{esc(term)}" ; nie:isStoredAs ?f .
              ?f nie:url ?url .
              OPTIONAL {{ ?r nie:mimeType ?mime }}
            }} ORDER BY DESC(fts:rank(?r)) LIMIT 60''', None)
        while cur.next(None) and len(out) < LIMIT:
            add(cur.get_string(0)[0], cur.get_string(1)[0], cur.get_string(2)[0], True)
    return out


def plocate(q):
    try:
        r = subprocess.run(["plocate", "-i", "-l", "200", "--", q], capture_output=True, text=True, timeout=3)
    except (OSError, subprocess.TimeoutExpired):
        return []
    out = []
    for p in r.stdout.splitlines():
        if p.startswith(HOME) and not SKIP.search(p + "/") and q.lower() in os.path.basename(p).lower():
            out.append({"path": p, "name": os.path.basename(p), "dir": os.path.dirname(p).replace(HOME, "~", 1),
                        "mime": "", "snippet": "", "content": False})
            if len(out) >= LIMIT:
                break
    return out


def rates():
    path = os.path.join(HOME, ".cache/cupertino-plasma/rates.json")
    try:
        if time.time() - os.path.getmtime(path) < 12 * 3600:
            return 0
    except OSError:
        pass
    try:
        with urllib.request.urlopen("https://open.er-api.com/v6/latest/USD", timeout=8) as r:
            data = json.load(r)
        if data.get("result") != "success" or "rates" not in data:
            return 1
        os.makedirs(os.path.dirname(path), exist_ok=True)
        tmp = path + ".tmp"
        with open(tmp, "w") as f:
            json.dump({"updated": data.get("time_last_update_unix", int(time.time())), "rates": data["rates"]}, f)
        os.replace(tmp, path)
        return 0
    except (OSError, ValueError):
        return 1


cmd = sys.argv[1] if len(sys.argv) > 1 else ""
if cmd == "files" and len(sys.argv) > 2:
    q = sys.argv[2].strip()
    res = []
    if len(q) >= 2:
        try:
            res = tracker(q)
        except Exception:   # LocalSearch không chạy / chưa cài
            res = plocate(q)
    print(json.dumps(res, ensure_ascii=False))
elif cmd == "rates":
    sys.exit(rates())
else:
    sys.stderr.write("dùng: spotlight-search.py files QUERY | rates\n")
    sys.exit(2)
