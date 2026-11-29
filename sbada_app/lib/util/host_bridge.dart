/// 웹 시연 페이지(Vercel 의 index.html, '웹 | 휴대폰' 전환)와 앱(iframe 안)이 말을 주고받는 통로.
///  - 시연 페이지가 "휴대폰 틀 안이에요 / 밖이에요"를 알려 주면 앱이 다시 그리지 않고(새로고침 없이) 모양만 바꾼다.
///  - 앱(Android/iOS)에서는 아무것도 하지 않는다(host_bridge_io.dart).
/// 2026-11-30 사용자 요청: 웹 화면 + 휴대폰 시연 화면(GSAP 전환)
library;

export 'host_bridge_io.dart' if (dart.library.js_interop) 'host_bridge_web.dart';
