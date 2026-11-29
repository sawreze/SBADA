#!/bin/bash
# ===== Vercel 웹 배포 ①: 앱 화면(Flutter 웹)을 만들어 깃허브에 올리기 → Vercel 이 자동으로 배포 (2026-11-29 사용자 요청) =====
#  - 화면은 Vercel, 서버는 맥(웹배포_서버_공유.command 가 터널로 연결). 서버 주소는 접속 링크의 ?server= 로 받는
#    'RUNTIME' 빌드라서, 터널 주소가 바뀌어도 화면을 다시 만들 필요가 없다. 앱 화면 코드를 고쳤을 때만 다시 실행.
#  - Vercel 프로젝트 설정: 깃허브 sawreze/SBADA 가져오기 → Root Directory = deploy/vercel, Framework = Other, 빌드 명령 없음
#  - 기록: logs/vercel-build.log
ROOT="$(cd "$(dirname "$0")" && pwd)"; source "$ROOT/scripts/_common.sh"
exec > >(tee "$ROOT/logs/vercel-build.log") 2>&1
say(){ echo "[$(date +%H:%M:%S)] $*"; }
cd "$ROOT" || exit 1

say "1) 웹 화면 빌드(2~4분)…"
if ! "$ROOT/scripts/build-vercel.sh" RUNTIME; then
  say "빌드 실패 — 위 메시지를 확인해 주세요"; read -r -p "Enter 를 누르면 닫혀요"; exit 1
fi

say "2) 깃허브에 올리기(Vercel 이 자동으로 다시 배포)"
bash "$ROOT/scripts/git_pull_safe.sh" || { say "깃허브 최신 내용을 받지 못했어요(위 메시지 확인)"; read -r -p "Enter"; exit 1; }
git add deploy/vercel
if git diff --cached --quiet; then
  if [ "$(git rev-list --count origin/main..HEAD)" -gt 0 ]; then
    git push -q origin HEAD:main && say "지난번에 못 올린 화면을 올렸어요 → 1~2분 뒤 Vercel 에 반영돼요"
  else
    say "바뀐 화면이 없어요(이미 올라가 있음)"
  fi
else
  NAME="$(git log -1 --format='%an')"; EMAIL="$(git log -1 --format='%ae')"
  git -c user.name="$NAME" -c user.email="$EMAIL" commit -q -m "웹 배포: Vercel 용 앱 화면 다시 만들기($(date '+%Y-%m-%d %H:%M'))" \
    && git push -q origin HEAD:main && say "올림 완료 → 1~2분 뒤 Vercel 에 반영돼요" || say "올리기 실패(인터넷 · 깃허브 로그인 확인)"
fi
say "이제 웹배포_서버_공유.command 로 맥 서버를 연결하면 접속 링크가 나와요."
read -r -t 20 -p "Enter 를 누르면 닫혀요(20초 뒤 자동으로 닫힘)"
