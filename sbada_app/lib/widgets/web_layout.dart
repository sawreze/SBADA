import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../config.dart';
import '../theme/app_theme.dart';
import 'glass.dart';

/// 웹(브라우저) · 아이패드 시연 틀에서 화면 크기에 맞춘 모양 — 2026-11-30 사용자 요청
///  "웹으로 켰을 때 화면에 맞는 UI(화면 전체를 꽉 차게) + 아이패드 UI"
///
///  배치(로그인 뒤, HomeShell)
///   - wide  : 웹 가로 1100 이상 → 왼쪽 메뉴(248) + 나머지 전체. 홈 목록은 2~3칸 격자
///   - rail  : 가로 700~1100 · 아이패드 틀 → 아이콘 세로 메뉴(84) + 나머지 전체. 홈 목록은 2칸
///   - mobile: 그보다 좁거나 아이폰 틀 · 앱(Android/iOS 휴대폰) → 지금 모양(아래 탭바)
///  로그인 전(시작 · 로그인 · 가입 화면)
///   - 웹 가로 980 이상 → 왼쪽 민트 소개 판 + 오른쪽 앱 칸(520), 그 사이 폭은 민트 바탕 가운데 칸
///  상세 · 채팅방처럼 '다음 화면'(appRoute)은 넓은 곳에서 가운데 카드(최대 900)로 연다(WebPage)
enum ShellMode { mobile, rail, wide }

class WebLayout {
  WebLayout._();

  static const wideBreakpoint = 1100.0;
  static const railBreakpoint = 700.0;
  static const splitBreakpoint = 980.0;

  /// 로그인 전 화면의 앱 칸 폭
  static const appColumnWidth = 520.0;

  /// 다음 화면(상세 · 채팅방 등) 카드 최대 폭
  static const pageMaxWidth = 900.0;

  /// 기기 틀의 상태 표시줄 · 홈 막대 높이 — deploy/vercel/host.css 와 같은 값
  static EdgeInsets frameInsets(String frame) => switch (frame) {
        'phone' => const EdgeInsets.only(top: 50, bottom: 20),
        'tablet' => const EdgeInsets.only(top: 26, bottom: 18),
        _ => EdgeInsets.zero,
      };

  /// 로그인 뒤 HomeShell 이 떠 있는지(HomeShell 이 켜고 끈다)
  static final ValueNotifier<bool> shellActive = ValueNotifier(false);

  /// 로그인 뒤 배치
  static ShellMode shellMode(BuildContext context) {
    if (!kIsWeb || AppConfig.inPhoneFrame) return ShellMode.mobile;
    final w = MediaQuery.sizeOf(context).width;
    if (AppConfig.inTabletFrame) return w >= wideBreakpoint ? ShellMode.wide : ShellMode.rail;
    if (w >= wideBreakpoint) return ShellMode.wide;
    if (w >= railBreakpoint) return ShellMode.rail;
    return ShellMode.mobile;
  }

  static bool isWide(BuildContext context) => shellMode(context) != ShellMode.mobile;

  /// 목록 격자 칸 수(사용할 수 있는 가로 폭 기준)
  static int columnsFor(double width) {
    if (!kIsWeb) return 1;
    if (width >= 1180) return 3;
    if (width >= 700) return 2;
    return 1;
  }
}

/// MaterialApp.builder 에서 앱 전체를 감싼다.
class WebFrame extends StatelessWidget {
  const WebFrame({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (!kIsWeb) return child;
    return ValueListenableBuilder<String>(
      valueListenable: AppConfig.deviceFrame,
      builder: (context, frame, _) {
        var mq = MediaQuery.of(context);
        Widget app = child;
        if (frame.isNotEmpty) {
          // 기기 틀 안: 틀이 그린 상태 표시줄 · 홈 막대 아래로 내용이 들어가지 않게 안전 영역을 준다
          final extra = WebLayout.frameInsets(frame);
          mq = mq.copyWith(padding: mq.padding + extra, viewPadding: mq.viewPadding + extra);
          app = MediaQuery(data: mq, child: child);
          if (frame == 'phone') return app;
        }
        return ValueListenableBuilder<bool>(
          valueListenable: WebLayout.shellActive,
          builder: (context, shell, _) {
            final width = mq.size.width;
            if (width < 600) return app;
            if (shell && width >= WebLayout.railBreakpoint) return app; // 로그인 뒤: HomeShell 이 화면을 꽉 채운다
            const w = WebLayout.appColumnWidth;
            final column = SizedBox(
              width: w,
              child: ClipRect(child: MediaQuery(data: mq.copyWith(size: Size(w, mq.size.height)), child: child)),
            );
            final shadow = DecoratedBox(
              decoration: BoxDecoration(
                color: Sb.base,
                boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.10), blurRadius: 40)],
              ),
              child: column,
            );
            if (width >= WebLayout.splitBreakpoint && frame.isEmpty) {
              // 넓은 웹: 왼쪽 소개 판 + 오른쪽 앱 칸 → 화면 전체를 채운다
              return Row(children: [const Expanded(child: _BrandPanel()), shadow]);
            }
            return DecoratedBox(
              decoration: const BoxDecoration(gradient: _BrandPanel.gradient),
              child: Center(child: shadow),
            );
          },
        );
      },
    );
  }
}

