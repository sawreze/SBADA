// 쓰바다 웹 시연 페이지 — '웹 | 아이패드 | 휴대폰' 전환 (GSAP) · 2026-11-30 사용자 요청
//  - 앱(Flutter)은 /app/ 을 iframe 하나로 띄우고, 전환할 때 iframe 을 옮기지 않고 모양만 바꾼다(로그인 · 화면 상태 유지).
//  - 앱에는 postMessage 로 "지금 어떤 기기 틀 안이에요"를 알려 준다 → 앱이 iOS 디자인 · 상태 표시줄 여백 · 배치를 바꾼다.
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
  const MODES = ['web', 'tablet', 'phone'];
  const FRAME = { phone: { w: 420, h: 874 }, tablet: { w: 866, h: 1226 } }; // host.css 의 기기 틀 크기
  const small = () => window.innerWidth <= 700; // 실제 휴대폰 · 좁은 창은 전환 없이 앱만

  let mode = 'web';
  try { const saved = localStorage.getItem('sbada.viewMode'); if (MODES.includes(saved)) mode = saved; } catch (e) { /* 무시 */ }
  if (small()) mode = 'web';

  // ── 앱 iframe 주소: 이 페이지의 ?server= 등을 그대로 넘기고, 처음 틀(frame=phone|tablet)을 붙인다 ──
  //  ?server= 가 없으면 /server.json(맥의 웹배포_서버_공유.command 가 지금 터널 주소를 적어 올림)에서 받는다
  //  → 터널이 다시 켜져 주소가 바뀌어도 https://sbada-bluesky22.vercel.app 하나로 계속 들어올 수 있다
  const q = new URLSearchParams(location.search);
  q.delete('phone'); q.delete('frame');
  if (mode !== 'web') q.set('frame', mode);
  function loadApp() {
    const qs = q.toString();
    app.src = '/app/' + (qs ? '?' + qs : '');
  }
  if (q.get('server')) loadApp();
  else {
    fetch('/server.json', { cache: 'no-store' })
      .then((r) => (r.ok ? r.json() : null))
      .then((j) => { if (j && /^https:\/\//.test(j.server || '')) q.set('server', j.server); })
      .catch(() => {})
      .finally(loadApp);
  }

  const frameOf = (m) => (m === 'web' ? '' : m);
  function tellApp(m) {
    try { app.contentWindow.postMessage({ source: 'sbada-host', type: 'frame', value: frameOf(m) }, location.origin); } catch (e) { /* 무시 */ }
  }
  app.addEventListener('load', () => { tellApp(mode); try { app.contentWindow.focus(); } catch (e) { /* 무시 */ } });
  // 앱(Flutter)이 다 켜지면 'ready' 를 보낸다 → 지금 모양을 다시 알려 준다
  window.addEventListener('message', (e) => {
    if (e.origin === location.origin && e.data && e.data.source === 'sbada-app' && e.data.type === 'ready') tellApp(mode);
  });

  // ── 기기 틀 크기: 위 막대 아래 공간에 맞춰 키우고 줄인다 ──
  function frameScale(m) {
    const f = FRAME[m]; if (!f) return 1;
    const barH = body.classList.contains('fs') ? 0 : 64;
    const pad = Math.max(18, Math.min(window.innerWidth, window.innerHeight) * 0.03);
    const s = Math.min((window.innerHeight - barH - pad * 2) / f.h, (window.innerWidth - pad * 2) / f.w);
    return Math.max(0.3, Math.min(1, s));
  }
  function fit() {
    if (mode === 'web' || small()) return;
    if (hasGsap) gsap.set(device, { scale: frameScale(mode) }); else device.style.transform = `scale(${frameScale(mode)})`;
  }

  function applyMode(m) {
    MODES.forEach((x) => body.classList.toggle('mode-' + x, x === m));
    buttons.forEach((b) => b.setAttribute('aria-selected', String(b.dataset.mode === m)));
  }

  // ── 알약: 고른 버튼 아래로 '쫀득하게' 미끄러진다(앞 알약은 탄성, 뒤 알약은 늦게 따라와 goo 필터로 늘어나 보임) ──
  function moveBlob(m, instant) {
    const btn = buttons.find((b) => b.dataset.mode === m);
    const x = btn.offsetLeft - 4, w = btn.offsetWidth;
    if (!hasGsap || instant) {
      [blob, trail].forEach((el) => {
        if (hasGsap) gsap.set(el, { x, width: w }); else { el.style.width = w + 'px'; el.style.transform = `translateX(${x}px)`; }
      });
      return;
    }
    gsap.to(blob, { x, width: w, duration: 0.9, ease: 'elastic.out(1.15, 0.42)' });
    gsap.to(trail, { x, width: w, duration: 1.1, delay: 0.07, ease: 'elastic.out(1, 0.5)' });
    // 출발할 때 납작하게 눌렸다가 튕겨 오르는 느낌
    gsap.fromTo(blob, { scaleY: 0.72, scaleX: 1.16 }, { scaleY: 1, scaleX: 1, duration: 0.8, ease: 'elastic.out(1.4, 0.35)' });
  }

  // ── 기기 전환 애니메이션 ──
  let busy = false;
  function popIn(m, tl) {
    // 기기가 아래에서 탄성 있게 튀어 오르고, 옆 버튼 · 상태 표시줄이 차례로 톡톡
    const s = frameScale(m);
    tl.fromTo(device,
      { autoAlpha: 0, y: 140, rotation: m === 'phone' ? -7 : -3, scale: s * 0.78 },
      { autoAlpha: 1, y: 0, rotation: 0, scale: s, duration: 1.15, ease: 'elastic.out(1, 0.55)' })
      .fromTo('.btn-side', { scaleY: 0 }, { scaleY: 1, duration: 0.5, stagger: 0.05, ease: 'back.out(3)', clearProps: 'transform' }, '-=0.85')
      .fromTo(['.island', '.cam', '.status .time', '.status .icons', '.home-bar'],
        { autoAlpha: 0, y: -8 }, { autoAlpha: 1, y: 0, duration: 0.4, stagger: 0.06, ease: 'back.out(2.5)', clearProps: 'transform,opacity,visibility' }, '-=0.8');
  }
  function switchTo(m) {
    if (m === mode || busy) return;
    try { localStorage.setItem('sbada.viewMode', m); } catch (e) { /* 무시 */ }
    moveBlob(m);
    const from = mode;
    if (!hasGsap) { mode = m; applyMode(m); tellApp(m); fit(); return; }
    busy = true;
    const tl = gsap.timeline({ onComplete: () => { busy = false; try { app.contentWindow.focus(); } catch (e) { /* 무시 */ } } });
    // 1) 지금 모양이 빠진다: 웹은 살짝 눌려 사라지고, 기기는 기울며 떨어진다
    if (from === 'web') tl.to(device, { scale: 0.94, autoAlpha: 0, duration: 0.26, ease: 'power2.in' });
    else tl.to(device, { y: 90, rotation: 5, scale: frameScale(from) * 0.82, autoAlpha: 0, duration: 0.38, ease: 'back.in(1.7)' });
    // 2) 모양을 바꾸고 앱에 알린다(새로고침 없음)
    tl.add(() => {
      mode = m; applyMode(m); tellApp(m);
      gsap.set(device, { clearProps: 'transform,opacity,visibility' });
    });
    // 3) 새 모양이 들어온다: 기기는 튀어 오르고, 웹은 살짝 튕기며 펼쳐진다
    if (m === 'web') {
      tl.fromTo(device, { autoAlpha: 0, scale: 0.955, y: 26 },
        { autoAlpha: 1, scale: 1, y: 0, duration: 0.85, ease: 'elastic.out(1, 0.7)', clearProps: 'transform' });
    } else {
      popIn(m, tl);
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
      gsap.to(seg, { x: dx * 0.1, y: dy * 0.3, duration: 0.45, ease: 'power3.out' });
    });
    seg.addEventListener('pointerleave', () => gsap.to(seg, { x: 0, y: 0, duration: 0.9, ease: 'elastic.out(1.2, 0.35)' }));
  }

  // ── 처음 모양 ──
  applyMode(mode);
  moveBlob(mode, true);
  fit();
  if (hasGsap) {
    gsap.from('.topbar', { y: -70, duration: 0.8, ease: 'elastic.out(1, 0.7)' });
    if (mode === 'web') gsap.from(device, { autoAlpha: 0, y: 24, duration: 0.6, ease: 'power2.out', delay: 0.1, clearProps: 'transform' });
    else { const tl = gsap.timeline({ delay: 0.1 }); popIn(mode, tl); }
  }
  window.addEventListener('resize', () => {
    if (small() && mode !== 'web') { mode = 'web'; applyMode('web'); tellApp('web'); if (hasGsap) gsap.set(device, { clearProps: 'all' }); }
    fit();
    moveBlob(mode, true);
  });
  document.fonts && document.fonts.ready.then(() => moveBlob(mode, true));

  // ── 상태 표시줄 시계 · 날짜(실제 시각) ──
  const time = document.getElementById('time');
  const date = document.getElementById('date');
  const DAYS = ['일', '월', '화', '수', '목', '금', '토'];
  function tick() {
    const d = new Date();
    time.textContent = `${d.getHours() % 12 || 12}:${String(d.getMinutes()).padStart(2, '0')}`;
    date.textContent = `${d.getMonth() + 1}월 ${d.getDate()}일 (${DAYS[d.getDay()]})`;
  }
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
