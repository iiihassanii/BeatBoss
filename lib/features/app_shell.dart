import '../core/models/mobile_navigation.dart';
import 'shared/mobile_dock.dart';
import 'package:flutter/foundation.dart'; // kIsWeb
import 'shared/beatboss_motion.dart';
import '../core/utils/platform_helper.dart'; // compile-time conditional

import 'dart:async';
import 'dart:ui' as ui;
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:provider/provider.dart';

import '../core/l10n/app_strings.dart';
import '../core/theme/app_theme.dart';
import '../core/theme/aurora_icons.dart';
import '../core/theme/monolith_theme.dart';
import '../core/theme/mornye_theme.dart';
import '../core/theme/reference_theme.dart';
import 'player/styles/reference_controls.dart';
import '../core/theme/liquid_theme.dart';
import '../core/utils/app_toast.dart';
import '../core/services/audio_player_service.dart';
import '../core/services/settings_service.dart';
import '../core/services/addon_service.dart';
import '../core/services/import_service.dart';
import '../core/services/navigation_service.dart';
import '../core/services/update_service.dart';
import 'home/home_screen.dart';
import 'library/library_screen.dart';
import 'settings/settings_screen.dart';
import 'search/search_screen.dart';
import 'addons/addons_screen.dart';
import 'player/player_bar.dart';
import 'player/styles/liquid_players.dart';
import 'shared/update_dialog.dart';

/// Main App Shell - responsive layout with sidebar + viewport + player bar
/// Mirrors original DabFletApp layout exactly
class AppShell extends StatefulWidget {
  const AppShell({super.key});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int _selectedIndex = 0;
  final List<Widget> _screens = [];
  final GlobalKey<SearchScreenState> _searchKey = GlobalKey<SearchScreenState>();
  late FocusNode _appFocusNode;
  StreamSubscription? _noticeSub;
  final ValueNotifier<bool> _liquidDockMinimized = ValueNotifier<bool>(false);
  Timer? _liquidDockIdleTimer;

  // Responsive breakpoint
  static const double _mobileBreakpoint = 768;

