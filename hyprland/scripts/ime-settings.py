#!/usr/bin/python3 -I
# Bộ gõ tiếng Việt cho Cài đặt → Bàn phím (thay fcitx5-configtool): đọc / ghi cấu hình fcitx5
# qua D-Bus (org.fcitx.Fcitx.Controller1 — cùng API công cụ cấu hình của fcitx5 dùng).
#
#   ime-settings.py get                    JSON: { running, engine, engines, unikey: {...}, trigger, share }
#   ime-settings.py unikey KEY VALUE       vd. unikey InputMethod VNI · unikey SpellCheck False
#   ime-settings.py engine unikey|bamboo   bộ gõ tiếng Việt trong nhóm (kèm bàn phím US)
#   ime-settings.py trigger "Control+space"   phím chuyển E/V
#   ime-settings.py share All|No|Program   trạng thái E/V dùng chung mọi cửa sổ / riêng từng cửa sổ / từng app
import json
import sys

from gi.repository import Gio, GLib

UNIKEY = "fcitx://config/addon/unikey"
GLOBAL = "fcitx://config/global"
UNIKEY_KEYS = {
    "InputMethod": ["Telex", "VNI", "VIQR", "Microsoft Vietnamese", "Simple Telex", "Simple Telex2"],
    "OutputCharset": ["Unicode", "TCVN3", "VNI Win", "VIQR", "BK HCM 2", "CString", "NCR Decimal", "NCR Hex"],
    "SpellCheck": "bool", "Macro": "bool", "ProcessWAtBegin": "bool", "AutoNonVnRestore": "bool",
    "ModernStyle": "bool", "FreeMarking": "bool",
}
TRIGGERS = ["Control+space", "Control+Shift_L", "Alt+Shift_L", "Super+space", "Shift+space"]
VI_ENGINES = ["unikey", "bamboo", "lotus"]

try:
    BUS = Gio.bus_get_sync(Gio.BusType.SESSION, None)
except GLib.Error:
    BUS = None


def call(method, args=None, reply=None):
    r = BUS.call_sync("org.fcitx.Fcitx5", "/controller", "org.fcitx.Fcitx.Controller1", method, args,
                      GLib.VariantType(reply) if reply else None, Gio.DBusCallFlags.NONE, 5000, None)
    return r.unpack() if r else None


def get_config(uri):
    return call("GetConfig", GLib.Variant("(s)", (uri,)), "(va(sa(sssva{sv})))")[0]


def to_variant(v):
    """dict lồng nhau của chuỗi → a{sv} như fcitx5 mong đợi."""
    if isinstance(v, dict):
        return GLib.Variant("a{sv}", {k: to_variant(x) for k, x in v.items()})
    return GLib.Variant("s", str(v))


def set_config(uri, cfg):
    call("SetConfig", GLib.Variant("(sv)", (uri, to_variant(cfg))))


def group():
    name = call("CurrentInputMethodGroup", None, "(s)")[0]
    layout, items = call("InputMethodGroupInfo", GLib.Variant("(s)", (name,)), "(sa(ss))")
    return name, layout, items


def cmd_get():
    if BUS is None:
        return {"running": False}
    try:
        uk = get_config(UNIKEY)
        gl = get_config(GLOBAL)
        _, _, items = group()
        avail = {x[0] for x in call("AvailableInputMethods", None, "(a(ssssssb))")[0]}
    except GLib.Error:
        return {"running": False}
    ims = [i[0] for i in items]
    engine = next((i for i in ims if i in VI_ENGINES), "")
    trig = gl.get("Hotkey", {}).get("TriggerKeys", {})
    return {
        "running": True,
        "engine": engine,
        "engines": [e for e in VI_ENGINES if e in avail],
        "unikey": {k: uk.get(k, "") for k in UNIKEY_KEYS},
        "trigger": trig.get("0", "") if isinstance(trig, dict) else "",
        "share": gl.get("Behavior", {}).get("ShareInputState", "All"),
    }


def main(argv):
    if not argv or argv[0] == "get":
        print(json.dumps(cmd_get()))
        return 0
    if BUS is None:
        return 1
    cmd = argv[0]
    if cmd == "unikey" and len(argv) == 3:
        key, val = argv[1], argv[2]
        allowed = UNIKEY_KEYS.get(key)
        if allowed is None or (allowed == "bool" and val not in ("True", "False")) or (allowed != "bool" and val not in allowed):
            sys.stderr.write(f"ime-settings: giá trị không hợp lệ {key}={val}\n")
            return 2
        cfg = get_config(UNIKEY)
        cfg[key] = val
        set_config(UNIKEY, cfg)
    elif cmd == "engine" and len(argv) == 2 and argv[1] in VI_ENGINES:
        name, layout, items = group()
        items = [i for i in items if i[0] not in VI_ENGINES]
        if not any(i[0].startswith("keyboard-") for i in items):
            items.insert(0, ("keyboard-us", ""))
        items.append((argv[1], ""))
        call("SetInputMethodGroupInfo", GLib.Variant("(ssa(ss))", (name, layout, items)))
    elif cmd == "trigger" and len(argv) == 2 and argv[1] in TRIGGERS:
        cfg = get_config(GLOBAL)
        trig = cfg.setdefault("Hotkey", {}).get("TriggerKeys", {})
        rest = [v for k, v in sorted(trig.items(), key=lambda kv: int(kv[0])) if v not in TRIGGERS] if isinstance(trig, dict) else []
        cfg["Hotkey"]["TriggerKeys"] = {str(i): v for i, v in enumerate([argv[1]] + rest)}
        set_config(GLOBAL, cfg)
    elif cmd == "share" and len(argv) == 2 and argv[1] in ("All", "No", "Program"):
        cfg = get_config(GLOBAL)
        cfg.setdefault("Behavior", {})["ShareInputState"] = argv[1]
        set_config(GLOBAL, cfg)
    else:
        sys.stderr.write(__doc__ if False else "dùng: get | unikey KEY VALUE | engine NAME | trigger KEYS | share All|No|Program\n")
        return 2
    print(json.dumps(cmd_get()))
    return 0


sys.exit(main(sys.argv[1:]))
