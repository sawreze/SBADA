import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../config.dart';
import '../theme/app_theme.dart';
import 'glass.dart';

/// 웹(브라우저)에서 화면 크기에 맞춘 모양 — 2026-11-30 사용자 요청: "웹으로 켰을 때 화면에 맞는 UI"
///  - 넓은 화면(가로 900 이상, 로그인 뒤): 왼쪽 메뉴 + 가운데 내용(읽기 좋은 폭). 상세 · 채팅 같은 다음 화면도 그 칸 안에서 열린다.
///  - 중간 폭(600~900) · 로그인 전 화면: 가운데 휴대폰 폭(480) 칸.
///  - 좁은 화면 · 휴대폰 시연 틀(?phone=1): 앱 모양 그대로. 틀 안에서는 상태 표시줄 · 홈 막대 자리를 비운다.
///  - 앱(Android/iOS)에서는 아무것도 바꾸지 않는다.
class WebLayout {
  WebLayout._();

  /// 왼쪽 메뉴 모양으로 바뀌는 가로 폭
  static const wideBreakpoint = 900.0;

  /// 가운데 내용 칸 최대 폭(목록 · 상세 · 채팅)
  static const contentMaxWidth = 760.0;

  /// 로그인 전 화면 · 중간 폭에서 쓰는 휴대폰 칸 폭
  static const phoneColumnWidth = 480.0;

  /// 휴대폰 시연 틀의 상태 표시줄(다이내믹 아일랜드) · 홈 막대 높이 — deploy/vercel/host.css 와 같은 값
  static const frameTop = 50.0;
  static const frameBottom = 20.0;

  /// 로그인 뒤 HomeShell 이 떠 있는지(HomeShell 이 켜고 끈다). 켜져 있고 넓으면 바깥 칸이 폭을 줄이지 않는다.
  static final ValueNotifier<bool> shellActive = ValueNotifier(false);

  /// 지금 화면이 '웹 넓은 화면' 모양인지
  static bool isWide(BuildContext context) =>
      kIsWeb && !AppConfig.phoneFrame.value && MediaQuery.sizeOf(context).width >= wideBreakpoint;
}

/// MaterialApp.builder 에서 앱 전체를 감싼다.
class WebFrame extends StatelessWidget {
  const WebFrame({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (!kIsWeb) return child;
    return ValueListenableBuilder<bool>(
      valueListenable: AppConfig.phoneFrame,
      builder: (context, phone, _) {
        if (phone) {
          // 휴대폰 틀 안: 틀이 그린 상태 표시줄 · 홈 막대 아래로 내용이 들어가지 않게 안전 영역을 준다
          final mq = MediaQuery.of(context);
          const extra = EdgeInsets.only(top: WebLayout.frameTop, bottom: WebLayout.frameBottom);
          return MediaQuery(
            data: mq.copyWith(padding: mq.padding + extra, viewPadding: mq.viewPadding + extra),
            child: child,
          );
        }
        return ValueListenableBuilder<bool>(
          valueListenable: WebLayout.shellActive,
          builder: (context, shell, _) {
            final mq = MediaQuery.of(context);
            final width = mq.size.width;
            if (width < 600 || (shell && width >= WebLayout.wideBreakpoint)) return child;
            // 로그인 전 화면 · 중간 폭: 가운데 휴대폰 폭 칸(양옆은 옅은 바탕)
            const w = WebLayout.phoneColumnWidth;
            return ColoredBox(
              color: Sb.bg,
              child: Center(
                child: Container(
                  width: w,
                  decoration: BoxDecoration(
                    border: Border.symmetric(vertical: BorderSide(color: Sb.line)),
                    boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.06), blurRadius: 30)],
                  ),
                  child: ClipRect(
                    child: MediaQuery(data: mq.copyWith(size: Size(w, mq.size.height)), child: child),
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }
}

/// 넓은 화면의 왼쪽 메뉴: 로고 · 탭 4개(알림 숫자) · 물건 올리기
class WebSideBar extends StatelessWidget {
  const WebSideBar({super.key, required this.tabs, required this.index, required this.onTap, required this.onRegister});

  final List<GlassTab> tabs;
  final int index;
  final ValueChanged<int> onTap;
  final VoidCallback onRegister;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 248,
      decoration: BoxDecoration(color: Sb.card, border: Border(right: BorderSide(color: Sb.line))),
      padding: const EdgeInsets.fromLTRB(18, 28, 18, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: Image.asset('assets/app_logo.png', width: 38, height: 38),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('쓰바다', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: Sb.navy)),
                Text('쓰던 물건으로 세상을 바꾸다', style: TextStyle(fontSize: 11.5, color: Sb.text3)),
              ]),
            ),
          ]),
          const SizedBox(height: 30),
          for (var i = 0; i < tabs.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: _SideItem(tab: tabs[i], selected: i == index, onTap: () => onTap(i)),
            ),
          const Spacer(),
          SizedBox(
            height: 50,
            child: FilledButton.icon(
              onPressed: onRegister,
              icon: const Icon(Icons.add_rounded),
              label: const Text('물건 올리기', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
              style: FilledButton.styleFrom(
                backgroundColor: Sb.blue,
                foregroundColor: Sb.onAccent,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SideItem extends StatelessWidget {
  const _SideItem({required this.tab, required this.selected, required this.onTap});

  final GlassTab tab;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final fg = selected ? Sb.navy : Sb.text2;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          height: 48,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(
            color: selected ? Sb.blue.withValues(alpha: 0.28) : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(children: [
            Icon(selected ? tab.selectedIcon : tab.icon, size: 22, color: fg),
            const SizedBox(width: 12),
            Expanded(
              child: Text(tab.label,
                  style: TextStyle(fontSize: 15, fontWeight: selected ? FontWeight.w700 : FontWeight.w500, color: fg)),
            ),
            if (tab.badge != null)
              ValueListenableBuilder<int>(
                valueListenable: tab.badge!,
                builder: (_, n, _) => n <= 0
                    ? const SizedBox.shrink()
                    : Container(
                        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                        decoration: BoxDecoration(color: Sb.red, borderRadius: BorderRadius.circular(10)),
                        child: Text(n > 99 ? '99+' : '$n',
                            style: const TextStyle(color: Colors.white, fontSize: 11.5, fontWeight: FontWeight.w700)),
                      ),
              ),
          ]),
        ),
      ),
    );
  }
}
