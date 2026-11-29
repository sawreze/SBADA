import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 서버 주소는 실행 명령에서 받는다(10장 2.5):
///   flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8097
/// Android 에뮬레이터의 10.0.2.2 는 개발 PC 의 127.0.0.1 로 이어진다.
///
/// 웹에서 쓰는 특별한 값
///  - ORIGIN : '이 웹 화면을 내려 준 서버'(같은 주소)를 쓴다 → http://맥IP:8097/app/ (폰으로_보기.command)
///  - RUNTIME: 2026-11-29 사용자 요청(Vercel 배포). 화면은 Vercel, 서버는 맥(터널 주소가 켤 때마다 바뀜)이라
///             주소창의 ?server=https://xxx.trycloudflare.com 으로 서버를 받고 브라우저에 기억한다.
///             (웹배포_서버_공유.command 가 이 링크를 만들어 준다)
class AppConfig {
  static const _apiBaseUrlDefine = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://10.0.2.2:8097',
  );
  static const _prefKey = 'runtime_server_url';

  /// 웹 시연 페이지의 '휴대폰' 모드(휴대폰 틀 안에서 도는 중)인지. 주소의 ?phone=1 로 시작하고,
  /// 그 뒤로는 시연 페이지가 보내는 메시지(host_bridge)로 바뀐다. 켜지면 iOS 디자인 + 상태 표시줄 자리 비우기.
  /// 2026-11-30 사용자 요청
  static final ValueNotifier<bool> phoneFrame =
      ValueNotifier(kIsWeb && Uri.base.queryParameters['phone'] == '1');

  /// 서버 주소(끝에 / 없음). 앱 시작 때 [load] 가 RUNTIME 값을 채운다.
  static String apiBaseUrl =
      kIsWeb && _apiBaseUrlDefine == 'ORIGIN' ? Uri.base.origin : _apiBaseUrlDefine;

  /// RUNTIME 빌드인데 서버 주소를 아직 못 받았으면 true(안내 문구용)
  static bool get missingRuntimeServer => _apiBaseUrlDefine == 'RUNTIME' && apiBaseUrl == 'RUNTIME';

  /// main() 에서 한 번 부른다. RUNTIME 빌드가 아니면 아무것도 안 한다.
  static Future<void> load() async {
    if (_apiBaseUrlDefine != 'RUNTIME') return;
    final fromLink = normalizeServer(Uri.base.queryParameters['server']);
    try {
      final prefs = await SharedPreferences.getInstance();
      if (fromLink != null) {
        await prefs.setString(_prefKey, fromLink);
        apiBaseUrl = fromLink;
        return;
      }
      final saved = normalizeServer(prefs.getString(_prefKey));
      if (saved != null) apiBaseUrl = saved;
    } catch (_) {
      if (fromLink != null) apiBaseUrl = fromLink;
    }
  }

  /// 'https://abc.trycloudflare.com/' → 'https://abc.trycloudflare.com'. http(s) 주소가 아니면 null.
  @visibleForTesting
  static String? normalizeServer(String? raw) {
    if (raw == null) return null;
    final uri = Uri.tryParse(raw.trim());
    if (uri == null || !(uri.scheme == 'https' || uri.scheme == 'http') || uri.host.isEmpty) return null;
    return Uri(scheme: uri.scheme, host: uri.host, port: uri.hasPort ? uri.port : null).toString();
  }

  /// http → ws, https → wss
  static String get wsUrl => '${apiBaseUrl.replaceFirst(RegExp('^http'), 'ws')}/ws';

  /// 서버가 돌려준 '/api/images/3' 같은 경로를 전체 주소로 바꾼다.
  static String imageUrl(String? path) {
    if (path == null || path.isEmpty) return '';
    if (path.startsWith('http')) return path;
    return '$apiBaseUrl$path';
  }
}
