#!/usr/bin/env python3
"""Giá cho widget Chứng khoán (components/StocksWidget.qml), từ API biểu đồ công khai của Yahoo Finance.

  stocks.py AAPL MSFT ^GSPC BTC-USD

In JSON: [{"sym", "name", "price", "change", "pct", "cur", "spark": [giá trong ngày…]}].
Mã lỗi / không có thì bỏ qua. Lưu đệm 5 phút ở ~/.cache/cupertino-plasma/stocks.json.
"""
import json
import os
import sys
import time
import urllib.parse
import urllib.request
from pathlib import Path

CACHE = Path(os.environ.get("XDG_CACHE_HOME", Path.home() / ".cache")) / "cupertino-plasma/stocks.json"
TTL = 300


def quote(sym):
    url = ("https://query1.finance.yahoo.com/v8/finance/chart/" + urllib.parse.quote(sym)
           + "?range=1d&interval=15m")
    req = urllib.request.Request(url, headers={"User-Agent": "Mozilla/5.0"})
    with urllib.request.urlopen(req, timeout=8) as r:
        res = json.load(r)["chart"]["result"][0]
    meta = res["meta"]
    price = meta.get("regularMarketPrice")
    prev = meta.get("chartPreviousClose") or meta.get("previousClose")
    closes = [c for c in (res.get("indicators", {}).get("quote", [{}])[0].get("close") or []) if c is not None]
    if price is None or not prev:
        return None
    return {"sym": sym, "name": meta.get("shortName") or meta.get("symbol") or sym,
            "price": price, "change": price - prev, "pct": (price - prev) / prev * 100,
            "cur": meta.get("currency") or "", "spark": [round(c, 4) for c in closes][-40:]}


def main():
    syms = [s.strip().upper() for s in sys.argv[1:] if s.strip()][:8]
    try:
        cached = json.loads(CACHE.read_text())
    except (OSError, ValueError):
        cached = {}
    out, now, changed = [], time.time(), False
    for s in syms:
        c = cached.get(s)
        if c and now - c.get("t", 0) < TTL:
            out.append(c["q"])
            continue
        try:
            q = quote(s)
        except Exception:
            q = c["q"] if c else None   # mất mạng: dùng giá cũ nếu có
        if q:
            out.append(q)
            cached[s] = {"t": now, "q": q}
            changed = True
    if changed:
        CACHE.parent.mkdir(parents=True, exist_ok=True)
        CACHE.write_text(json.dumps(cached))
    json.dump(out, sys.stdout, ensure_ascii=False)


if __name__ == "__main__":
    main()
