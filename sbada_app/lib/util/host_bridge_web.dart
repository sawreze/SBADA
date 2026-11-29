import 'dart:js_interop';

import 'package:web/web.dart' as web;

/// 웹: 같은 사이트의 시연 페이지(부모 창)가 보낸 postMessage 만 받는다.
///  보내는 모양: {source: 'sbada-host', type: 'frame', value: 'phone' | 'tablet' | ''}
void listenHost(void Function(String type, Object? value) onMessage) {
  web.window.addEventListener(
    'message',
    (web.MessageEvent e) {
      if (e.origin != web.window.location.origin) return; // 다른 사이트가 보낸 건 무시
      final data = e.data.dartify();
      if (data is Map && data['source'] == 'sbada-host') {
        onMessage('${data['type']}', data['value']);
      }
    }.toJS,
  );
  // 준비됐다고 알린다 → 시연 페이지가 지금 모양(웹/휴대폰)을 다시 보내 준다(앱이 늦게 켜져 메시지를 놓친 경우 대비)
  web.window.parent?.postMessage({'source': 'sbada-app', 'type': 'ready'}.jsify(), web.window.location.origin.toJS);
}
