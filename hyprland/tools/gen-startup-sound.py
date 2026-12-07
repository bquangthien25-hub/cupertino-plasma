#!/usr/bin/env python3
# Sinh tiếng khởi động của Cupertino Plasma (âm thanh tự tổng hợp, không lấy từ đâu):
# chuỗi chuông C5–E5–G5–C6 rải nhẹ, âm sắc chuông (bội âm hơi lệch) + tiếng vang ngắn.
#   python3 tools/gen-startup-sound.py  →  sounds/startup.wav  (rồi ffmpeg → startup.oga)
import math, os, wave
from array import array

RATE = 48000
DUR = 3.2
N = int(RATE * DUR)
L = [0.0] * N
R = [0.0] * N

def bell(freq, start, amp, pan):
    gl, gr = math.cos(pan * math.pi / 2) * amp, math.sin(pan * math.pi / 2) * amp
    # (tỉ lệ tần số, biên độ, thời gian tắt) — bội âm hơi lệch cho chất chuông mềm
    parts = ((1.0, 1.0, 1.6), (2.0, 0.35, 0.9), (3.01, 0.12, 0.5), (4.2, 0.06, 0.3), (0.5, 0.18, 2.2))
    for i in range(int(start * RATE), N):
        tt = i / RATE - start
        v = 0.0
        for ratio, a, decay in parts:
            v += a * math.sin(2 * math.pi * freq * ratio * tt + 0.3 * ratio) * math.exp(-tt / decay)
        v *= min(1.0, tt / 0.012)
        L[i] += v * gl
        R[i] += v * gr

for f, st, a, p in ((523.25, 0.00, 0.9, 0.35), (659.25, 0.09, 0.8, 0.45), (783.99, 0.18, 0.75, 0.55), (1046.5, 0.30, 0.6, 0.65)):
    bell(f, st, a, p)

# vang: vài tiếng dội trễ, nhỏ dần, đổi kênh trái/phải
WL, WR = L[:], R[:]
for d, g in ((0.043, 0.30), (0.071, 0.24), (0.113, 0.18), (0.167, 0.12), (0.241, 0.08)):
    n = int(d * RATE)
    for i in range(n, N):
        WL[i] += R[i - n] * g
        WR[i] += L[i - n] * g

# tắt dần ở cuối, chuẩn hoá về -3 dBFS
for i in range(N):
    f = min(1.0, (DUR - i / RATE) / 0.6)
    WL[i] *= f; WR[i] *= f
peak = max(max(abs(x) for x in WL), max(abs(x) for x in WR))
k = (10 ** (-3 / 20)) / peak * 32767
pcm = array("h")
for i in range(N):
    pcm.append(int(WL[i] * k)); pcm.append(int(WR[i] * k))

dst = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "sounds", "startup.wav")
os.makedirs(os.path.dirname(dst), exist_ok=True)
with wave.open(dst, "wb") as w:
    w.setnchannels(2); w.setsampwidth(2); w.setframerate(RATE)
    w.writeframes(pcm.tobytes())
print(dst)
