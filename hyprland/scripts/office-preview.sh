#!/usr/bin/env bash
# Quick Look cho tài liệu Office bằng ONLYOFFICE (không cần LibreOffice).
#
# Quick Look (Sushi, bấm Space trong Finder) xem .docx/.xlsx/.pptx… bằng cách gọi CỨNG
#   /usr/bin/libreoffice --convert-to pdf --outdir <thư mục> <tệp>
# rồi hiển thị tệp PDF. Script này được cài vào đúng chỗ đó (khi máy KHÔNG có LibreOffice thật),
# nhận cùng tham số và nhờ bộ chuyển đổi x2t có sẵn trong ONLYOFFICE (flatpak) làm việc.
# Cài:  sudo install -m755 office-preview.sh /usr/bin/libreoffice   (cupertino-update setup tự làm)
set -euo pipefail

APP=org.onlyoffice.desktopeditors
X2T=/app/bin/opt/onlyoffice/desktopeditors/converter/x2t
FONTS="$HOME/.var/app/$APP/data/onlyoffice/desktopeditors/data/fonts"

fmt="" outdir="$PWD" files=()
while (($#)); do
    case $1 in
        --convert-to) fmt=${2%%:*}; shift 2 ;;
        --outdir)     outdir=$2; shift 2 ;;
        --*)          shift ;;                         # --headless, --norestore…: bỏ qua
        *)            files+=("$1"); shift ;;
    esac
done

if [[ -z $fmt ]]; then
    echo "Đây là trình xem nhanh tài liệu của Cupertino Plasma (dùng ONLYOFFICE), không phải LibreOffice." >&2
    command -v flatpak >/dev/null && exec flatpak run "$APP" "${files[@]}"
    exit 1
fi
[[ $fmt == pdf ]] || { echo "office-preview: chỉ hỗ trợ --convert-to pdf" >&2; exit 2; }
flatpak info "$APP" >/dev/null 2>&1 || { echo "office-preview: chưa cài ONLYOFFICE ($APP)" >&2; exit 3; }
# Danh sách font ONLYOFFICE tạo ở lần chạy đầu; chưa có thì mở ONLYOFFICE một lần
[[ -f $FONTS/AllFonts.js ]] || { echo "office-preview: mở ONLYOFFICE một lần để nó tạo danh sách font" >&2; exit 4; }

mkdir -p "$outdir"
rc=0
for f in "${files[@]}"; do
    f=$(readlink -f -- "$f")
    [[ -f $f ]] || { rc=5; continue; }
    base=$(basename -- "$f"); out="$outdir/${base%.*}.pdf"
    tmp=$(mktemp -d "${XDG_RUNTIME_DIR:-/tmp}/office-preview.XXXXXX")
    esc() { sed 's/&/\&amp;/g; s/</\&lt;/g; s/>/\&gt;/g' <<<"$1"; }
    cat > "$tmp/task.xml" <<EOF
<?xml version="1.0" encoding="utf-8"?>
<TaskQueueDataConvert xmlns:xsd="http://www.w3.org/2001/XMLSchema" xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance">
<m_sFileFrom>$(esc "$f")</m_sFileFrom>
<m_sFileTo>$(esc "$tmp/out.pdf")</m_sFileTo>
<m_nFormatTo>513</m_nFormatTo>
<m_sAllFontsPath>$(esc "$FONTS/AllFonts.js")</m_sAllFontsPath>
<m_sFontDir>$(esc "$FONTS")</m_sFontDir>
<m_sTempDir>$(esc "$tmp")</m_sTempDir>
<m_bIsNoBase64>false</m_bIsNoBase64>
</TaskQueueDataConvert>
EOF
    # sandbox chỉ thấy: tệp gốc (chỉ đọc), thư mục tạm, danh sách font
    if timeout 60 flatpak run --nofilesystem=host --filesystem="$(dirname -- "$f")":ro \
            --filesystem="$tmp" --filesystem="$FONTS":ro --command="$X2T" "$APP" "$tmp/task.xml" >/dev/null 2>&1 \
       && [[ -s $tmp/out.pdf ]]; then
        mv -f -- "$tmp/out.pdf" "$out"
    else
        rc=6
    fi
    rm -rf -- "$tmp"
done
exit $rc
