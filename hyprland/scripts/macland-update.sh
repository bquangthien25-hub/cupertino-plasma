#!/usr/bin/env bash
# Phần nền của app MacLand (quickshell/components/MaclandApp.qml): xem phiên bản, kiểm tra và cài bản mới.
#   macland-update.sh info      JSON: phiên bản, nhánh, có thay đổi riêng không, số bản mới, danh sách thay đổi
#   macland-update.sh update    tải bản mới (git pull --ff-only) và cài lại (install.sh update), in tiến trình
set -uo pipefail
ROOT="$(cd "$(dirname "$(readlink -f "$0")")/../.." && pwd)"
git_() { git -C "$ROOT" "$@"; }

# Nhánh chính đổi tên main → master (2026-12): clone cũ đang theo origin/main thì chuyển sang origin/master
fix_upstream() {
  local up; up=$(git_ rev-parse --abbrev-ref --symbolic-full-name '@{u}' 2>/dev/null) || up=""
  if [[ -z "$up" ]] || ! git_ rev-parse -q --verify "$up" >/dev/null; then
    if git_ rev-parse -q --verify origin/master >/dev/null; then
      [[ "$(git_ branch --show-current)" == main ]] && git_ branch -m main master 2>/dev/null
      git_ branch -u origin/master >/dev/null 2>&1
    fi
  fi
}

case "${1:-info}" in
  info)
    git_ fetch --quiet --prune origin 2>/dev/null; fix_upstream
    python3 - "$ROOT" <<'PY'
import json, subprocess, sys
root = sys.argv[1]
def g(*a, timeout=30):
    r = subprocess.run(["git", "-C", root, *a], capture_output=True, text=True, timeout=timeout)
    return r.returncode, r.stdout.rstrip(), r.stderr.strip()
out = {"git": False}
try:
    if g("rev-parse", "--git-dir")[0] != 0:
        print(json.dumps(out)); sys.exit()
    out["git"] = True
    rc, _, err = g("fetch", "--quiet", "origin", timeout=40)
    if rc != 0: out["error"] = err.splitlines()[-1] if err else "fetch failed"
    out["version"] = g("describe", "--tags", "--always")[1]
    out["branch"] = g("branch", "--show-current")[1]
    out["date"] = g("log", "-1", "--format=%cs")[1]
    # tệp trong repo bị sửa (git pull --ff-only vẫn chạy nếu bản mới không đụng tới các tệp này)
    out["dirty"] = [l[3:] for l in g("status", "--porcelain", "--untracked-files=no")[1].splitlines()]
    up = g("rev-parse", "--abbrev-ref", "--symbolic-full-name", "@{u}")[1] or "origin/master"
    out["upstream"] = up
    rc, counts, _ = g("rev-list", "--left-right", "--count", f"HEAD...{up}")
    ahead, behind = (int(x) for x in counts.split()) if rc == 0 else (0, 0)
    out["ahead"], out["behind"] = ahead, behind
    log = g("log", "--no-merges", "--format=%h\t%cs\t%s", f"HEAD..{up}", "-n", "40")[1]
    out["changes"] = [dict(zip(("hash", "date", "subject"), l.split("\t", 2))) for l in log.splitlines() if l]
    out["latest"] = g("describe", "--tags", "--always", up)[1] if behind else out["version"]
except Exception as e:
    out["error"] = str(e)
print(json.dumps(out))
PY
    ;;
  update)
    fix_upstream
    echo "==> $(git_ describe --tags --always) → $(git_ describe --tags --always '@{u}' 2>/dev/null)"
    exec bash "$ROOT/install.sh" update
    ;;
  *) echo "Cách dùng: $0 info|update" >&2; exit 2 ;;
esac
