#!/usr/bin/python3 -I
# Đổi mật khẩu cho Cài đặt → Người dùng & Nhóm (thay cửa sổ kitty chạy passwd).
# Đọc 2 dòng từ stdin: mật khẩu hiện tại, mật khẩu mới — KHÔNG qua tham số dòng lệnh (lộ trong ps),
# không ghi ra đâu. Chạy passwd trong pseudo-terminal (passwd chỉ đọc mật khẩu từ tty) rồi trả lời
# các câu hỏi của PAM. In JSON: { "ok": bool, "message": "<thông báo của passwd/PAM>" }.
import json
import os
import pty
import re
import select
import sys
import time

PASSWD = os.environ.get("CUPERTINO_PASSWD_CMD", "passwd")   # đổi được chỉ để kiểm thử


def main():
    old = sys.stdin.readline().rstrip("\n")
    new = sys.stdin.readline().rstrip("\n")
    if not new:
        return False, "empty"

    pid, fd = pty.fork()
    if pid == 0:
        os.environ["LC_ALL"] = "C"   # câu hỏi tiếng Anh để nhận dạng
        os.execvp(PASSWD, [PASSWD])

    buf, log = "", ""
    sent_old = sent_new = sent_retype = False
    deadline = time.time() + 30
    while time.time() < deadline:
        r, _, _ = select.select([fd], [], [], 0.5)
        if not r:
            continue
        try:
            chunk = os.read(fd, 1024).decode(errors="replace")
        except OSError:
            break                     # passwd đã thoát
        if not chunk:
            break
        buf += chunk
        log += chunk
        low = buf.lower()
        if re.search(r"(current|old).*password.*:\s*$", low):
            if sent_old:              # hỏi lại mật khẩu cũ = sai
                break
            os.write(fd, (old + "\n").encode()); sent_old = True; buf = ""
        elif re.search(r"retype.*password.*:\s*$|again.*:\s*$", low):
            os.write(fd, (new + "\n").encode()); sent_retype = True; buf = ""
        elif re.search(r"new.*password.*:\s*$", low):
            if sent_new:              # PAM từ chối mật khẩu mới (quá yếu…) rồi hỏi lại
                break
            os.write(fd, (new + "\n").encode()); sent_new = True; buf = ""

    try:
        os.kill(pid, 15)
    except ProcessLookupError:
        pass
    _, status = os.waitpid(pid, 0)
    ok = os.WIFEXITED(status) and os.WEXITSTATUS(status) == 0 and sent_retype
    # thông báo cuối có nghĩa (bỏ các dòng câu hỏi)
    lines = [l.strip() for l in log.replace("\r", "").split("\n")
             if l.strip() and not re.search(r"password.*:\s*$|^changing password", l.strip(), re.I)]
    bad = [l for l in lines if re.search(r"bad password|failure|error|incorrect|denied|fail", l, re.I)]
    msg = (bad or lines or [""])[-1]
    msg = re.sub(r"^(passwd:|BAD PASSWORD:)\s*", "", msg, flags=re.I)
    return ok, msg


ok, msg = main()
print(json.dumps({"ok": ok, "message": msg}))
sys.exit(0 if ok else 1)
