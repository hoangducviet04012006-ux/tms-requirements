#!/usr/bin/env bash
set -euo pipefail
shopt -u patsub_replacement 2>/dev/null || true

# ==============================================================================
# Script khởi tạo tự động hệ thống Quản lý Yêu cầu (RM) cho dự án TMS trên GitHub
# Đọc dữ liệu dùng chung từ tms-rm-data.json (UTF-8)
# Yêu cầu: Đã cài đặt GitHub CLI (gh), jq và đã đăng nhập (gh auth login)
# Sử dụng:
#   chmod +x setup-github-rm.sh
#   ./setup-github-rm.sh [OWNER/REPO]
# ==============================================================================

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO="${1:-hoangducviet04012006-ux/tms-requirements}"
DATA_FILE="${2:-$SCRIPT_DIR/tms-rm-data.json}"

if ! command -v gh >/dev/null 2>&1; then
  echo "Lỗi: Không tìm thấy GitHub CLI (gh). Vui lòng cài đặt từ https://cli.github.com/"
  exit 1
fi

if ! command -v jq >/dev/null 2>&1; then
  echo "Lỗi: Không tìm thấy jq. Vui lòng cài đặt jq trước khi chạy script."
  exit 1
fi

if [ ! -f "$DATA_FILE" ]; then
  echo "Lỗi: Không tìm thấy file dữ liệu $DATA_FILE"
  exit 1
fi

echo "=== 0. Kiểm tra trạng thái đăng nhập GitHub CLI ==="
gh auth status
gh repo view "$REPO" --json name >/dev/null
echo "Đã kết nối repo: $REPO"

# 1. Tạo bộ Labels theo Bảng 5.5
echo ""
echo "=== 1. Tạo bộ Labels theo Bảng 5.5 ==="
while IFS=$'\t' read -r name color desc; do
  gh label create "$name" --repo "$REPO" --color "$color" --description "$desc" --force >/dev/null
  echo "  [OK] Label: $name (#$color)"
done < <(jq -r '.labels[] | [.name, .color, .description] | @tsv' "$DATA_FILE")

# 2. Tạo 3 Milestones theo Bảng 5.6
echo ""
echo "=== 2. Tạo 3 Milestones theo Bảng 5.6 ==="
EXISTING_MS="$(gh api "repos/$REPO/milestones?state=all&per_page=100")"

while IFS=$'\t' read -r title desc due; do
  ms_num="$(echo "$EXISTING_MS" | jq -r --arg t "$title" '.[] | select(.title == $t) | .number' | head -n1)"
  payload="$(jq -n --arg title "$title" --arg desc "$desc" --arg due "$due" \
    '{title: $title, state: "open", description: $desc, due_on: $due}')"
  if [ -n "$ms_num" ]; then
    echo "$payload" | gh api --method PATCH "repos/$REPO/milestones/$ms_num" --input - >/dev/null
    echo "  [UPDATED] Milestone: $title (#$ms_num)"
  else
    echo "$payload" | gh api --method POST "repos/$REPO/milestones" --input - >/dev/null
    echo "  [CREATED] Milestone: $title"
  fi
done < <(jq -r '.milestones[] | [.title, .description, .due_on] | @tsv' "$DATA_FILE")

# 3. Tạo Issues mẫu và lưu ánh xạ Key -> Issue Number
echo ""
echo "=== 3. Tạo bộ Issues mẫu TMS (NEED, FEAT, UC, SUPL) ==="
EXISTING_ISSUES="$(gh issue list --repo "$REPO" --state all --limit 200 --json number,title)"

declare -A ISSUE_NUM
declare -A ISSUE_TITLE

while IFS=$'\t' read -r key title milestone labels_csv; do
  ISSUE_TITLE["$key"]="$title"
  num="$(echo "$EXISTING_ISSUES" | jq -r --arg t "$title" '.[] | select(.title == $t) | .number' | head -n1)"
  if [ -n "$num" ]; then
    ISSUE_NUM["$key"]="$num"
    echo "  [EXISTS] #$num $title"
    continue
  fi

  args=(issue create --repo "$REPO" --title "$title" --milestone "$milestone" --body "Đang khởi tạo liên kết traceability...")
  IFS=',' read -ra LBL_ARR <<< "$labels_csv"
  for lbl in "${LBL_ARR[@]}"; do
    args+=(--label "$lbl")
  done
  url="$(gh "${args[@]}")"
  num="${url##*/}"
  ISSUE_NUM["$key"]="$num"
  echo "  [CREATED] #$num $title"
done < <(jq -r '.issues[] | [.key, .title, .milestone, (.labels | join(","))] | @tsv' "$DATA_FILE")

# 4. Cập nhật nội dung và Task List Traceability
echo ""
echo "=== 4. Cập nhật nội dung & chèn Task List Traceability ==="
ISSUE_COUNT="$(jq '.issues | length' "$DATA_FILE")"
for ((i = 0; i < ISSUE_COUNT; i++)); do
  key="$(jq -r ".issues[$i].key" "$DATA_FILE")"
  body="$(jq -r ".issues[$i].body" "$DATA_FILE")"

  for ref_key in "${!ISSUE_NUM[@]}"; do
    body="${body//\{\{REF:$ref_key\}\}/${ISSUE_NUM[$ref_key]}}"
  done

  task_list=""
  while IFS= read -r child_key; do
    [ -z "$child_key" ] && continue
    if [ -n "${ISSUE_NUM[$child_key]:-}" ]; then
      line="- [ ] #${ISSUE_NUM[$child_key]} ${ISSUE_TITLE[$child_key]}"
      if [ -z "$task_list" ]; then
        task_list="$line"
      else
        task_list="$task_list"$'\n'"$line"
      fi
    fi
  done < <(jq -r ".issues[$i].child_keys[]?" "$DATA_FILE")

  body="${body//\{\{TASK_LIST\}\}/$task_list}"

  tmp_file="$(mktemp)"
  printf '%s\n' "$body" > "$tmp_file"
  gh issue edit "${ISSUE_NUM[$key]}" --repo "$REPO" --body-file "$tmp_file" >/dev/null
  rm -f "$tmp_file"
  echo "  [LINKED] #${ISSUE_NUM[$key]} ($key)"
done

echo ""
echo "=== Hoàn tất thiết lập GitHub RM cho dự án TMS! ==="
echo "Repository: https://github.com/$REPO/issues"
