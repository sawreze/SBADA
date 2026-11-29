import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../config.dart';

/// 아이폰(iOS)일 때만 켜는 디자인(리퀴드 글래스 · 펼쳐지는 화면 전환 · 눌림 효과 · 햅틱).
/// 안드로이드는 지금 모습 그대로 둔다.
///
/// 웹 테스트 화면에서 iOS 모양을 미리 보려면 주소 뒤에 ?ios=1 을 붙인다(http://127.0.0.1:8097/app/?ios=1).
/// 아이폰 사파리로 웹 화면을 열면 자동으로 iOS 모양.
class Apple {
  Apple._();

  static bool _webPreview = false;

  /// main() 에서 한 번 부른다
  static void init() {
    // 웹: 주소에 ?ios=1 이 있거나, 아이폰 사파리로 열었으면 iOS 디자인(?ios=0 이면 끔)
    if (kIsWeb) {
      final q = Uri.base.queryParameters['ios'];
      _webPreview = q == '1' || (q != '0' && defaultTargetPlatform == TargetPlatform.iOS);
    }
  }

  /// 테스트에서 iOS 모양을 강제로 켤 때
  @visibleForTesting
  static bool? debugOverride;

  /// 웹 시연 페이지의 '휴대폰 · 아이패드' 모드(기기 틀 안)에서도 iOS 디자인으로 보여 준다(2026-11-30)
  static bool get on =>
      debugOverride ??
      (_webPreview || AppConfig.inDeviceFrame || (!kIsWeb && defaultTargetPlatform == TargetPlatform.iOS));

  /// 가벼운 '톡' 진동(탭 이동 · 선택)
  static void tick() {
    if (on) HapticFeedback.selectionClick();
  }

  /// 조금 더 또렷한 진동(찜 · 완료)
  static void tap() {
    if (on) HapticFeedback.lightImpact();
  }
}
