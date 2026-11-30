#!/usr/bin/env bash
# ===== Vercel 에 올릴 웹 화면 만들기 → deploy/vercel 폴더(이 폴더를 Vercel 이 그대로 내보냄) =====
#  사용법: scripts/build-vercel.sh [서버주소]   예) scripts/build-vercel.sh https://sbada-server.onrender.com
#  2026-11-29: 기본값 RUNTIME — 서버 주소를 접속 링크의 ?server= 로 받는다(맥 서버 + 터널, 웹배포_화면_올리기.command)
#  2026-11-30: 폴더 구성
#    deploy/vercel/index.html · host.css · host.js  ← web_host/ (위쪽 '웹 | 휴대폰' 전환 + 아이폰 틀, GSAP)
#    deploy/vercel/app/                            ← Flutter 웹 빌드(--base-href /app/), 시연 페이지가 iframe 으로 띄움
#    deploy/vercel/vercel.json                     ← 그대로 둔다
source "$(dirname "$0")/_common.sh"
SERVER="${1:-RUNTIME}"
OUT="$ROOT/deploy/vercel"
cd "$ROOT/sbada_app"
flutter build web --release --base-href /app/ --no-web-resources-cdn --dart-define=API_BASE_URL="$SERVER" || { echo "[실패] 웹 빌드 오류. 위 메시지를 확인하세요."; exit 1; }
# vercel.json · server.json(지금 서버 터널 주소) 은 남기고 나머지를 새로 채운다
find "$OUT" -mindepth 1 -maxdepth 1 ! -name vercel.json ! -name server.json -exec rm -rf {} +
mkdir -p "$OUT/app"
cp -R build/web/. "$OUT/app/"
cp "$ROOT/web_host/index.html" "$ROOT/web_host/host.css" "$ROOT/web_host/host.js" "$OUT/"
echo; echo "완료: deploy/vercel 에 웹 화면을 만들었어요(서버 주소 $SERVER). git add · commit · push 하면 Vercel 이 다시 배포해요."