/// 로그인 전 넓은 웹 화면의 왼쪽 소개 판(민트)
class _BrandPanel extends StatelessWidget {
  const _BrandPanel();

  static const gradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFE9FBF1), Color(0xFFB9F0D2), Color(0xFF83E8B1)],
  );
  static const ink = Color(0xFF10241A);

  @override
  Widget build(BuildContext context) {
    final h = MediaQuery.sizeOf(context).height;
    // Navigator 바깥(MaterialApp.builder)이라 Material 이 없다 → 글자에 노란 밑줄이 생기지 않게 깔아 준다
    return Material(
      type: MaterialType.transparency,
      child: DecoratedBox(
      decoration: const BoxDecoration(gradient: gradient),
      child: LayoutBuilder(
        builder: (context, c) => Padding(
          padding: EdgeInsets.symmetric(horizontal: c.maxWidth * 0.08, vertical: 40),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Row(children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Image.asset('assets/app_logo.png', width: 48, height: 48),
                ),
                const SizedBox(width: 12),
                const Text('쓰바다', style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800, color: ink)),
              ]),
              SizedBox(height: h * 0.04),
              const Text('쓰던 물건으로\n세상을 바꾸다',
                  style: TextStyle(fontSize: 44, height: 1.2, fontWeight: FontWeight.w800, color: ink, letterSpacing: -1)),
              const SizedBox(height: 16),
              const Text('사진 한 장이면 AI가 중고 시세로 값을 매겨 주고,\n비슷한 값의 물건을 가진 이웃과 바로 바꿀 수 있어요.',
                  style: TextStyle(fontSize: 17, height: 1.6, color: Color(0xFF3A5246))),
              SizedBox(height: h * 0.04),
              const _Feature('📸', '사진 한 장으로 AI 가격 분석', '새 제품 가격에서 얼마나 내려왔는지 이유까지'),
              const _Feature('🔄', '비슷한 가격대 자동 매칭', '값이 조금 다르면 추가요금으로 맞춰요'),
              const _Feature('🚚', '채팅 안에서 끝까지', '수락 → 결제 → 운송장 → 배송 → 후기'),
              SizedBox(height: h * 0.03),
              // 시연 계정 안내(오른쪽 앱 칸에서 '이메일로 로그인')
              Container(
                padding: const EdgeInsets.fromLTRB(16, 14, 18, 14),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.7),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.white),
                ),
                child: const Row(mainAxisSize: MainAxisSize.min, children: [
                  Text('🔑', style: TextStyle(fontSize: 20)),
                  SizedBox(width: 12),
                  Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                    Text('시연 계정으로 둘러보기', style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700, color: ink)),
                    SizedBox(height: 2),
                    Text('demo@sbada.test  ·  sbada1234', style: TextStyle(fontSize: 14, color: Color(0xFF3A5246))),
                  ]),
                ]),
              ),
            ],
          ),
        ),
      ),
      ),
    );
  }
}

class _Feature extends StatelessWidget {
  const _Feature(this.emoji, this.title, this.sub);

  final String emoji, title, sub;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(children: [
        Container(
          width: 44,
          height: 44,
          alignment: Alignment.center,
          decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.75), borderRadius: BorderRadius.circular(12)),
          child: Text(emoji, style: const TextStyle(fontSize: 22)),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: _BrandPanel.ink)),
            Text(sub, style: const TextStyle(fontSize: 13.5, color: Color(0xFF4A6255))),
          ]),
        ),
      ]),
    );
  }
}

/// '다음 화면'(appRoute) 감싸기: 넓은 곳에서는 가운데 카드(최대 900)로, 좁으면 그대로.
class WebPage extends StatelessWidget {
  const WebPage({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (!kIsWeb) return child;
    return LayoutBuilder(builder: (context, c) {
      if (c.maxWidth <= WebLayout.pageMaxWidth + 80) return child;
      const w = WebLayout.pageMaxWidth;
      final mq = MediaQuery.of(context);
      return ColoredBox(
        color: Sb.bg,
        child: Center(
          child: Container(
            width: w,
            decoration: BoxDecoration(
              color: Sb.base,
              border: Border.symmetric(vertical: BorderSide(color: Sb.line)),
              boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 24)],
            ),
            child: MediaQuery(data: mq.copyWith(size: Size(w, mq.size.height)), child: child),
          ),
        ),
      );
    });
  }
}

