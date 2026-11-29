// 쓰바다 웹 시연 페이지 — '웹 | 휴대폰' 전환 (GSAP) · 2026-11-30 사용자 요청
//  - 앱(Flutter)은 /app/ 을 iframe 하나로 띄우고, 전환할 때 iframe 을 옮기지 않고 모양만 바꾼다(로그인 · 화면 상태 유지).
//  - 앱에는 postMessage 로 "휴대폰 틀 안이에요"를 알려 준다 → 앱이 iOS 디자인 + 상태 표시줄 자리 비우기(WebFrame).
//  - 접속 링크의 ?server= 는 그대로 앱에 넘긴다(맥 서버 터널 주소).
(function () {
  const body = document.body;
  const device = document.getElementById('device');
  const app = document.getElementById('app');
  const seg = document.getElementById('seg');
  const blob = document.getElementById('blob');
  const trail = document.getElementById('trail');
  const buttons = Array.from(seg.querySelectorAll('button'));
  const hasGsap = typeof window.gsap !== 'undefined';
  const PHONE_W = 420, PHONE_H = 874; // host.css 의 아이폰 틀 크기
  const small = () => window.innerWidth <= 700; // 실제 휴대폰 · 좁은 창은 전환 없이 앱만

  let mode = 'web';
  try { if (localStorage.getItem('sbada.viewMode') === 'phone') mode = 'phone'; } catch (e) { /* 무시 */ }
  if (small()) mode = 'web';

  // ── 앱 iframe 주소: 이 페이지의 ?server= 등을 그대로 넘기고, 처음 모양(phone=1)을 붙인다 ──
  const q = new URLSearchParams(location.search);
  if (mode === 'phone') q.set('phone', '1'); else q.delete('phone');
  const qs = q.toString();
  app.src = '/app/' + (qs ? '?' + qs : '');

  function tellApp(isPhone) {
    try { app.contentWindow.postMessage({ source: 'sbada-host', type: 'phone', value: isPhone }, location.origin); } catch (e) { /* 무시 */ }
  }
  app.addEventListener('load', () => { tellApp(mode === 'phone'); try { app.contentWindow.focus(); } catch (e) { /* 무시 */ } });
  // 앱(Flutter)이 다 켜지면 'ready' 를 보낸다 → 지금 모양을 다시 알려 준다
  window.addEventListener('message', (e) => {
    if (e.origin === location.origin && e.data && e.data.source === 'sbada-app' && e.data.type === 'ready') tellApp(mode === 'phone');
  });

  // ── 휴대폰 틀 크기: 위 막대 아래 공간에 맞춰 키우고 줄인다 ──
  function phoneScale() {
    const barH = body.classList.contains('fs') ? 0 : 64;
    const pad = Math.max(18, Math.min(window.innerWidth, window.innerHeight) * 0.03);
    const s = Math.min((window.innerHeight - barH - pad * 2) / PHONE_H, (window.innerWidth - pad * 2) / PHONE_W);
    return Math.max(0.35, Math.min(1, s));
  }
  function fit() {
    if (mode !== 'phone' || small()) return;
    if (hasGsap) gsap.set(device, { scale: phoneScale() }); else device.style.transform = `scale(${phoneScale()})`;
  }

  function applyMode(m) {
    body.classList.toggle('mode-phone', m === 'phone');
    body.classList.toggle('mode-web', m !== 'phone');
    buttons.forEach((b) => b.setAttribute('aria-selected', String(b.dataset.mode === m)));
  }

  // ── 알약: 고른 버튼 아래로 '쫀득하게' 미끄러진다(앞 알약은 탄성, 뒤 알약은 늦게 따라와 goo 필터로 늘어나 보임) ──
  function moveBlob(m, instant) {
    const btn = buttons.find((b) => b.dataset.mode === m);
    const x = btn.offsetLeft - 4, w = btn.offsetWidth;
    if (!hasGsap || instant) {
      [blob, trail].forEach((el) => { el.style.width = w + 'px'; el.style.transform = `translateX(${x}px)`; });
      return;
    }
    gsap.to(blob, { x, width: w, duration: 0.9, ease: 'elastic.out(1.15, 0.42)' });
    gsap.to(trail, { x, width: w, duration: 1.1, delay: 0.07, ease: 'elastic.out(1, 0.5)' });
    // 출발할 때 납작하게 눌렸다가 튕겨 오르는 느낌
    gsap.fromTo(blob, { scaleY: 0.72, scaleX: 1.16 }, { scaleY: 1, scaleX: 1, duration: 0.8, ease: 'elastic.out(1.4, 0.35)' });
  }

  // ── 기기 전환 애니메이션 ──
  let busy = false;
  function switchTo(m) {
    if (m === mode || busy) return;
    try { localStorage.setItem('sbada.viewMode', m); } catch (e) { /* 무시 */ }
    moveBlob(m);
    if (!hasGsap) { mode = m; applyMode(m); tellApp(m === 'phone'); fit(); return; }
    busy = true;
    const tl = gsap.timeline({ onComplete: () => { busy = false; try { app.contentWindow.focus(); } catch (e) { /* 무시 */ } } });
    if (m === 'phone') {
      // 넓은 화면이 살짝 눌려 사라지고 → 아이폰이 아래에서 탄성 있게 튀어 오른다
      tl.to(device, { scale: 0.94, autoAlpha: 0, duration: 0.26, ease: 'power2.in' })
        .add(() => { mode = 'phone'; applyMode('phone'); tellApp(true); })
        .fromTo(device,
          { autoAlpha: 0, y: 140, rotation: -7, scale: phoneScale() * 0.78 },
          { autoAlpha: 1, y: 0, rotation: 0, scale: phoneScale(), duration: 1.15, ease: 'elastic.out(1, 0.55)' })
        .from('.btn-side', { scaleY: 0, duration: 0.5, stagger: 0.05, ease: 'back.out(3)' }, '-=0.85')
        .from(['.island', '.status .time', '.status .icons', '.home-bar'],
          { autoAlpha: 0, y: -8, duration: 0.4, stagger: 0.06, ease: 'back.out(2.5)' }, '-=0.8');
    } else {
      // 아이폰이 기울며 떨어지고 → 넓은 화면이 살짝 튕기며 펼쳐진다
      tl.to(device, { y: 90, rotation: 5, scale: phoneScale() * 0.82, autoAlpha: 0, duration: 0.38, ease: 'back.in(1.7)' })
        .add(() => {
          mode = 'web'; applyMode('web'); tellApp(false);
          gsap.set(device, { clearProps: 'transform,opacity,visibility' });
        })
        .fromTo(device,
          { autoAlpha: 0, scale: 0.955, y: 26 },
          { autoAlpha: 1, scale: 1, y: 0, duration: 0.85, ease: 'elastic.out(1, 0.7)', clearProps: 'transform' });
    }
  }

  // ── 버튼: 누르면 꾹 눌리고, 떼면 젤리처럼 튕긴다 ──
  buttons.forEach((b) => {
    b.addEventListener('click', () => switchTo(b.dataset.mode));
    if (!hasGsap) return;
    b.addEventListener('pointerdown', () => gsap.to(b, { scale: 0.88, duration: 0.12, ease: 'power2.out' }));
    const release = () => gsap.to(b, { scale: 1, duration: 0.7, ease: 'elastic.out(1.3, 0.35)' });
    b.addEventListener('pointerup', release);
    b.addEventListener('pointerleave', release);
  });

  // ── 알약 묶음이 마우스 쪽으로 살짝 끌려오는 자석 효과 ──
  if (hasGsap) {
    seg.addEventListener('pointermove', (e) => {
      const r = seg.getBoundingClientRect();
      const dx = e.clientX - (r.left + r.width / 2), dy = e.clientY - (r.top + r.height / 2);
      gsap.to(seg, { x: dx * 0.12, y: dy * 0.3, duration: 0.45, ease: 'power3.out' });
    });
    seg.addEventListener('pointerleave', () => gsap.to(seg, { x: 0, y: 0, duration: 0.9, ease: 'elastic.out(1.2, 0.35)' }));
  }

  // ── 처음 모양 ──
  applyMode(mode);
  moveBlob(mode, true);
  fit();
  if (hasGsap) {
    gsap.from('.topbar', { y: -70, duration: 0.8, ease: 'elastic.out(1, 0.7)' });
    gsap.from(device, mode === 'phone'
      ? { autoAlpha: 0, y: 120, scale: phoneScale() * 0.8, duration: 1.2, ease: 'elastic.out(1, 0.6)', delay: 0.1 }
      : { autoAlpha: 0, y: 24, duration: 0.6, ease: 'power2.out', delay: 0.1, clearProps: 'transform' });
  }
  window.addEventListener('resize', () => {
    if (small() && mode === 'phone') { mode = 'web'; applyMode('web'); tellApp(false); if (hasGsap) gsap.set(device, { clearProps: 'all' }); }
    fit();
    moveBlob(mode, true);
  });
  document.fonts && document.fonts.ready.then(() => moveBlob(mode, true));

  // ── 상태 표시줄 시계(실제 시각) ──
  const time = document.getElementById('time');
  function tick() { const d = new Date(); time.textContent = `${d.getHours() % 12 || 12}:${String(d.getMinutes()).padStart(2, '0')}`; }
  tick(); setInterval(tick, 10000);

  // ── 전체화면 ──
  const fsBtn = document.getElementById('fs');
  const bar = document.querySelector('.topbar');
  fsBtn.addEventListener('click', () => {
    if (!document.fullscreenElement) document.documentElement.requestFullscreen().catch(() => {});
    else document.exitFullscreen().catch(() => {});
  });
  document.addEventListener('fullscreenchange', () => {
    body.classList.toggle('fs', !!document.fullscreenElement);
    fsBtn.textContent = document.fullscreenElement ? '전체화면 끄기' : '전체화면';
    setTimeout(fit, 60);
  });
  // 전체화면에서 마우스를 맨 위로 올리면 위 막대가 잠깐 내려온다
  window.addEventListener('mousemove', (e) => { if (body.classList.contains('fs')) bar.classList.toggle('peek', e.clientY < 12); });
})();
