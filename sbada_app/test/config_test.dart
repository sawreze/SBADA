import 'package:flutter_test/flutter_test.dart';
import 'package:sbada/config.dart';

/// 2026-11-29 Vercel 배포: 링크의 ?server= 값을 서버 주소로 바꾸는 규칙
void main() {
  test('서버 주소: 끝의 / · 경로 · 물음표 뒤는 떼고 주소만 남긴다', () {
    expect(AppConfig.normalizeServer('https://abc-def.trycloudflare.com/'), 'https://abc-def.trycloudflare.com');
    expect(AppConfig.normalizeServer(' https://abc.trycloudflare.com/api?x=1 '), 'https://abc.trycloudflare.com');
    expect(AppConfig.normalizeServer('http://127.0.0.1:8097'), 'http://127.0.0.1:8097');
  });

  test('서버 주소: http(s) 가 아니거나 비어 있으면 무시', () {
    expect(AppConfig.normalizeServer(null), isNull);
    expect(AppConfig.normalizeServer(''), isNull);
    expect(AppConfig.normalizeServer('javascript:alert(1)'), isNull);
    expect(AppConfig.normalizeServer('abc.trycloudflare.com'), isNull);
  });
}
