#!/usr/bin/env python3
# greetd giả để chạy thử màn hình đăng nhập ngay trong phiên đang dùng (scripts/greeter.sh test).
# Nói đúng giao thức IPC của greetd (greetd-ipc(7)): mỗi gói = độ dài u32 (thứ tự byte của máy) + JSON.
# Mật khẩu đúng là "test"; "start_session" chỉ in lệnh ra — không đăng nhập thật.
#   fake-greetd.py <đường-dẫn-socket>
import json, os, socket, struct, sys

path = sys.argv[1]
try:
    os.unlink(path)
except FileNotFoundError:
    pass
srv = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
srv.bind(path)
srv.listen(4)
print(f"fake-greetd: {path}", flush=True)


def recv(c):
    head = c.recv(4, socket.MSG_WAITALL)
    if len(head) < 4:
        return None
    (n,) = struct.unpack("=I", head)
    return json.loads(c.recv(n, socket.MSG_WAITALL))


def send(c, obj):
    data = json.dumps(obj).encode()
    c.sendall(struct.pack("=I", len(data)) + data)


while True:
    conn, _ = srv.accept()
    user = None
    while (req := recv(conn)) is not None:
        t = req.get("type")
        print("fake-greetd ←", json.dumps(req if t != "post_auth_message_response" else {"type": t, "response": "•••"}, ensure_ascii=False), flush=True)
        if t == "create_session":
            user = req.get("username")
            send(conn, {"type": "auth_message", "auth_message_type": "secret", "auth_message": "Password: "})
        elif t == "post_auth_message_response":
            if req.get("response") == "test":
                send(conn, {"type": "success"})
            else:
                user = None
                send(conn, {"type": "error", "error_type": "auth_error", "description": "pam_authenticate: AUTH_ERR"})
        elif t == "start_session":
            print(f"fake-greetd: ĐĂNG NHẬP {user}: {req.get('cmd')} env={req.get('env')}", flush=True)
            send(conn, {"type": "success"})
        elif t == "cancel_session":
            user = None
            send(conn, {"type": "success"})
        else:
            send(conn, {"type": "error", "error_type": "error", "description": f"unknown request {t}"})
    conn.close()