  @override
  void initState() {
    super.initState();
    final prefs = context.read<SettingsService>();
    _selectedIndex = prefs.startPage.resolve(prefs.mobileNavigation.screens);
    _appFocusNode = FocusNode();
    _requestNotificationPermission();
    _noticeSub = context.read<AddonService>().onNotice.listen((event) {
      if (!mounted) return;
      AppToast.showNotice(
        context,
        addonName: context.read<AddonService>().displayNameFor(event.addon),
        notice: event.notice,
      );
    });

    _screens.addAll([
      HomeScreen(onNavigate: _onNavTap),
      const LibraryScreen(),
      const SettingsScreen(),
      SearchScreen(key: _searchKey, onNavigate: _onNavTap),
      const AddonsScreen(), // Index 4
    ]);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkForUpdatesOnStartup();
    });
  }

  Future<void> _checkForUpdatesOnStartup() async {
    if (UpdateService.isFdroid) return;
    await Future<void>.delayed(const Duration(seconds: 2));
    if (!mounted) return;
    final updateService = context.read<UpdateService>();
    final info = await updateService.checkForUpdates(force: false, silent: true);
    if (!mounted || info == null) return;
    await showUpdateDialog(context);
  }

  Future<void> _requestNotificationPermission() async {
    if (kIsWeb) return; // No permissions needed on web
    if (!PlatformHelper.isAndroid) return;
    // Android 13+ requires this for notifications
    // Use the native helper which is compiled only on native targets
    await _requestAndroidPermissions();
  }

  Future<void> _requestAndroidPermissions() async {
    try {
      if (await Permission.notification.isDenied) {
        await Permission.notification.request();
      }
    } catch (_) {}
  }


  void _onNavTap(int index) {
    _resetLiquidDockIdleTimer();
    setState(() {
      _selectedIndex = index;
    });
    _liquidDockMinimized.value = false;
    
    // Auto-focus search field if navigating to search tab
    if (index == 3) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _searchKey.currentState?.focusSearch();
      });
    }
  }

  void _handleBack() {
    final navService = context.read<NavigationService>();
    if (navService.canGoBack) {
      navService.handleBack();
      return;
    }

    if (_selectedIndex != 0) {
      setState(() {
        _selectedIndex = 0;
      });
    }
  }

  // ... rest of class ...

  void _resetLiquidDockIdleTimer() {
    _liquidDockIdleTimer?.cancel();
    if (context.read<AudioPlayerService>().currentTrack == null) return;
    _liquidDockIdleTimer = Timer(const Duration(seconds: 5), () {
      if (!mounted) return;
      final uiStyle = context.read<SettingsService>().uiStyle;
      final hasTrack = context.read<AudioPlayerService>().currentTrack != null;
      if (uiStyle == AppUiStyle.liquid &&
          hasTrack &&
          !_liquidDockMinimized.value) {
        _liquidDockMinimized.value = true;
      }
    });
  }

  bool _handleMobileScrollNotification(ScrollNotification notification) {
    if (notification.metrics.axis != Axis.vertical) return false;
    final uiStyle = context.read<SettingsService>().uiStyle;
    if (uiStyle != AppUiStyle.liquid) return false;
    _resetLiquidDockIdleTimer();
    if (notification is ScrollUpdateNotification &&
        notification.scrollDelta != null) {
      final delta = notification.scrollDelta!;
      if (delta > 5.0 &&
          notification.metrics.pixels > 24.0 &&
          !_liquidDockMinimized.value) {
        _liquidDockMinimized.value = true;
      } else if ((delta < -7.0 || notification.metrics.pixels <= 8.0) &&
          _liquidDockMinimized.value) {
        _liquidDockMinimized.value = false;
      }
    }
    return false;
  }

  @override
  void dispose() {
    _liquidDockIdleTimer?.cancel();
    _liquidDockMinimized.dispose();
    _noticeSub?.cancel();
    _appFocusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsService>();
    final isDark = settings.isDarkMode;
    final size = MediaQuery.sizeOf(context);
    final isMobile = size.width < _mobileBreakpoint ||
        (settings.uiStyle == AppUiStyle.outlinePop &&
         ReferenceTheme.usesPhoneDock(Theme.of(context).platform, size));

    final customDock = isMobile && settings.mobileNavigation.style != DockStyle.theme;
    // With transparency reduced keep PlayerBar in the normal layout so no
    // scrolling content sits underneath the mini player or tab controls.
    final liquidDock = isMobile && settings.uiStyle == AppUiStyle.liquid &&
        !customDock && !MotionScope.opaqueSurfaces(context);
    return Focus(
      focusNode: _appFocusNode,
      autofocus: true,
      onKeyEvent: (node, event) {
        if (event is! KeyDownEvent) return KeyEventResult.ignored;

        // 1. If typing in a text field, let it handle the key
        if (_isTextInputFocused()) {
          return KeyEventResult.ignored;
        }

        // 2. Otherwise, handle shortcuts
        final player = context.read<AudioPlayerService>();

        switch (event.logicalKey) {
          case LogicalKeyboardKey.space:
            player.togglePlayPause();
            return KeyEventResult.handled;

          case LogicalKeyboardKey.arrowRight:
            player.nextTrack();
            return KeyEventResult.handled;

          case LogicalKeyboardKey.arrowLeft:
            player.previousTrack();
            return KeyEventResult.handled;

          case LogicalKeyboardKey.escape:
            _handleBack();
            return KeyEventResult.handled;
        }

        return KeyEventResult.ignored;
      },
      child: GestureDetector(
        onTap: () {
          // Ensure we regain focus if clicking background
          if (!_appFocusNode.hasFocus) {
            FocusScope.of(context).requestFocus(_appFocusNode);
          }
        },
        child: PopScope(
          canPop: false,
          onPopInvokedWithResult: (didPop, result) {
            if (didPop) return;
            _handleBack();
          },
          child: Scaffold(
            extendBody: liquidDock,
            backgroundColor: isMobile &&
                    settings.uiStyle == AppUiStyle.outlinePop &&
                    _selectedIndex == 1
                ? ReferenceTheme.lavender
                : AppTheme.shellBackground(isDark, settings.uiStyle),
            body: Stack(
              children: [
                Column(
                  children: [
                    // Each mobile tab owns its own safe-area policy; Liquid
                    // Home paints its backdrop behind the system status bar.
                    Expanded(
                      child: isMobile
                          ? NotificationListener<ScrollNotification>(
                              onNotification: _handleMobileScrollNotification,
                              child: _buildMobileLayout(settings.uiStyle),
                            )
                          : _buildDesktopLayout(isDark),
                    ),
                    // Player bar at bottom - sits flush (Liquid mobile uses dynamic dock)
                    if (!liquidDock)
                      PlayerBar(avoidBottomInset: !isMobile),
                  ],
                ),
                // Overlay for Background Imports
                _buildBackgroundImportOverlay(),
                // Liquid Glass mobile dock floats in Stack so its collapse/expand
                // animation never mutates Scaffold bottom inset or interrupts scroll.
                if (liquidDock)
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    child: _buildBottomNav(isDark) ?? const SizedBox.shrink(),
                  ),
              ],
            ),
            // Bottom nav for non-Liquid mobile only
            bottomNavigationBar:
                (isMobile && !liquidDock)
                    ? _buildBottomNav(isDark)
                    : null,
          ),
        ),
      ),
    );
  }

  Widget _buildBackgroundImportOverlay() {
    return Consumer<ImportService>(
      builder: (context, importService, child) {
        if (!importService.isImporting || !importService.isBackgrounded) {
          return const SizedBox.shrink();
        }

        return Positioned(
          top: 10,
          right: 10,
          child: Material(
            elevation: 8,
            borderRadius: BorderRadius.circular(12),
            color: Theme.of(context).cardColor,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              width: 300,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppTheme.primaryGreen.withValues(alpha: 0.3)),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        AppStrings.of(context).importingPlaylist,
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close, size: 18),
                        constraints: const BoxConstraints(),
                        padding: EdgeInsets.zero,
                        onPressed: () => importService.stopImport(),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  LinearProgressIndicator(
                    value: importService.progress,
                    backgroundColor: Colors.grey[800],
                    color: AppTheme.primaryGreen,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    importService.statusMessage,
                    style: const TextStyle(fontSize: 12),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    AppStrings.of(context).nOfTotalTracks(
                      importService.importedCount,
                      importService.totalTracks,
                    ),
                    style: const TextStyle(fontSize: 11, color: Colors.grey),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  bool _isTextInputFocused() {
    final focus = FocusManager.instance.primaryFocus;
    if (focus != null && focus.context != null) {
      // Check if the focused widget is inside an EditableText (TextField, TextFormField)
      // The Focus widget is usually a child of EditableText, so we look up the tree
      if (!focus.context!.mounted) return false; // Safety
      final editable =
          focus.context!.findAncestorWidgetOfExactType<EditableText>();
      return editable != null;
    }
    return false;
  }

  Widget _buildDesktopLayout(bool isDark) {
    final uiStyle = context.select<SettingsService, AppUiStyle>((s) => s.uiStyle);
    return Container(
      color: AppTheme.shellBackground(isDark, uiStyle),
      child: Row(
        children: [
          // Sidebar (flush to top edge)
          _buildSidebar(isDark, uiStyle),
          // Main viewport (backgrounds/blooms fill to y=0; individual headers/controls
          // use MediaQuery.padding.top / SafeArea to clear the caption buttons)
          Expanded(
            child: SlideIndexedStack(
              index: _selectedIndex,
              children: _screens,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMobileLayout(AppUiStyle uiStyle) {
    return SlideIndexedStack(
      index: _selectedIndex,
      children: [
        for (final screen in _screens)
          if (uiStyle == AppUiStyle.liquid && screen is HomeScreen)
            // Keep the same wrapper when switching themes so Home retains its
            // state. The Liquid Home view insets its controls, not its art.
            SafeArea(top: false, bottom: false, left: false, right: false,
                child: screen)
          else
            SafeArea(bottom: false, child: screen),
      ],
    );
  }

  Widget _buildSidebar(bool isDark, AppUiStyle uiStyle) {
    final isAurora = uiStyle == AppUiStyle.aurora;
    final isMornye = uiStyle == AppUiStyle.mornye;
    final isMonolith = uiStyle == AppUiStyle.monolith;
    final isLiquid = uiStyle == AppUiStyle.liquid;
    final sidebarContent = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Brand Header with BeatBoss Logo
        Padding(
          padding: EdgeInsets.fromLTRB(
            isMornye ? 16 : 18,
            22,
            18,
            16,
          ),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(
                    isMonolith ? 0 : (isAurora ? 14 : 10)),
                child: Image.asset(
                  'assets/icon.png',
                  width: isMornye ? 34 : 38,
                  height: isMornye ? 34 : 38,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => Container(
                    width: isMornye ? 34 : 38,
                    height: isMornye ? 34 : 38,
                    color: AppTheme.primaryGreen,
                    child: const Icon(Icons.music_note, color: Colors.black),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Text(
                isMonolith ? 'BEATBOSS' : 'BeatBoss',
                style: isMonolith
                    ? MonolithTheme.displayStyle(
                        isDark: isDark,
                        fontSize: 19,
                        letterSpacing: 1.2,
                      )
                    : TextStyle(
                        fontFamily: isMornye ? 'Google Sans Flex' : null,
                        color: isDark ? Colors.white : Colors.black,
                        fontSize: isMornye ? 20 : 19,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.3,
                      ),
              ),
            ],
          ),
        ),

        // Nav Items
        Expanded(
          child: ListView(
            padding: const EdgeInsets.symmetric(vertical: 4),
            children: _buildNavItems(isDark),
          ),
        ),
      ],
    );

    if (isMonolith) {
      return Container(
        width: 240,
        decoration: BoxDecoration(
          color: MonolithTheme.sidebarBackground(isDark),
          border: Border(
            right: BorderSide(
              color: MonolithTheme.border(isDark),
              width: 1,
            ),
          ),
        ),
        child: sidebarContent,
      );
    }

    if (isLiquid) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(10, 10, 0, 10),
        child: RepaintBoundary(
          child: GlassContainer(
            width: 232,
            quality: GlassQuality.minimal,
            useOwnLayer: true,
            child: sidebarContent,
          ),
        ),
      );
    }

    if (isAurora) {
      return Container(
        width: 244,
        margin: const EdgeInsets.fromLTRB(10, 10, 0, 10),
        decoration: BoxDecoration(
          color: AppTheme.sidebarBackground(isDark, uiStyle),
          borderRadius: BorderRadius.circular(24),
        ),
        clipBehavior: Clip.antiAlias,
        child: sidebarContent,
      );
    }

    if (isMornye) {
      return ClipRect(
        child: MornyeTheme.glassBlur(
          sigma: 24,
          child: Container(
            width: 224,
            decoration: BoxDecoration(
              color: MornyeTheme.glassFill(isDark),
              border: Border(
                right: BorderSide(
                  color: MornyeTheme.hairlineBorder(isDark),
                  width: 0.6,
                ),
              ),
            ),
            child: sidebarContent,
          ),
        ),
      );
    }

    if (isMonolith) {
      return Container(
        width: 240,
        decoration: BoxDecoration(
          color: MonolithTheme.sidebarBackground(isDark),
          border: Border(
            right: BorderSide(
              color: MonolithTheme.border(isDark),
              width: 1,
            ),
          ),
        ),
        child: sidebarContent,
      );
    }

    return Container(
      width: 248,
      decoration: BoxDecoration(
        color: AppTheme.sidebarBackground(isDark, uiStyle),
        border: Border(
          right: BorderSide(
            color: isDark
                ? Colors.white.withValues(alpha: 0.06)
                : Colors.black.withValues(alpha: 0.06),
            width: 1,
          ),
        ),
      ),
      child: sidebarContent,
    );
  }

  Widget _sidebarSectionLabel(String text, bool isDark) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 14, 16, 6),
      child: Text(
        text,
        style: TextStyle(
          color: isDark ? Colors.white38 : Colors.black38,
          fontSize: 10.5,
          fontWeight: FontWeight.w700,
          letterSpacing: 1.1,
        ),
      ),
    );
  }

  List<Widget> _buildNavItems(bool isDark) {
    final s = AppStrings.of(context);
    final uiStyle = context.select<SettingsService, AppUiStyle>((s) => s.uiStyle);
    final homeIcon = switch (uiStyle) {
      AppUiStyle.aurora => Broken.home_2,
      AppUiStyle.mornye ||
      AppUiStyle.liquid ||
      AppUiStyle.softTouch =>
        CupertinoIcons.house,
      AppUiStyle.nightGlow ||
      AppUiStyle.outlinePop ||
      AppUiStyle.beatboss ||
      AppUiStyle.monolith ||
      AppUiStyle.retroAnalog ||
      AppUiStyle.cyberpunk ||
      AppUiStyle.amoledBlack ||
      AppUiStyle.monochrome ||
      AppUiStyle.soft3d =>
        Icons.home_outlined,
    };
    final homeActive = switch (uiStyle) {
      AppUiStyle.aurora => Broken.home_2,
      AppUiStyle.mornye ||
      AppUiStyle.liquid ||
      AppUiStyle.softTouch =>
        CupertinoIcons.house_fill,
      AppUiStyle.nightGlow ||
      AppUiStyle.outlinePop ||
      AppUiStyle.beatboss ||
      AppUiStyle.monolith ||
      AppUiStyle.retroAnalog ||
      AppUiStyle.cyberpunk ||
      AppUiStyle.amoledBlack ||
      AppUiStyle.monochrome ||
      AppUiStyle.soft3d =>
        Icons.home_rounded,
    };
    final searchIcon = switch (uiStyle) {
      AppUiStyle.aurora => Broken.search_normal_1,
      AppUiStyle.mornye ||
      AppUiStyle.liquid ||
      AppUiStyle.softTouch =>
        CupertinoIcons.search,
      AppUiStyle.nightGlow ||
      AppUiStyle.outlinePop ||
      AppUiStyle.beatboss ||
      AppUiStyle.monolith ||
      AppUiStyle.retroAnalog ||
      AppUiStyle.cyberpunk ||
      AppUiStyle.amoledBlack ||
      AppUiStyle.monochrome ||
      AppUiStyle.soft3d =>
        Icons.search_rounded,
    };
    final libIcon = switch (uiStyle) {
      AppUiStyle.aurora => Broken.music_library_2,
      AppUiStyle.mornye ||
      AppUiStyle.liquid ||
      AppUiStyle.softTouch =>
        CupertinoIcons.music_albums,
      AppUiStyle.nightGlow ||
      AppUiStyle.outlinePop ||
      AppUiStyle.beatboss ||
      AppUiStyle.monolith ||
      AppUiStyle.retroAnalog ||
      AppUiStyle.cyberpunk ||
      AppUiStyle.amoledBlack ||
      AppUiStyle.monochrome ||
      AppUiStyle.soft3d =>
        Icons.library_music_outlined,
    };
    final libActive = switch (uiStyle) {
      AppUiStyle.aurora => Broken.music_library_2,
      AppUiStyle.mornye ||
      AppUiStyle.liquid ||
      AppUiStyle.softTouch =>
        CupertinoIcons.music_albums_fill,
      AppUiStyle.nightGlow ||
      AppUiStyle.outlinePop ||
      AppUiStyle.beatboss ||
      AppUiStyle.monolith ||
      AppUiStyle.retroAnalog ||
      AppUiStyle.cyberpunk ||
      AppUiStyle.amoledBlack ||
      AppUiStyle.monochrome ||
      AppUiStyle.soft3d =>
        Icons.library_music_rounded,
    };
    final addIcon = switch (uiStyle) {
      AppUiStyle.aurora => Broken.add_square,
      AppUiStyle.mornye ||
      AppUiStyle.liquid ||
      AppUiStyle.softTouch =>
        CupertinoIcons.plus_square,
      AppUiStyle.nightGlow ||
      AppUiStyle.outlinePop ||
      AppUiStyle.beatboss ||
      AppUiStyle.monolith ||
      AppUiStyle.retroAnalog ||
      AppUiStyle.cyberpunk ||
      AppUiStyle.amoledBlack ||
      AppUiStyle.monochrome ||
      AppUiStyle.soft3d =>
        Icons.add_box_outlined,
    };
    final settingsIcon = switch (uiStyle) {
      AppUiStyle.aurora => Broken.setting_2,
      AppUiStyle.mornye ||
      AppUiStyle.liquid ||
      AppUiStyle.softTouch =>
        CupertinoIcons.gear_alt,
      AppUiStyle.nightGlow ||
      AppUiStyle.outlinePop ||
      AppUiStyle.beatboss ||
      AppUiStyle.monolith ||
      AppUiStyle.retroAnalog ||
      AppUiStyle.cyberpunk ||
      AppUiStyle.amoledBlack ||
      AppUiStyle.monochrome ||
      AppUiStyle.soft3d =>
        Icons.settings_outlined,
    };
    final settingsActive = switch (uiStyle) {
      AppUiStyle.aurora => Broken.setting_2,
      AppUiStyle.mornye ||
      AppUiStyle.liquid ||
      AppUiStyle.softTouch =>
        CupertinoIcons.gear_alt_fill,
      AppUiStyle.nightGlow ||
      AppUiStyle.outlinePop ||
      AppUiStyle.beatboss ||
      AppUiStyle.monolith ||
      AppUiStyle.retroAnalog ||
      AppUiStyle.cyberpunk ||
      AppUiStyle.amoledBlack ||
      AppUiStyle.monochrome ||
      AppUiStyle.soft3d =>
        Icons.settings_rounded,
    };

    return [
      _sidebarSectionLabel(s.discover, isDark),
      _buildNavItem(0, homeIcon, homeActive, s.home, isDark),
      _buildNavItem(3, searchIcon, searchIcon, s.search, isDark),

      _sidebarSectionLabel(s.librarySection, isDark),
      _buildNavItem(1, libIcon, libActive, s.library, isDark),
      _buildActionItem(addIcon, s.createLibrary, isDark,
          onTap: _showCreateLibraryDialog),

      _sidebarSectionLabel(s.systemSection, isDark),
      _buildNavItem(2, settingsIcon, settingsActive, s.settings, isDark),
    ];
  }

  Widget _buildNavItem(int index, IconData icon, IconData activeIcon,
      String label, bool isDark) {
    final isSelected = _selectedIndex == index;
    final uiStyle = context.select<SettingsService, AppUiStyle>((s) => s.uiStyle);
    final navRadius = switch (uiStyle) {
      AppUiStyle.aurora || AppUiStyle.liquid || AppUiStyle.softTouch => 14.0,
      AppUiStyle.monolith => 0.0,
      AppUiStyle.retroAnalog || AppUiStyle.monochrome => 6.0,
      AppUiStyle.cyberpunk => 2.0,
      AppUiStyle.amoledBlack => 10.0,
      AppUiStyle.soft3d => 14.0,
      AppUiStyle.nightGlow ||
      AppUiStyle.outlinePop ||
      AppUiStyle.beatboss ||
      AppUiStyle.mornye =>
        10.0,
    };
    final selectedBg = switch (uiStyle) {
      AppUiStyle.nightGlow ||
      AppUiStyle.outlinePop ||
      AppUiStyle.beatboss ||
      AppUiStyle.retroAnalog ||
      AppUiStyle.cyberpunk =>
        AppTheme.primaryGreen.withValues(alpha: isDark ? 0.16 : 0.12),
      AppUiStyle.amoledBlack =>
        AppTheme.primaryGreen.withValues(alpha: isDark ? 0.14 : 0.10),
      AppUiStyle.monochrome =>
        (isDark ? Colors.white : Colors.black)
            .withValues(alpha: isDark ? 0.12 : 0.08),
      AppUiStyle.softTouch =>
        AppTheme.primaryGreen.withValues(alpha: isDark ? 0.14 : 0.10),
      AppUiStyle.soft3d =>
        AppTheme.primaryGreen.withValues(alpha: isDark ? 0.16 : 0.12),
      AppUiStyle.aurora =>
        Theme.of(context).colorScheme.primary.withValues(alpha: isDark ? 0.22 : 0.15),
      AppUiStyle.mornye || AppUiStyle.liquid =>
        (isDark ? Colors.white : Colors.black).withValues(alpha: isDark ? 0.11 : 0.07),
      AppUiStyle.monolith =>
        AppTheme.primaryGreen.withValues(alpha: isDark ? 0.14 : 0.10),
    };

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
      child: Material(
        color: isSelected ? selectedBg : Colors.transparent,
        borderRadius: BorderRadius.circular(navRadius),
        child: InkWell(
          borderRadius: BorderRadius.circular(navRadius),
          onTap: () => _onNavTap(index),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
            child: Row(
              children: [
                if (uiStyle == AppUiStyle.beatboss)
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    width: 3,
                    height: isSelected ? 18 : 0,
                    margin: const EdgeInsets.only(right: 10),
                    decoration: BoxDecoration(
                      color: AppTheme.primaryGreen,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  )
                else
                  const SizedBox(width: 4),
                Icon(
                  isSelected ? activeIcon : icon,
                  color: isSelected
                      ? AppTheme.primaryGreen
                      : (isDark ? Colors.white70 : Colors.black54),
                  size: 21,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: isSelected
                          ? (isDark ? Colors.white : Colors.black)
                          : (isDark ? Colors.white70 : Colors.black54),
                      fontSize: 14,
                      fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildActionItem(IconData icon, String label, bool isDark,
      {required VoidCallback onTap, Color? color}) {
    final uiStyle = context.select<SettingsService, AppUiStyle>((s) => s.uiStyle);
    final navRadius = uiStyle == AppUiStyle.aurora ? 14.0 : 10.0;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(navRadius),
        child: InkWell(
          borderRadius: BorderRadius.circular(navRadius),
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
            child: Row(
              children: [
                SizedBox(width: uiStyle == AppUiStyle.beatboss ? 13 : 4),
                Icon(
                  icon,
                  color: color ?? (isDark ? Colors.white70 : Colors.black54),
                  size: 21,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: color ?? (isDark ? Colors.white70 : Colors.black54),
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }



  void _showCreateLibraryDialog() {
    final controller = TextEditingController();
    final s = AppStrings.of(context);

    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Row(
          children: [
            Icon(Icons.add_box, color: AppTheme.primaryGreen),
            const SizedBox(width: 10),
            Text(s.newLibrary),
          ],
        ),
        content: TextField(
          controller: controller,
          decoration: InputDecoration(
            labelText: s.libraryNameLabel,
            border: const OutlineInputBorder(),
          ),
          autofocus: true,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text(s.cancel),
          ),
          ElevatedButton(
            onPressed: () async {
              if (controller.text.isNotEmpty) {
                final name = controller.text;
                final addonService = context.read<AddonService>();
                final success = await addonService.createLibrary(name);

                if (mounted) {
                  Navigator.pop(dialogContext);
                  if (success) {
                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                        content: Text(s.createdLibraryToast(name))));
                    // Navigate to Library screen to see it
                    setState(() => _selectedIndex = 1);
                  } else {
                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                        content: Text(s.createLibraryAddonError)));
                  }
                }
              }
            },
            child: Text(s.createLabel),
          ),
        ],
      ),
    );
  }

  Widget? _buildBottomNav(bool isDark) {
    final uiStyle = context.select<SettingsService, AppUiStyle>((s) => s.uiStyle);
    final activeIndex = _selectedIndex > 3 ? 0 : _selectedIndex;
    final nav = context.read<SettingsService>().mobileNavigation;
    if (nav.style != DockStyle.theme) {
      return SafeArea(top: false, child: MobileDock(
        config: nav, active: _selectedIndex, onTap: _onNavTap));
    }
    // Keep the nav items clear of the system navigation bar (gesture pill or
    // 3-button bar) when the app is drawn edge-to-edge.
    final viewBottom = MediaQuery.viewPaddingOf(context).bottom;
    final padBottom = MediaQuery.paddingOf(context).bottom;
    final bottomInset = viewBottom > padBottom ? viewBottom : padBottom;
    if (uiStyle == AppUiStyle.mornye) {
      if (MotionScope.opaqueSurfaces(context)) {
        return _buildIdentityBar(uiStyle, activeIndex, bottomInset, isDark);
      }
      return _buildMornyeFloatingBottomBar(isDark, activeIndex, bottomInset);
    }
    if (uiStyle == AppUiStyle.aurora) {
      return _buildAuroraBottomBar(isDark, activeIndex, bottomInset);
    }
    if (uiStyle == AppUiStyle.monolith) {
      return _buildMonolithBottomBar(isDark, activeIndex, bottomInset);
    }
    if (uiStyle == AppUiStyle.liquid) {
      if (MotionScope.opaqueSurfaces(context)) {
        return _buildIdentityBar(uiStyle, activeIndex, bottomInset, isDark);
      }
      return _buildLiquidBottomBar(isDark, activeIndex, bottomInset);
    }
    if (uiStyle == AppUiStyle.outlinePop) {
      final s = AppStrings.of(context);
      return OutlineBottomNav(
          activeIndex: activeIndex,
          onTap: _onNavTap,
          labels: [s.home, s.library, s.settings, s.search],
          bottomInset: bottomInset,
          background: activeIndex == 1
              ? ReferenceTheme.lavender
              : AppTheme.shellBackground(isDark, uiStyle));
    }
    return _buildIdentityBar(uiStyle, activeIndex, bottomInset, isDark);
  }

  Widget _buildIdentityBar(
      AppUiStyle style, int activeIndex, double bottomInset, bool dark) {
    final s = AppStrings.of(context);
    final theme = Theme.of(context);
    final highContrast = MediaQuery.highContrastOf(context);
    final base = AppTheme.shellBackground(dark, style, theme.colorScheme.primary)
        .withValues(alpha: 1);
    final ink = base.computeLuminance() > .179 ? Colors.black : Colors.white;
    final mono = style == AppUiStyle.monochrome;
    final oled = style == AppUiStyle.amoledBlack;
    final retro = style == AppUiStyle.retroAnalog;
    final neon = style == AppUiStyle.cyberpunk;
    final raised = style == AppUiStyle.soft3d;
    final accent = mono || highContrast
        ? ink : AppTheme.labelAccent(theme.colorScheme.primary, base);
    final muted = highContrast
        ? ink : AppTheme.labelAccent(Color.lerp(base, ink, .64)!, base);
    final radius = BorderRadius.circular(switch (style) {
      AppUiStyle.retroAnalog => 6.0,
      AppUiStyle.cyberpunk => 2.0,
      AppUiStyle.monochrome => 0.0,
      AppUiStyle.softTouch || AppUiStyle.liquid => 32.0,
      AppUiStyle.soft3d => 17.0,
      _ => 12.0,
    });
    final control = Color.lerp(base, accent, raised ? .16 : .10)!;
    final entries = [
      (0, Icons.home_outlined, Icons.home_rounded, s.home),
      (1, Icons.library_music_outlined, Icons.library_music_rounded, s.library),
      (3, Icons.search, Icons.search_rounded, s.search),
      (2, Icons.settings_outlined, Icons.settings_rounded, s.settings),
    ];

    Widget tab(int index, IconData icon, IconData active, String title) {
      final selected = index == activeIndex;
      final fill = selected && !oled ? (mono ? ink : control) : base;
      final foreground = selected
          ? (mono ? base : AppTheme.labelAccent(accent, fill))
          : muted;
      final outlined = selected && (retro || neon || highContrast);
      final border = outlined ? Border.all(color: foreground, width: 1.5) : null;
      return Expanded(
        child: Semantics(
          label: title,
          button: true,
          selected: selected,
          onTap: () => _onNavTap(index),
          child: ExcludeSemantics(
            child: Tooltip(
              message: title,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 3),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: radius,
                    boxShadow: !highContrast && selected && (raised || neon)
                        ? [
                            BoxShadow(
                              color: (raised ? Colors.black : accent)
                                  .withValues(alpha: raised ? .18 : .14),
                              blurRadius: raised ? 5 : 10,
                              offset: Offset(0, raised ? 3 : 0),
                            ),
                          ]
                        : null,
                  ),
                  child: Material(
                    color: fill,
                    borderRadius: radius,
                    child: InkWell(
                      borderRadius: radius,
                      onTap: () => _onNavTap(index),
                      child: Container(
                        constraints: const BoxConstraints(minHeight: 54),
                        padding: const EdgeInsets.symmetric(vertical: 5, horizontal: 2),
                        foregroundDecoration: BoxDecoration(
                          border: border, borderRadius: radius),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(selected ? active : icon, color: foreground, size: 23),
                            const SizedBox(height: 2),
                            Text(title,
                              textAlign: TextAlign.center,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.labelMedium?.copyWith(
                                color: foreground,
                                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                              )),
                            if (oled) ...[
                              const SizedBox(height: 3),
                              Container(width: 14, height: 2, color: selected ? accent : base),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }

    return DecoratedBox(
      decoration: BoxDecoration(
        color: base,
        border: Border(top: BorderSide(
          width: retro ? 2 : 1,
          color: highContrast || mono ? ink
              : Color.lerp(base, accent, neon || retro ? .52 : .14)!,
        )),
      ),
      child: Padding(
        padding: EdgeInsets.fromLTRB(6, 7, 6, bottomInset + 6),
        child: Row(children: [
          for (final (idx, icon, active, label) in entries)
            tab(idx, icon, active, label),
        ]),
      ),
    );
  }

  Widget _buildLiquidBottomBar(
      bool isDark, int activeIndex, double bottomInset) {
    final dockTint = context.select<SettingsService, double>((s) => s.liquidDockTint);
    final tintSettings = LiquidGlassTheme.dockTintSettings(context,
      accent: Theme.of(context).colorScheme.primary, amount: dockTint);
    final s = AppStrings.of(context);
    final player = context.read<AudioPlayerService>();
    final currentTrack =
        context.select<AudioPlayerService, dynamic>((p) => p.currentTrack);
    const navIndices = [0, 1, 3, 2];
    final currentTab = navIndices.indexOf(activeIndex);
    final safeTab = currentTab < 0 ? 0 : currentTab;

    final tabIcons = const [
      CupertinoIcons.house_fill,
      CupertinoIcons.music_albums_fill,
      CupertinoIcons.search,
      CupertinoIcons.gear_alt_fill,
    ];

    final hasTrack = currentTrack != null;
    final expandedHeight = hasTrack ? 128.0 : 62.0;
    const minimizedHeight = 58.0;

    return ValueListenableBuilder<bool>(
      valueListenable: _liquidDockMinimized,
      builder: (context, isMinimized, _) => TweenAnimationBuilder<double>(
      tween: Tween<double>(end: isMinimized ? 1.0 : 0.0),
      duration: const Duration(milliseconds: 360),
      curve: Curves.easeInOutCubicEmphasized,
      builder: (context, t, _) {
        final dockHeight =
            ui.lerpDouble(expandedHeight, minimizedHeight, t) ?? expandedHeight;
        final miniLeft = hasTrack ? (ui.lerpDouble(0.0, 68.0, t) ?? 0.0) : 0.0;
        final miniBottom =
            hasTrack ? (ui.lerpDouble(70.0, 0.0, t) ?? 0.0) : 0.0;
        final showCompactBtn = t >= 0.85;

        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () {},
          child: Container(
            // Darken or brighten the sampled cover field without changing
            // dock geometry, collapse, or hit testing.
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                stops: const [0, .32, 1],
                colors: [
                  for (final alpha in const [0.0, .44, .78])
                    LiquidGlassTheme.scaffoldBackground(isDark).withValues(alpha: alpha),
                ],
              ),
            ),
            padding: EdgeInsets.fromLTRB(12, 6, 12, bottomInset + 2),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final maxWidth = constraints.maxWidth;
                final pillWidth =
                    ui.lerpDouble(maxWidth, 58.0, t) ?? maxWidth;
                final pillHeight = ui.lerpDouble(62.0, 58.0, t) ?? 62.0;
                final pillRadius = ui.lerpDouble(31.0, 29.0, t) ?? 31.0;

                final tabBar = LiquidDockTabs(
                  selectedIndex: safeTab,
                  tintSettings: tintSettings,
                  onTabSelected: (tabIdx) => _onNavTap(navIndices[tabIdx]),
                );

                return SizedBox(
                  height: dockHeight,
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      Positioned(
                        left: 0,
                        bottom: 0,
                        width: pillWidth,
                        height: pillHeight,
                        child: showCompactBtn
                            ? GlassButton(
                                settings: tintSettings,
                                width: pillWidth,
                                height: pillHeight,
                                icon: Icon(tabIcons[safeTab]),
                                onTap: () {
                                  _resetLiquidDockIdleTimer();
                                  _liquidDockMinimized.value = false;
                                },
                              )
                            : (t <= 0.001
                                ? tabBar
                                : ClipRRect(
                                    borderRadius:
                                        BorderRadius.circular(pillRadius),
                                    child: OverflowBox(
                                      minWidth: maxWidth,
                                      maxWidth: maxWidth,
                                      minHeight: 62,
                                      maxHeight: 62,
                                      alignment: Alignment.centerLeft,
                                      child: tabBar,
                                    ),
                                  )),
                      ),
                      if (hasTrack)
                        Positioned(
                          left: miniLeft,
                          right: 0,
                          bottom: miniBottom,
                          height: 58,
                          child: LiquidMobileMiniBar(
                            track: currentTrack,
                            player: player,
                            isDark: isDark,
                            compact: t > 0.65,
                          ),
                        ),
                    ],
                  ),
                );
              },
            ),
          ),
        );
      },
    ),
    );
  }

  Widget _buildMonolithBottomBar(
      bool isDark, int activeIndex, double bottomInset) {
    final s = AppStrings.of(context);
    final accent = Theme.of(context).colorScheme.primary;
    final borderCol = MonolithTheme.border(isDark);
    final muted = MonolithTheme.mutedText(isDark);
    final items = [
      (0, Icons.home_outlined, Icons.home, s.home),
      (1, Icons.library_music_outlined, Icons.library_music, s.library),
      (3, Icons.search, Icons.search, s.search),
      (2, Icons.tune, Icons.tune, s.settings),
    ];
    return Container(
      height: 62 + bottomInset,
      decoration: BoxDecoration(
        color: MonolithTheme.sidebarBackground(isDark),
        border: Border(top: BorderSide(color: borderCol, width: 1)),
      ),
      padding: EdgeInsets.only(bottom: bottomInset),
      child: Row(
        children: [
          for (final (idx, icon, activeIcon, label) in items)
            Expanded(
              child: InkWell(
                onTap: () => _onNavTap(idx),
                child: Container(
                  decoration: BoxDecoration(
                    border: activeIndex == idx
                        ? Border(top: BorderSide(color: accent, width: 2))
                        : null,
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        activeIndex == idx ? activeIcon : icon,
                        size: 20,
                        color: activeIndex == idx ? accent : muted,
                      ),
                      const SizedBox(height: 3),
                      Text(
                        label.toUpperCase(),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: MonolithTheme.monoStyle(
                          isDark: isDark,
                          fontSize: 9.5,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.8,
                          color: activeIndex == idx ? accent : muted,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  /// Aurora's rounded tonal bottom bar using Broken icon font + pill indicator.
  Widget _buildAuroraBottomBar(
      bool isDark, int activeIndex, double bottomInset) {
    final scheme = Theme.of(context).colorScheme;
    final s = AppStrings.of(context);
    final items = [
      (0, Broken.home_2, s.home),
      (1, Broken.music_library_2, s.library),
      (3, Broken.search_normal_1, s.search),
      (2, Broken.setting_2, s.settings),
    ];
    return Container(
      height: 68 + bottomInset,
      decoration: BoxDecoration(
        color: AppTheme.sidebarBackground(isDark, AppUiStyle.aurora),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        border: Border(
          top: BorderSide(
            color: scheme.outlineVariant.withValues(alpha: 0.25),
            width: 1,
          ),
        ),
      ),
      padding: EdgeInsets.fromLTRB(12, 4, 12, 4 + bottomInset),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          for (final (idx, icon, label) in items)
            Expanded(
              child: InkWell(
                onTap: () => _onNavTap(idx),
                borderRadius: BorderRadius.circular(18),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 220),
                      curve: Curves.easeOutCubic,
                      padding: EdgeInsets.symmetric(
                        horizontal: activeIndex == idx ? 16 : 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: activeIndex == idx
                            ? scheme.primaryContainer.withValues(alpha: 0.72)
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: AnimatedScale(
                        scale: activeIndex == idx ? 1.05 : 1.0,
                        duration: const Duration(milliseconds: 220),
                        curve: Curves.easeOutBack,
                        child: Icon(
                          icon,
                          size: 20,
                          color: activeIndex == idx
                              ? scheme.onPrimaryContainer
                              : scheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                    AnimatedSize(
                      duration: const Duration(milliseconds: 200),
                      curve: Curves.easeOutCubic,
                      child: activeIndex == idx
                          ? Padding(
                              padding: const EdgeInsets.only(top: 2),
                              child: Text(
                                label,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 10.5,
                                  height: 1.1,
                                  fontWeight: FontWeight.w700,
                                  color: scheme.onSurface,
                                ),
                              ),
                            )
                          : const SizedBox.shrink(),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  /// Mornye's floating Liquid Glass capsule bar + separate circular Search capsule.
  Widget _buildMornyeFloatingBottomBar(
      bool isDark, int activeIndex, double bottomInset) {
    final scheme = Theme.of(context).colorScheme;
    final s = AppStrings.of(context);
    final items = [
      (0, CupertinoIcons.house, CupertinoIcons.house_fill, s.home),
      (1, CupertinoIcons.music_albums, CupertinoIcons.music_albums_fill, s.library),
      (2, CupertinoIcons.gear_alt, CupertinoIcons.gear_alt_fill, s.settings),
    ];

    return Container(
      color: Colors.transparent,
      padding: EdgeInsets.fromLTRB(16, 4, 16, 10 + bottomInset),
      child: Row(
        children: [
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(28),
              child: MornyeTheme.glassBlur(
                sigma: 28,
                child: Container(
                  height: 56,
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  decoration: BoxDecoration(
                    color: MornyeTheme.glassFill(isDark),
                    borderRadius: BorderRadius.circular(28),
                    border: Border.all(
                      color: MornyeTheme.hairlineBorder(isDark),
                      width: 0.7,
                    ),
                  ),
                  child: Row(
                    children: [
                      for (final (idx, icon, activeIcon, label) in items)
                        Expanded(
                          child: GestureDetector(
                            onTap: () => _onNavTap(idx),
                            behavior: HitTestBehavior.opaque,
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 200),
                              margin: const EdgeInsets.symmetric(
                                  vertical: 4, horizontal: 2),
                              decoration: BoxDecoration(
                                color: activeIndex == idx
                                    ? (isDark
                                        ? Colors.white.withValues(alpha: 0.12)
                                        : Colors.black.withValues(alpha: 0.08))
                                    : Colors.transparent,
                                borderRadius: BorderRadius.circular(22),
                              ),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    activeIndex == idx ? activeIcon : icon,
                                    size: 20,
                                    color: activeIndex == idx
                                        ? scheme.primary
                                        : (isDark
                                            ? Colors.white70
                                            : Colors.black54),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    label,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 10.5,
                                      fontWeight: activeIndex == idx
                                          ? FontWeight.w700
                                          : FontWeight.w500,
                                      color: activeIndex == idx
                                          ? (isDark
                                              ? Colors.white
                                              : Colors.black)
                                          : (isDark
                                              ? Colors.white60
                                              : Colors.black54),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          // Separate circular Search capsule
          ClipRRect(
            borderRadius: BorderRadius.circular(28),
            child: MornyeTheme.glassBlur(
              sigma: 28,
              child: GestureDetector(
                onTap: () => _onNavTap(3),
                child: Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: activeIndex == 3
                        ? scheme.primary.withValues(alpha: 0.24)
                        : MornyeTheme.glassFill(isDark),
                    border: Border.all(
                      color: activeIndex == 3
                          ? scheme.primary.withValues(alpha: 0.6)
                          : MornyeTheme.hairlineBorder(isDark),
                      width: 0.7,
                    ),
                  ),
                  child: Icon(
                    CupertinoIcons.search,
                    size: 22,
                    color: activeIndex == 3
                        ? scheme.primary
                        : (isDark ? Colors.white : Colors.black87),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

}

class SlideIndexedStack extends StatefulWidget {
  final int index;
  final List<Widget> children;
  final Duration duration;

  const SlideIndexedStack({
    super.key,
    required this.index,
    required this.children,
    this.duration = BeatBossMotion.tab,
  });

  @override
  State<SlideIndexedStack> createState() => _SlideIndexedStackState();
}

class _SlideIndexedStackState extends State<SlideIndexedStack>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  double _direction = 1;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: widget.duration, value: 1);
  }

  @override
  void didUpdateWidget(SlideIndexedStack oldWidget) {
    super.didUpdateWidget(oldWidget);
    _controller.duration = widget.duration;
    if (widget.index != oldWidget.index) {
      _direction = widget.index > oldWidget.index ? 1.0 : -1.0;
      if (BeatBossMotion.reduce(context)) {
        _controller.value = 1;
      } else {
        _controller.forward(from: 0);
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final content = IndexedStack(
      index: widget.index,
      children: [
        for (var i = 0; i < widget.children.length; i++)
          MotionVisibility(active: i == widget.index, child: RepaintBoundary(child: widget.children[i])),
      ],
    );
    return RepaintBoundary(
      child: AnimatedBuilder(
        animation: _controller,
        child: content,
        builder: (context, child) {
          final n = BeatBossMotion.reduce(context) ? 1.0 : BeatBossMotion.settle.transform(_controller.value);
          return Opacity(
            opacity: .55 + .45 * n,
            child: Transform.translate(
              offset: Offset(10 * (1 - n) * _direction, 0),
              transformHitTests: false,
              child: child,
            ),
          );
        },
      ),
    );
  }
}

class PlayPauseIntent extends Intent {
  const PlayPauseIntent();
}

class NextTrackIntent extends Intent {
  const NextTrackIntent();
}

class PreviousTrackIntent extends Intent {
  const PreviousTrackIntent();
}

class BackIntent extends Intent {
  const BackIntent();
}

/// The Liquid dock uses four centered icons; the route names stay available to
/// VoiceOver and TalkBack without taking up visual space in the bar.
class LiquidDockTabs extends StatelessWidget {
  const LiquidDockTabs({super.key, required this.selectedIndex,
    required this.onTabSelected, this.tintSettings});
  final LiquidGlassSettings? tintSettings;
  final int selectedIndex;
  final ValueChanged<int> onTabSelected;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    return GlassTabBar.bottom(
      settings: tintSettings,
      selectedIconColor: tintSettings == null ? null : LiquidGlassTheme.dockAccentForeground(
        context, Theme.of(context).colorScheme.primary),
      verticalPadding: 0,
      horizontalPadding: 0,
      iconSize: 25,
      selectedIndex: selectedIndex,
      onTabSelected: onTabSelected,
      tabs: [
        GlassTab(icon: const Icon(CupertinoIcons.house_fill), semanticLabel: s.home),
        GlassTab(icon: const Icon(CupertinoIcons.music_albums_fill), semanticLabel: s.library),
        GlassTab(icon: const Icon(CupertinoIcons.search), semanticLabel: s.search),
        GlassTab(icon: const Icon(CupertinoIcons.gear_alt_fill), semanticLabel: s.settings),
      ],
    );
  }
}
