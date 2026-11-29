#!/bin/bash
# ===== 맥 폴더에서 깃허브 최신 내용 받기(안전하게) — auto_push.sh · 웹배포_화면_올리기.command 가 쓴다 (2026-11-29) =====
#  클라우드 작업이 같은 파일을 맥 폴더에 미리 넣어 두면(아직 git 이 모르는 파일) git pull 이
#  "untracked working tree files would be overwritten" 로 멈춘다. 깃허브 것과 내용이 '똑같은' 그런 파일만 치우고 받는다
#  (내용이 다르면 그대로 둬서 맥에서 고친 것을 잃지 않는다).
cd "$(dirname "$0")/.." || exit 1
git fetch -q origin main || exit 1
git -c core.quotepath=off ls-files -o --exclude-standard -z | while IFS= read -r -d '' f; do
  if git cat-file -e "origin/main:$f" 2>/dev/null && git show "origin/main:$f" | cmp -s - "$f"; then
    rm -f "$f"
  fi
done
git pull -q --rebase --autostash origin main
