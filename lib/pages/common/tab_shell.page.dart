import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:picstouch_mobile/domain/models/timeline.model.dart';
import 'package:picstouch_mobile/domain/utils/event_stream.dart';
import 'package:picstouch_mobile/extensions/build_context_extensions.dart';
import 'package:picstouch_mobile/providers/auth.provider.dart';
import 'package:picstouch_mobile/providers/background_sync.provider.dart';
import 'package:picstouch_mobile/providers/haptic_feedback.provider.dart';
import 'package:picstouch_mobile/providers/infrastructure/album.provider.dart';
import 'package:picstouch_mobile/providers/infrastructure/memory.provider.dart';
import 'package:picstouch_mobile/providers/infrastructure/people.provider.dart';
import 'package:picstouch_mobile/providers/infrastructure/readonly_mode.provider.dart';
import 'package:picstouch_mobile/providers/search/search_input_focus.provider.dart';
import 'package:picstouch_mobile/providers/server_info.provider.dart';
import 'package:picstouch_mobile/providers/tab.provider.dart';
import 'package:picstouch_mobile/providers/timeline/multiselect.provider.dart' as timeline_multi;
import 'package:picstouch_mobile/providers/websocket.provider.dart';
import 'package:picstouch_mobile/routing/router.dart';
import 'package:picstouch_mobile/theme/picstouch_palette.dart';
import 'package:picstouch_mobile/widgets/common/picstouch_bottom_nav.dart';

@RoutePage()
class TabShellPage extends ConsumerStatefulWidget {
  const TabShellPage({super.key});

  @override
  ConsumerState<TabShellPage> createState() => _TabShellPageState();
}

class _TabShellPageState extends ConsumerState<TabShellPage> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final isAuthenticated = ref.read(authProvider).isAuthenticated;
      if (!isAuthenticated) return;

      ref.read(websocketProvider.notifier).connect();
      ref.read(serverInfoProvider.notifier).getServerInfo();

      // TabShell(베타 타임라인)은 앱 재시작/리줌이 아니면 초기 동기화가 안 돌 수 있어서,
      // 최초 로그인 직후에도 바로 타임라인이 채워지도록 백그라운드로 한 번 돌린다.
      final backgroundManager = ref.read(backgroundSyncProvider);
      unawaited(() async {
        await backgroundManager.syncLocal(full: true);
        await backgroundManager.syncRemote();
        await backgroundManager.hashAssets();
      }());
    });
  }

  @override
  Widget build(BuildContext context) {
    final isScreenLandscape = context.orientation == Orientation.landscape;
    final isReadonlyModeEnabled = ref.watch(readonlyModeProvider);

    final navigationDestinations = [
      NavigationDestination(
        label: 'photos'.tr(),
        icon: const Icon(Icons.photo_library_outlined),
        selectedIcon: const Icon(Icons.photo_library, color: PicstouchPalette.primary),
      ),
      NavigationDestination(
        label: 'search'.tr(),
        icon: const Icon(Icons.search_rounded),
        selectedIcon: const Icon(Icons.search, color: PicstouchPalette.primary),
        enabled: !isReadonlyModeEnabled,
      ),
      NavigationDestination(
        label: 'albums'.tr(),
        icon: const Icon(Icons.photo_album_outlined),
        selectedIcon: const Icon(Icons.photo_album_rounded, color: PicstouchPalette.primary),
        enabled: !isReadonlyModeEnabled,
      ),
      NavigationDestination(
        label: 'library'.tr(),
        icon: const Icon(Icons.space_dashboard_outlined),
        selectedIcon: const Icon(Icons.space_dashboard_rounded, color: PicstouchPalette.primary),
        enabled: !isReadonlyModeEnabled,
      ),
    ];

    Widget navigationRail(TabsRouter tabsRouter) {
      return NavigationRail(
        destinations: navigationDestinations
            .map((e) => NavigationRailDestination(icon: e.icon, label: Text(e.label), selectedIcon: e.selectedIcon))
            .toList(),
        onDestinationSelected: (index) => _onNavigationSelected(tabsRouter, index, ref),
        selectedIndex: tabsRouter.activeIndex,
        labelType: NavigationRailLabelType.all,
        groupAlignment: 0.0,
      );
    }

    return AutoTabsRouter(
      routes: [const MainTimelineRoute(), DriftSearchRoute(), const DriftAlbumsRoute(), const DriftLibraryRoute()],
      duration: const Duration(milliseconds: 600),
      transitionBuilder: (context, child, animation) => FadeTransition(opacity: animation, child: child),
      builder: (context, child) {
        final tabsRouter = AutoTabsRouter.of(context);
        final multiselectEnabled = ref.watch(timeline_multi.multiSelectProvider).isEnabled;
        return PopScope(
          canPop: tabsRouter.activeIndex == 0,
          onPopInvokedWithResult: (didPop, _) => !didPop ? tabsRouter.setActiveIndex(0) : null,
          child: Scaffold(
            extendBody: true,
            resizeToAvoidBottomInset: false,
            body: isScreenLandscape
                ? Row(
                    children: [
                      navigationRail(tabsRouter),
                      const VerticalDivider(),
                      Expanded(child: child),
                    ],
                  )
                : child,
            bottomNavigationBar: isScreenLandscape || multiselectEnabled
                ? null
                : PicstouchBottomNav(
                    destinations: navigationDestinations,
                    selectedIndex: tabsRouter.activeIndex,
                    onDestinationSelected: (index) => _onNavigationSelected(tabsRouter, index, ref),
                    showCameraButton: !isReadonlyModeEnabled,
                  ),
          ),
        );
      },
    );
  }
}

void _onNavigationSelected(TabsRouter router, int index, WidgetRef ref) {
  // On Photos page menu tapped
  if (router.activeIndex == 0 && index == 0) {
    EventStream.shared.emit(const ScrollToTopEvent());
  }

  if (index == 0) {
    ref.invalidate(driftMemoryFutureProvider);
  }

  // On Search page tapped
  if (router.activeIndex == 1 && index == 1) {
    ref.read(searchInputFocusProvider).requestFocus();
  }

  // Album page
  if (index == 2) {
    ref.read(remoteAlbumProvider.notifier).refresh();
  }

  // Library page
  if (index == 3) {
    ref.invalidate(localAlbumProvider);
    ref.invalidate(driftGetAllPeopleProvider);
  }

  ref.read(hapticFeedbackProvider.notifier).selectionClick();
  router.setActiveIndex(index);
  ref.read(tabProvider.notifier).state = TabEnum.values[index];
}
