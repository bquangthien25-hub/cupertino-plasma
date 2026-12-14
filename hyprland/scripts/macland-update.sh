#!/usr/bin/env bash
# Phần nền của app MacLand (quickshell/components/MaclandApp.qml): xem phiên bản, kiểm tra và cài bản mới.
#   macland-update.sh info      JSON: phiên bản, nhánh, có thay đổi riêng không, số bản mới, danh sách thay đổi
#   macland-update.sh update    lên bản phát hành mới nhất (tag vX.Y.Z) rồi cài lại (install.sh update), in tiến trình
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
    git_ fetch --quiet --prune --tags --force origin 2>/dev/null; fix_upstream
    python3 - "$ROOT" <<'PY'
import json, subprocess, sys
root = sys.argv[1]
def g(*a, timeout=30):
    r = subprocess.run(["git", "-C", root, *a], capture_output=True, text=True, timeout=timeout)
    return r.returncode, r.stdout.rstrip(), r.stderr.strip()
def ver(tag): return tag[1:] if tag.startswith("v") else tag
out = {"git": False}
try:
    if g("rev-parse", "--git-dir")[0] != 0:
        print(json.dumps(out)); sys.exit()
    out["git"] = True
    rc, _, err = g("fetch", "--quiet", "--tags", "--force", "origin", timeout=40)
    if rc != 0: out["error"] = err.splitlines()[-1] if err else "fetch failed"
    up = g("rev-parse", "--abbrev-ref", "--symbolic-full-name", "@{u}")[1] or "origin/master"
    out["upstream"] = up
    # Phát hành = tag vX.Y.Z trên nhánh chính. Phiên bản đang dùng = tag gần nhất của HEAD.
    cur = g("describe", "--tags", "--abbrev=0", "--match", "v[0-9]*", "HEAD")[1]
    out["version"] = ver(cur) if cur else ""
    out["date"] = g("log", "-1", "--format=%cs", cur or "HEAD")[1]
    out["dirty"] = [l[3:] for l in g("status", "--porcelain", "--untracked-files=no")[1].splitlines()]
    tags = [t for t in g("tag", "-l", "v[0-9]*", "--sort=-v:refname", "--merged", up)[1].splitlines() if t]
    newer = [t for t in tags if g("merge-base", "--is-ancestor", t, "HEAD")[0] != 0]
    out["behind"] = len(newer)
    out["latest"] = ver(newer[0]) if newer else out["version"]
    out["latestTag"] = newer[0] if newer else cur
    # "Có gì mới": ghi chú của từng bản phát hành mới hơn (nội dung tag), mới nhất trước
    changes = []
    for t in newer[:5]:
        date = g("log", "-1", "--format=%cs", t)[1]
        changes.append({"subject": "MacLand " + ver(t), "date": date, "head": True})
        notes = g("tag", "-l", "--format=%(contents:body)", t)[1] or g("tag", "-l", "--format=%(contents)", t)[1]
        for l in notes.splitlines():
            l = l.strip()
            if l.startswith("#") or not l or l.startswith("-----BEGIN"): continue
            changes.append({"subject": l.lstrip("-*• ").strip(), "date": ""})
    out["changes"] = changes[:60]
except Exception as e:
    out["error"] = str(e)
print(json.dumps(out))
PY
    ;;
  update)
    fix_upstream
    git_ fetch --quiet --tags --force origin
    up=$(git_ rev-parse --abbrev-ref --symbolic-full-name '@{u}' 2>/dev/null || echo origin/master)
    tag=$(git_ tag -l 'v[0-9]*' --sort=-v:refname --merged "$up" | head -1)
    [[ -n "$tag" ]] || { echo "Chưa có bản phát hành nào." >&2; exit 1; }
    cur=$(git_ describe --tags --abbrev=0 --match 'v[0-9]*' HEAD 2>/dev/null || echo "?")
    echo "==> MacLand ${cur#v} → ${tag#v}"
    # chỉ tiến tới đúng bản phát hành (không lấy các thay đổi chưa phát hành trên nhánh chính)
    git_ merge --ff-only "$tag" || { echo "Không cập nhật được (repo có thay đổi riêng?) — dừng." >&2; exit 1; }
    MACLAND_NO_PULL=1 exec bash "$ROOT/install.sh" update
    ;;
  *) echo "Cách dùng: $0 info|update" >&2; exit 2 ;;
esac
