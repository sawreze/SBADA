import 'package:flutter/material.dart';

import '../services/app_services.dart';
import '../theme/app_theme.dart';
import '../widgets/glass.dart';
import '../widgets/pointer_shield.dart';
import '../widgets/web_layout.dart';
import 'chat_list_screen.dart';
import 'feed_screen.dart';
import 'map_screen.dart';
import 'notifications_screen.dart';
import 'profile_screen.dart';
import 'register_item_screen.dart';
import '../widgets/expand_route.dart';

/// 하단 탭 4개(떠 있는 유리 탭바): 홈 · 동네지도 · 채팅 · 계정정보
///  - 내 물건 · 알림 · 교환 요청은 '계정정보'와 홈의 알림 종에서 연다.
class HomeShell extends StatefulWidget {
  const HomeShell({super.key, required this.services});

  final AppServices services;

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;

  /// 한 번이라도 연 탭만 만든다(앱 시작 때 지도 WebView 까지 한꺼번에 만들지 않게 — 시작 렉 줄이기)
  final Set<int> _opened = {0};
  late final List<Widget> _pages;
  late final List<GlassTab> _tabs;

  /// 웹 넓은 화면: 탭마다 따로 쓰는 화면 쌓기(상세 · 채팅이 왼쪽 메뉴를 가리지 않고 가운데 칸 안에서 열린다)
  final List<GlobalKey<NavigatorState>> _navKeys = List.generate(4, (_) => GlobalKey<NavigatorState>());

  @override
  void initState() {
    super.initState();
    final s = widget.services;
    s.startRealtime();
    s.push.opened.addListener(_onPushOpened);
    // 웹: 로그인 뒤 화면이 떠 있음을 바깥 칸(WebFrame)에 알린다(그려지는 중에 바꾸지 않게 한 박자 뒤에)
    WidgetsBinding.instance.addPostFrameCallback((_) => WebLayout.shellActive.value = true);
    _pages = [
      FeedScreen(services: s),
      MapScreen(services: s),
      ChatListScreen(services: s),
      ProfileScreen(services: s),
    ];
    _tabs = [
      const GlassTab(Icons.home_outlined, Icons.home_rounded, '홈'),
      const GlassTab(Icons.map_outlined, Icons.map_rounded, '동네지도'),
      GlassTab(Icons.chat_bubble_outline_rounded, Icons.chat_bubble_rounded, '채팅', badge: s.unreadChats),
      const GlassTab(Icons.person_outline_rounded, Icons.person_rounded, '계정정보'),
    ];
  }

  @override
  void dispose() {
    widget.services.push.opened.removeListener(_onPushOpened);
    WidgetsBinding.instance.addPostFrameCallback((_) => WebLayout.shellActive.value = false);
    super.dispose();
  }

  /// 푸시 알림을 눌러 앱이 열렸을 때: 채팅이면 채팅 탭, 그 밖에는 알림함(교환이면 받은 요청 칸)
  void _onPushOpened() {
    final data = widget.services.push.opened.value;
    if (data == null || !mounted) return;
    widget.services.push.opened.value = null;
    final type = '${data['type'] ?? ''}';
    if (type == 'CHAT_MESSAGE' || data['roomId'] != null) {
      _select(2);
      return;
    }
    Navigator.of(context).push(appRoute<void>(
      builder: (_) => NotificationsScreen(services: widget.services, initialTab: type == 'EXCHANGE_REQUESTED' ? 1 : 0),
    ));
  }

  Future<void> _register() async {
    // 웹 넓은 화면: 홈 칸으로 옮겨서 그 안에서 연다
    final wide = WebLayout.isWide(context);
    if (wide && _index != 0) _select(0);
    final nav = wide ? (_navKeys[0].currentState ?? Navigator.of(context)) : Navigator.of(context);
    final created = await nav.push<bool>(
      appRoute(builder: (_) => RegisterItemScreen(services: widget.services)),
    );
    if (created == true) widget.services.itemsChanged.value++;
  }

  void _select(int i) {
    final s = widget.services;
    setState(() {
      _index = i;
      _opened.add(i);
    });
    if (i == 2) s.chatsChanged.value++; // 채팅 탭을 열 때마다 목록을 새로 읽는다
    s.refreshBadges();
  }

  /// 웹 넓은 화면 · 아이패드의 탭 한 칸: 자기 화면 쌓기(Navigator)로 메뉴 옆 공간을 꽉 채운다.
  /// 상세 · 채팅방처럼 다음 화면은 appRoute 가 가운데 카드(WebPage)로 감싼다.
  Widget _wideTab(int i) {
    return ColoredBox(
      color: Sb.base,
      child: Navigator(
        key: _navKeys[i],
        onGenerateRoute: (_) => MaterialPageRoute<void>(builder: (_) => _pages[i]),
      ),
    );
  }

  Widget _buildWide(BuildContext context, {required bool compact}) {
    return Scaffold(
      backgroundColor: Sb.base,
      body: Row(children: [
        WebSideBar(tabs: _tabs, index: _index, onTap: _select, onRegister: _register, compact: compact),
        Expanded(
          child: IndexedStack(index: _index, children: [
            for (var i = 0; i < _pages.length; i++)
              _opened.contains(i) ? TickerMode(enabled: i == _index, child: _wideTab(i)) : const SizedBox.shrink(),
          ]),
        ),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    // 2026-11-30 웹 · 아이패드: 아래 탭바 대신 왼쪽 메뉴(넓으면 글자 메뉴, 아이패드 · 중간 폭은 아이콘 메뉴)
    switch (WebLayout.shellMode(context)) {
      case ShellMode.wide:
        return _buildWide(context, compact: false);
      case ShellMode.rail:
        return _buildWide(context, compact: true);
      case ShellMode.mobile:
        break;
    }
    return Scaffold(
      // 목록이 유리 탭바 뒤로 비쳐 보이도록 몸통을 탭바 아래까지 늘린다
      extendBody: true,
      // 안 보이는 탭은 TickerMode 로 멈춘다: 애니메이션 · 동네지도 WebView(핀 빛 회전)가 뒤에서 계속 돌며
      // CPU 를 쓰던 문제(홈에 있어도 지도 프로세스가 약 39%) 해결. 상태(스크롤 위치 등)는 IndexedStack 이 그대로 기억
      body: IndexedStack(index: _index, children: [
        for (var i = 0; i < _pages.length; i++)
          _opened.contains(i) ? TickerMode(enabled: i == _index, child: _pages[i]) : const SizedBox.shrink(),
      ]),
      floatingActionButton: _index == 0
          ? Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: GlassFab(label: '물건 올리기', icon: Icons.add_rounded, onPressed: _register),
            )
          : null,
      floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
      // 웹에서 동네지도(iframe) 위에 있어도 탭이 눌리게 덮개를 깐다(pointer_shield.dart)
      bottomNavigationBar: PointerShield(child: GlassTabBar(tabs: _tabs, index: _index, onTap: _select)),
    );
  }
}
