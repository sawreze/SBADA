#!/bin/bash
# ===== Vercel 웹 배포 ②: 맥 서버를 인터넷에 잠깐 연결하고 접속 링크 만들기 (2026-11-29 사용자 요청) =====
#  - Cloudflare 무료 터널(가입 · 키 필요 없음)로 맥 서버(8097)에 https 주소를 붙인다. 켤 때마다 주소가 바뀌므로
#    "Vercel 주소/?server=터널주소" 링크를 만들어 클립보드에 복사하고 브라우저로 연다. 이 링크를 공유하면 된다.
#  - 링크로 한 번 들어온 브라우저는 서버 주소를 기억한다(터널을 다시 켜면 새 링크로 들어가야 함).
#  - 맥이 잠들거나 이 창을 닫아도 터널은 계속 돈다. 끄려면 이 파일을 다시 실행해 'n' 또는 logs/tunnel.pid 의 프로세스를 끈다.
#  - 먼저 스바다_실행.command 로 서버가 켜져 있어야 한다. Vercel 주소는 deploy/VERCEL_URL 파일에 적어 둔다.
ROOT="$(cd "$(dirname "$0")" && pwd)"; source "$ROOT/scripts/_common.sh"
say(){ echo "[$(date +%H:%M:%S)] $*"; }
LOG="$ROOT/logs/tunnel.log"; PIDF="$ROOT/logs/tunnel.pid"
VERCEL="$(tr -d ' \r\n' < "$ROOT/deploy/VERCEL_URL" 2>/dev/null)"; VERCEL="${VERCEL%/}"

# 0) 이미 켜진 터널이 있으면 그 링크를 다시 보여 주거나 끈다
# 맥이 잠들었다 깨면 무료 터널 주소가 사라진다(Tunnel not found) → 그런 터널은 묻지 않고 끄고 새로 켠다(2026-11-30)
if [ -f "$PIDF" ] && kill -0 "$(cat "$PIDF")" 2>/dev/null; then
  OLD="$(grep -oE 'https://[a-z0-9-]+\.trycloudflare\.com' "$LOG" | tail -1)"
  if [ -z "$OLD" ] || ! curl -s -o /dev/null -m 6 "$OLD/api/health"; then
    say "예전 터널이 끊겨 있어요 → 새로 켭니다"; kill "$(cat "$PIDF")" 2>/dev/null; rm -f "$PIDF"; sleep 1
  fi
fi
if [ -f "$PIDF" ] && kill -0 "$(cat "$PIDF")" 2>/dev/null; then
  say "터널이 이미 켜져 있어요: $OLD"
  read -r -p "그대로 쓸까요? (Enter = 그대로 / n = 끄기 / r = 새로 켜기) " A
  case "$A" in
    n|N) kill "$(cat "$PIDF")"; rm -f "$PIDF"; say "터널을 껐어요. 이제 웹 링크로는 접속이 안 돼요"; sleep 3; exit 0 ;;
    r|R) kill "$(cat "$PIDF")"; rm -f "$PIDF"; sleep 1 ;;
    *) LINK="$VERCEL/?server=$OLD"; echo -n "$LINK" | pbcopy; say "접속 링크(복사됨): $LINK"; open "$LINK"; sleep 5; exit 0 ;;
  esac
fi

# 1) 서버 확인
if ! curl -s -o /dev/null -m 3 http://127.0.0.1:8097/api/health; then
  say "서버가 꺼져 있어요 → 스바다_실행.command 를 먼저 실행해 주세요"; read -r -p "Enter 를 누르면 닫혀요"; exit 1
fi
CORS="$(curl -s -o /dev/null -D - -m 3 -X OPTIONS http://127.0.0.1:8097/graphql \
  -H 'Origin: https://check.vercel.app' -H 'Access-Control-Request-Method: POST' | grep -i '^access-control-allow-origin')"
if [ -z "$CORS" ]; then
  say "서버가 옛 설정으로 켜져 있어요(Vercel 화면 허용 전) → 스바다_실행.command 로 서버를 다시 켠 뒤 이 파일을 다시 실행해 주세요"
  read -r -p "Enter 를 누르면 닫혀요"; exit 1
fi

# 2) cloudflared 준비
if ! command -v cloudflared >/dev/null 2>&1; then
  say "터널 프로그램(cloudflared) 설치 중(처음 한 번, 1분 정도)…"
  brew install cloudflared || { say "설치 실패 — brew 가 있는지 확인해 주세요"; read -r -p "Enter"; exit 1; }
fi

# 3) 터널 켜기(창을 닫아도 계속)
: > "$LOG"
nohup cloudflared tunnel --no-autoupdate --url http://127.0.0.1:8097 >> "$LOG" 2>&1 &
echo $! > "$PIDF"; disown
say "터널 여는 중…"
URL=""
for i in $(seq 1 40); do URL="$(grep -oE 'https://[a-z0-9-]+\.trycloudflare\.com' "$LOG" | head -1)"; [ -n "$URL" ] && break; sleep 1; done
if [ -z "$URL" ]; then say "터널 주소를 못 받았어요 — logs/tunnel.log 확인"; read -r -p "Enter"; exit 1; fi
for i in $(seq 1 20); do curl -s -o /dev/null -m 3 "$URL/api/health" && break; sleep 1; done
say "서버 인터넷 주소: $URL"

# 3-2) 지금 터널 주소를 Vercel 에 올린다(deploy/vercel/server.json) → 주소 없이 https://sbada-bluesky22.vercel.app 로 들어와도 연결됨
#      (2026-11-30: 맥이 잠들면 무료 터널 주소가 바뀌어 예전 링크가 끊기던 문제)
printf '{ "server": "%s", "updated": "%s" }\n' "$URL" "$(date '+%Y-%m-%d %H:%M')" > "$ROOT/deploy/vercel/server.json"
( cd "$ROOT" && bash scripts/git_pull_safe.sh >/dev/null 2>&1; git add deploy/vercel/server.json \
  && git -c user.name="$(git log -1 --format='%an')" -c user.email="$(git log -1 --format='%ae')" \
       commit -q -m "웹 배포: 서버 주소(터널) 갱신 $(date '+%Y-%m-%d %H:%M')" deploy/vercel/server.json \
  && git push -q origin HEAD:main ) && say "Vercel 에 서버 주소를 올렸어요(1분쯤 뒤 반영) → 링크 없이 ${VERCEL:-Vercel 주소} 로 들어와도 돼요" \
  || say "서버 주소를 깃허브에 올리지 못했어요(아래 링크는 그대로 쓸 수 있어요)"

# 4) 접속 링크
if [ -z "$VERCEL" ]; then
  say "deploy/VERCEL_URL 에 Vercel 주소가 없어요. 링크는: (Vercel 주소)/?server=$URL"
  echo -n "$URL" | pbcopy
else
  LINK="$VERCEL/?server=$URL"
  echo -n "$LINK" | pbcopy
  echo "$LINK" > "$ROOT/logs/share-link.txt"
  say "접속 링크(클립보드에 복사됨):"; echo; echo "   $LINK"; echo
  open "$LINK"
fi
say "맥이 켜져 있는 동안 이 링크로 누구나 접속할 수 있어요. 시연 계정: demo@sbada.test / sbada1234"
read -r -t 30 -p "Enter 를 누르면 닫혀요(터널은 계속 켜져 있음)"