/// 목록을 격자로: 칸 수가 1이면 [single] 그대로, 아니면 n칸씩 한 줄(높이가 달라도 위로 맞춤)
Widget adaptiveItemSliver({
  required int count,
  required IndexedWidgetBuilder itemBuilder,
  required Widget single,
}) {
  return SliverLayoutBuilder(builder: (context, c) {
    final cols = WebLayout.columnsFor(c.crossAxisExtent);
    if (cols == 1) return single;
    final rows = (count + cols - 1) ~/ cols;
    return SliverPadding(
      padding: const EdgeInsets.fromLTRB(12, 4, 12, 0),
      sliver: SliverList.builder(
        itemCount: rows,
        itemBuilder: (context, r) => Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (var j = 0; j < cols; j++)
              Expanded(
                child: r * cols + j < count
                    ? Padding(
                        padding: const EdgeInsets.all(6),
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: Sb.card,
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(color: Sb.line),
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(18),
                            child: itemBuilder(context, r * cols + j),
                          ),
                        ),
                      )
                    : const SizedBox.shrink(),
              ),
          ],
        ),
      ),
    );
  });
}

/// 넓은 화면의 왼쪽 메뉴: 로고 · 탭 4개(알림 숫자) · 물건 올리기.
/// [compact] 면 아이콘 세로 메뉴(아이패드 · 중간 폭).
class WebSideBar extends StatelessWidget {
  const WebSideBar({
    super.key,
    required this.tabs,
    required this.index,
    required this.onTap,
    required this.onRegister,
    this.compact = false,
  });

  final List<GlassTab> tabs;
  final int index;
  final ValueChanged<int> onTap;
  final VoidCallback onRegister;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    final bottom = MediaQuery.paddingOf(context).bottom;
    if (compact) {
      return Container(
        width: 84,
        decoration: BoxDecoration(color: Sb.card, border: Border(right: BorderSide(color: Sb.line))),
        padding: EdgeInsets.fromLTRB(8, top + 20, 8, bottom + 20),
        child: Column(children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(11),
            child: Image.asset('assets/app_logo.png', width: 40, height: 40),
          ),
          const SizedBox(height: 26),
          for (var i = 0; i < tabs.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: _RailItem(tab: tabs[i], selected: i == index, onTap: () => onTap(i)),
            ),
          const Spacer(),
          Tooltip(
            message: '물건 올리기',
            child: SizedBox(
              width: 56,
              height: 56,
              child: FilledButton(
                onPressed: onRegister,
                style: FilledButton.styleFrom(
                  padding: EdgeInsets.zero,
                  backgroundColor: Sb.blue,
                  foregroundColor: Sb.onAccent,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                ),
                child: const Icon(Icons.add_rounded, size: 28),
              ),
            ),
          ),
        ]),
      );
    }
    return Container(
      width: 248,
      decoration: BoxDecoration(color: Sb.card, border: Border(right: BorderSide(color: Sb.line))),
      padding: EdgeInsets.fromLTRB(18, top + 28, 18, bottom + 24),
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

class _Badge extends StatelessWidget {
  const _Badge(this.badge);

  final ValueNotifier<int>? badge;

  @override
  Widget build(BuildContext context) {
    if (badge == null) return const SizedBox.shrink();
    return ValueListenableBuilder<int>(
      valueListenable: badge!,
      builder: (_, n, _) => n <= 0
          ? const SizedBox.shrink()
          : Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1.5),
              decoration: BoxDecoration(color: Sb.red, borderRadius: BorderRadius.circular(10)),
              child: Text(n > 99 ? '99+' : '$n',
                  style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w700)),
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
            _Badge(tab.badge),
          ]),
        ),
      ),
    );
  }
}

class _RailItem extends StatelessWidget {
  const _RailItem({required this.tab, required this.selected, required this.onTap});

  final GlassTab tab;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final fg = selected ? Sb.navy : Sb.text2;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: SizedBox(
          width: 68,
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Stack(clipBehavior: Clip.none, children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                width: 56,
                height: 34,
                decoration: BoxDecoration(
                  color: selected ? Sb.blue.withValues(alpha: 0.35) : Colors.transparent,
                  borderRadius: BorderRadius.circular(17),
                ),
                child: Icon(selected ? tab.selectedIcon : tab.icon, size: 22, color: fg),
              ),
              Positioned(right: -2, top: -4, child: _Badge(tab.badge)),
            ]),
            const SizedBox(height: 4),
            Text(tab.label,
                style: TextStyle(fontSize: 11.5, fontWeight: selected ? FontWeight.w700 : FontWeight.w500, color: fg)),
            const SizedBox(height: 4),
          ]),
        ),
      ),
    );
  }
}
