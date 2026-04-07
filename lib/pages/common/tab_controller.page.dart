import 'package:auto_route/auto_route.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:picstouch_mobile/extensions/build_context_extensions.dart';
import 'package:picstouch_mobile/providers/album/album.provider.dart';
import 'package:picstouch_mobile/providers/asset.provider.dart';
import 'package:picstouch_mobile/providers/asset_viewer/scroll_notifier.provider.dart';
import 'package:picstouch_mobile/providers/haptic_feedback.provider.dart';
import 'package:picstouch_mobile/providers/multiselect.provider.dart';
import 'package:picstouch_mobile/providers/search/search_input_focus.provider.dart';
import 'package:picstouch_mobile/providers/server_info.provider.dart';
import 'package:picstouch_mobile/providers/tab.provider.dart';
import 'package:picstouch_mobile/providers/websocket.provider.dart';
import 'package:picstouch_mobile/routing/router.dart';
import 'package:picstouch_mobile/theme/picstouch_palette.dart';
import 'package:picstouch_mobile/widgets/common/picstouch_bottom_nav.dart';
import 'package:logging/logging.dart';

@RoutePage()
class TabControllerPage extends HookConsumerWidget {
  const TabControllerPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final log = Logger('TabControllerPage');
    useEffect(() {
      Future.microtask(() {
        log.info('[BOOT] TabControllerPage init -> websocket connect');
        ref.read(websocketProvider.notifier).connect();
        ref.read(serverInfoProvider.notifier).getServerInfo();
      });
      return null;
    }, const []);

    final isRefreshingAssets = ref.watch(assetProvider);
    final isRefreshingRemoteAlbums = ref.watch(isRefreshingRemoteAlbumProvider);
    final isScreenLandscape = MediaQuery.orientationOf(context) == Orientation.landscape;

    Widget buildIcon({required Widget icon, required bool isProcessing}) {
      if (!isProcessing) return icon;
      return Stack(
        alignment: Alignment.center,
        clipBehavior: Clip.none,
        children: [
          icon,
          Positioned(
            right: -18,
            child: SizedBox(
              height: 20,
              width: 20,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                valueColor: AlwaysStoppedAnimation<Color>(context.primaryColor),
              ),
            ),
          ),
        ],
      );
    }

    void onNavigationSelected(TabsRouter router, int index) {
      // On Photos page menu tapped
      if (router.activeIndex == 0 && index == 0) {
        scrollToTopNotifierProvider.scrollToTop();
      }

      // On Search page tapped
      if (router.activeIndex == 1 && index == 1) {
        ref.read(searchInputFocusProvider).requestFocus();
      }

      ref.read(hapticFeedbackProvider.notifier).selectionClick();
      router.setActiveIndex(index);
      ref.read(tabProvider.notifier).state = TabEnum.values[index];
    }

    final navigationDestinations = [
      NavigationDestination(
        label: 'photos'.tr(),
        icon: const Icon(Icons.photo_library_outlined),
        selectedIcon: buildIcon(
          isProcessing: isRefreshingAssets,
          icon: const Icon(Icons.photo_library, color: PicstouchPalette.primary),
        ),
      ),
      NavigationDestination(
        label: 'search'.tr(),
        icon: const Icon(Icons.search_rounded),
        selectedIcon: const Icon(Icons.search, color: PicstouchPalette.primary),
      ),
      NavigationDestination(
        label: 'albums'.tr(),
        icon: const Icon(Icons.photo_album_outlined),
        selectedIcon: buildIcon(
          isProcessing: isRefreshingRemoteAlbums,
          icon: const Icon(Icons.photo_album_rounded, color: PicstouchPalette.primary),
        ),
      ),
      NavigationDestination(
        label: 'library'.tr(),
        icon: const Icon(Icons.space_dashboard_outlined),
        selectedIcon: buildIcon(
          isProcessing: isRefreshingAssets,
          icon: const Icon(Icons.space_dashboard_rounded, color: PicstouchPalette.primary),
        ),
      ),
    ];

    Widget bottomNavigationBar(TabsRouter tabsRouter, {required bool enableCamera}) {
      return PicstouchBottomNav(
        destinations: navigationDestinations,
        selectedIndex: tabsRouter.activeIndex,
        onDestinationSelected: (index) => onNavigationSelected(tabsRouter, index),
        showCameraButton: enableCamera,
      );
    }

    Widget navigationRail(TabsRouter tabsRouter) {
      return NavigationRail(
        destinations: navigationDestinations
            .map((e) => NavigationRailDestination(icon: e.icon, label: Text(e.label), selectedIcon: e.selectedIcon))
            .toList(),
        onDestinationSelected: (index) => onNavigationSelected(tabsRouter, index),
        selectedIndex: tabsRouter.activeIndex,
        labelType: NavigationRailLabelType.all,
        groupAlignment: 0.0,
      );
    }

    final multiselectEnabled = ref.watch(multiselectProvider);
    return AutoTabsRouter(
      routes: [const PhotosRoute(), SearchRoute(), const AlbumsRoute(), const LibraryRoute()],
      duration: const Duration(milliseconds: 600),
      transitionBuilder: (context, child, animation) => FadeTransition(opacity: animation, child: child),
      builder: (context, child) {
        final tabsRouter = AutoTabsRouter.of(context);
        return PopScope(
          canPop: tabsRouter.activeIndex == 0,
          onPopInvokedWithResult: (didPop, _) => !didPop ? tabsRouter.setActiveIndex(0) : null,
          child: Scaffold(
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
            bottomNavigationBar: multiselectEnabled || isScreenLandscape
                ? null
                : bottomNavigationBar(tabsRouter, enableCamera: !multiselectEnabled),
          ),
        );
      },
    );
  }
}
