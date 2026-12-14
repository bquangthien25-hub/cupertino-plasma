#!/usr/bin/env python3
"""Độ lệch múi giờ hiện tại (giây, so với UTC) cho Giờ thế giới của app Đồng hồ.

  tzoffsets.py Asia/Tokyo Europe/London …   →   {"Asia/Tokyo": 32400, "Europe/London": 0, "local": 25200}
Múi giờ sai thì bỏ qua. QML tự cộng độ lệch vào giờ UTC; gọi lại mỗi giờ (đổi giờ mùa hè).
"""
import json
import sys
from datetime import datetime, timezone
from zoneinfo import ZoneInfo

now = datetime.now(timezone.utc)
out = {"local": int(now.astimezone().utcoffset().total_seconds())}
for z in sys.argv[1:]:
    try:
        out[z] = int(now.astimezone(ZoneInfo(z)).utcoffset().total_seconds())
    except Exception:
        pass
json.dump(out, sys.stdout)
