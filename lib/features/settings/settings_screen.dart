import 'style_reset_page.dart';
import 'performance_page.dart';
import 'motion_page.dart';
import '../library/library_hub_layout.dart';
import 'navigation_picker.dart';
import 'home_layout_picker.dart';
import 'start_page_picker.dart';
import 'home_downloads_page.dart';
import 'player_controls_page.dart';
import 'package:file_picker/file_picker.dart';
import '../shared/beatboss_motion.dart';
import '../shared/cover_frame.dart';
import '../shared/media_card.dart' show CoverArt;
import 'lyrics_appearance_page.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_colorpicker/flutter_colorpicker.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/l10n/app_strings.dart';
import '../../core/recommendations/recommendation_provider.dart';
import '../../core/recommendations/recommendation_service.dart';
import '../../core/services/addon_service.dart';
import '../../core/services/android_home_widget_service.dart';
import '../../core/services/audio_player_service.dart';
import '../../core/services/backup_service.dart';
import '../../core/services/discord_auth_service.dart';
import '../../core/services/download_manager_service.dart';
import '../../core/services/history_service.dart';
import '../../core/services/hrir_service.dart';
import '../../core/services/last_fm_service.dart';
import '../../core/services/listenbrainz_service.dart';
import '../../core/services/local_library_service.dart';
import '../../core/services/settings_service.dart';
import '../../core/services/stream_cache_service.dart';
import '../../core/services/update_service.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/monolith_theme.dart';
import '../../core/theme/aurora_icons.dart';
import '../../core/theme/liquid_theme.dart';
import '../../core/theme/mornye_theme.dart';
import '../player/widgets/sleep_timer_sheet.dart';
import 'discord_login_screen.dart';
import 'accent_theme_previews.dart';
import 'appearance_gallery.dart';
import 'cover_choices.dart';
import 'app_icon_picker.dart';
import 'player_design_settings.dart';
import 'mini_player_picker.dart';
import '../../core/utils/beatboss_haptics.dart';
import '../../core/utils/platform_helper.dart';
import 'package:silky_scroll/silky_scroll.dart';
import '../addons/addons_screen.dart';
import 'seekbar_choices.dart';
import '../player/widgets/audio_visualizer_layer.dart';
import '../player/widgets/particle_orb_visualizer.dart'
    show VisualizerBackdropStyle;
import '../player/widgets/private_video_backdrop.dart';
import '../../core/models/models.dart' show Track;
import '../shared/update_dialog.dart';
import 'logs_screen.dart';

void _pushSettingsPage(BuildContext context, Widget page) {
  BeatBossHaptics.tap(context.read<SettingsService>());
  Navigator.of(context).push(MaterialPageRoute(builder: (_) => page));
}

/// A short front page for everyday controls, with the technical pages one tap away.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsService>();
    final isDark = settings.isDarkMode;
    final isLiquid = settings.uiStyle == AppUiStyle.liquid;
    final glassHeader = isLiquid && !MotionScope.opaqueSurfaces(context);
    final strings = AppStrings.of(context);
    final mobile = defaultTargetPlatform == TargetPlatform.iOS ||
        defaultTargetPlatform == TargetPlatform.android;
    final scheme = Theme.of(context).colorScheme;
    final styleLabel = styleName(strings, settings.uiStyle);
    final searchButton = IconButton(
      key: const Key('settings-search'),
      tooltip: strings.search,
      icon: const Icon(Icons.search_rounded),
      onPressed: () => _pushSettingsPage(context, const _SettingsSearch()),
    );

    Widget row(IconData icon, Color color, String title, String subtitle,
            Widget page) =>
        _SettingsNavRow(
            icon: icon,
            badgeColor: color,
            title: title,
            subtitle: subtitle,
            isDark: isDark,
            onTap: () => _pushSettingsPage(context, page));

    return Stack(
      children: [
        if (glassHeader)
          Positioned.fill(child: _SettingsGlassBackdrop(isDark: isDark)),
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: SilkyScroll(
              builder: (context, controller, physics, _) => ListView(
                controller: controller,
                physics: physics,
                padding: EdgeInsets.fromLTRB(
                    20,
                    24,
                    20,
                    isLiquid
                        ? LiquidGlassTheme.scrollBottomClearance(context,
                            base: 24)
                        : 40),
                children: [
                  if (glassHeader)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 20),
                      child: GlassContainer.card(
                        surfaceStyle: GlassSurfaceStyle.glass,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 17, vertical: 15),
                        child: Row(children: [
                          Container(
                            width: 45,
                            height: 45,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(15),
                              color: scheme.primary.withValues(alpha: .19),
                              border: Border.all(
                                  color: scheme.primary.withValues(alpha: .38)),
                            ),
                            child: Icon(CupertinoIcons.slider_horizontal_3,
                                color: scheme.onSurface, size: 23),
                          ),
                          const SizedBox(width: 13),
                          Expanded(
                              child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                Text(strings.settings,
                                    style: TextStyle(
                                        fontSize: 27,
                                        height: 1.08,
                                        letterSpacing: -.65,
                                        fontWeight: FontWeight.w800,
                                        color: scheme.onSurface)),
                                const SizedBox(height: 4),
                                Text('Make BeatBoss yours',
                                    style: TextStyle(
                                        fontSize: 13,
                                        color: scheme.onSurfaceVariant)),
                              ])),
                          searchButton,
                        ]),
                      ),
                    )
                  else
                    Padding(
                      padding: const EdgeInsets.only(bottom: 20),
                      child: Row(children: [
                        Expanded(
                          child: Text(strings.settings,
                              style: TextStyle(
                                  fontSize: 31,
                                  fontWeight: FontWeight.w800,
                                  color: scheme.onSurface)),
                        ),
                        searchButton,
                      ]),
                    ),
                  _SettingsSection(
                    title: 'Personalize',
                    isDark: isDark,
                    children: [
                      row(
                          CupertinoIcons.paintbrush_fill,
                          const Color(0xFF6257CC),
                          strings.appearance,
                          '$styleLabel · ${isDark ? strings.darkLabel : strings.lightLabel}',
                          const _AppearanceSettingsPage()),
                      row(
                          CupertinoIcons.circle_lefthalf_fill,
                          const Color(0xFFAE396B),
                          strings.themeAndColors,
                          'Preview and choose the app’s accent color',
                          const _ColorThemeSettingsPage()),
                      if (mobile)
                        row(
                            CupertinoIcons.rectangle_on_rectangle_angled,
                            const Color(0xFF526AA7),
                            Localizations.localeOf(context).languageCode == 'ar'
                                ? 'تصميم المشغّل' : 'Player Design',
                            settings.playerDesignChosen || isLiquid
                                ? (Localizations.localeOf(context).languageCode == 'ar'
                                    ? const ['المربّع الكلاسيكي', 'الغلاف الممتد', 'انعكاس',
                                        'أسطوانة', 'بسيط', 'كاسيت', 'المؤثرات', 'الكلمات'][settings.playerDesign.index]
                                    : playerDesignNames[settings.playerDesign.index])
                                : styleLabel,
                            const PlayerDesignSettingsPage()),
                      if (mobile)
                        row(
                            CupertinoIcons.music_note,
                            const Color(0xFF307E76),
                            'Mini Player',
                            settings.miniDesign?.label ?? 'Theme default',
                            const MiniPlayerPicker()),
                      if (!kIsWeb &&
                          defaultTargetPlatform == TargetPlatform.iOS)
                        row(
                            CupertinoIcons.app_fill,
                            const Color(0xFF2873C8),
                            'App icon',
                            'Choose your Home Screen icon',
                            const _AppIconsSettingsPage()),
                      if (mobile)
                        row(
                            Icons.tune_rounded,
                            const Color(0xFF5869B0),
                            'Player controls',
                            'Now Playing shortcuts and available gestures',
                            const PlayerControlsPage()),
                      row(Icons.download_for_offline_outlined,
                          const Color(0xFF307E76),
                          Localizations.localeOf(context).languageCode == 'ar'
                              ? 'تنزيلات الرئيسية' : 'Downloads on Home',
                          Localizations.localeOf(context).languageCode == 'ar'
                              ? settings.offlineLayout.arabic : settings.offlineLayout.label,
                          const HomeDownloadsPage()),
                      row(Icons.launch_rounded, const Color(0xFF526AA7),
                          Localizations.localeOf(context).languageCode == 'ar'
                              ? 'صفحة البداية' : 'Start page',
                          startPageName(settings.startPage, strings),
                          const StartPagePicker()),
                      row(Icons.dashboard_rounded, const Color(0xFF526AA7),
                          Localizations.localeOf(context).languageCode == 'ar'
                              ? 'تخطيط الرئيسية' : 'Home layout',
                          Localizations.localeOf(context).languageCode == 'ar'
                              ? settings.homeLayout.arabic : settings.homeLayout.label,
                          const HomeLayoutPicker()),
                      row(Icons.library_music_outlined, const Color(0xFF307E76),
                          Localizations.localeOf(context).languageCode == 'ar'
                              ? 'تخطيط المكتبة' : 'Library layout',
                          Localizations.localeOf(context).languageCode == 'ar'
                              ? LibraryLayout.read(settings.libraryLayoutId).ar
                              : LibraryLayout.read(settings.libraryLayoutId).label,
                          const LibraryLayoutPicker()),
                      if (mobile)
                        row(Icons.view_week_outlined, const Color(0xFF526AA7),
                            Localizations.localeOf(context).languageCode == 'ar'
                                ? 'شريط التنقل' : 'Navigation bar',
                            Localizations.localeOf(context).languageCode == 'ar'
                                ? settings.mobileNavigation.style.ar : settings.mobileNavigation.style.label,
                            const NavigationPicker()),
                      row(Icons.restore_rounded, const Color(0xFF986440),
                          Localizations.localeOf(context).languageCode == 'ar'
                              ? 'استعادة إعدادات الثيم' : 'Restore theme defaults',
                          styleLabel, const StyleResetPage()),
                    ],
                  ),
                  const SizedBox(height: 16),
                  _SettingsSection(
                    title: strings.playbackSection,
                    isDark: isDark,
                    children: [
                      row(
                          CupertinoIcons.play_circle_fill,
                          const Color(0xFFBB551E),
                          strings.playbackSection,
                          'Crossfade, gapless and sleep timer',
                          const _GeneralSettingsPage()),
                      SwitchListTile.adaptive(
                        secondary: const Icon(Icons.visibility_off_outlined),
                        title: Text(Localizations.localeOf(context).languageCode == 'ar'
                            ? 'استماع خاص' : 'Private listening'),
                        subtitle: Text(Localizations.localeOf(context).languageCode == 'ar'
                            ? 'يوقف تسجيل الاستماع الجديد والمشاركة التلقائية. طلبات التشغيل تبقى ظاهرة للمصدر. يتوقف حفظ عمليات البحث الجديدة أيضاً.'
                            : 'Pause new listening history, scrobbling and Discord activity. Playback requests still reach sources. New searches are not saved locally.'),
                        value: settings.privateListening,
                        onChanged: settings.setPrivateListening,
                      ),
                      row(
                        CupertinoIcons.waveform,
                        const Color(0xFF5869B0),
                        Localizations.localeOf(context).languageCode == 'ar'
                            ? 'الحركة والاهتزاز' : 'Motion & haptics',
                        styleLabel,
                        MotionPage(themeName: styleLabel)),
                      if (!kIsWeb && PlatformHelper.isAndroid)
                        _SettingsNavRow(
                          icon: Icons.widgets_outlined,
                          title: strings.homeScreenWidget,
                          subtitle: strings.homeScreenWidgetSub,
                          isDark: isDark,
                          onTap: () => _showAddWidgetSheet(context, isDark),
                        ),
                      if (!kIsWeb && PlatformHelper.isIOS)
                        _SettingsNavRow(
                          icon: Icons.play_circle_outline_rounded,
                          title: 'iPhone playback controls',
                          subtitle: 'Lock Screen and Control Center',
                          isDark: isDark,
                          onTap: () => showDialog<void>(
                              context: context,
                              builder: (sheet) => AlertDialog(
                                    title:
                                        const Text('iPhone playback controls'),
                                    content: const Text(
                                        'Start a song in BeatBoss. Use Now Playing on the Lock Screen or open Control Center to see the current song and control playback. This build does not add a Home Screen widget.'),
                                    actions: [
                                      TextButton(
                                          onPressed: () =>
                                              Navigator.of(sheet).pop(),
                                          child: Text(strings.closeLabel))
                                    ],
                                  )),
                        ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  _SettingsSection(
                    title: strings.librarySection,
                    isDark: isDark,
                    children: [
                      row(
                          CupertinoIcons.folder_fill,
                          const Color(0xFF147D8C),
                          strings.downloadsAndStorage,
                          '${settings.downloadedCount} ${strings.downloads.toLowerCase()}',
                          const _StorageSettingsPage()),
                      row(
                          CupertinoIcons.archivebox_fill,
                          const Color(0xFF367950),
                          'Backup & Restore',
                          'Export or import a BeatBoss backup',
                          const _BackupRestoreSettingsPage()),
                    ],
                  ),
                  const SizedBox(height: 16),
                  _SettingsSection(
                    title: 'More',
                    isDark: isDark,
                    children: [
                      row(
                          CupertinoIcons.slider_horizontal_3,
                          const Color(0xFF615E75),
                          'Advanced settings',
                          'Fine-tuning, integrations and diagnostics',
                          const _AdvancedSettingsPage()),
                      row(
                          CupertinoIcons.info_circle,
                          const Color(0xFF54718F),
                          strings.about,
                          'Version, updates and source',
                          const _AboutSettingsPage()),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _handleCheckForUpdates(
    BuildContext context,
    UpdateService updater,
  ) async {
    final info = await updater.checkForUpdates(force: true, silent: false);
    if (!context.mounted) return;
    if (info != null) {
      await showUpdateDialog(context);
    } else if (updater.status == UpdateStatus.upToDate) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'You are on the latest version (v${UpdateService.currentVersion}).',
          ),
        ),
      );
    } else if (updater.status == UpdateStatus.error) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Update check failed: ${updater.errorMessage ?? 'Unknown error'}',
          ),
        ),
      );
    }
  }

  void _showAddWidgetSheet(BuildContext context, bool isDark) {
    final options = [
      (
        size: 'small',
        title: 'Compact (4×1)',
        subtitle: 'Cover art, track & artist, prev/play/next',
        icon: Icons.view_agenda_outlined,
      ),
      (
        size: 'square',
        title: 'Square (2×2)',
        subtitle: 'Compact square card with art, title, and controls',
        icon: Icons.crop_square_rounded,
      ),
      (
        size: 'medium',
        title: 'Player (4×2)',
        subtitle: 'Larger cover art, album info, and controls',
        icon: Icons.crop_16_9_outlined,
      ),
      (
        size: 'large',
        title: 'Large (4×3)',
        subtitle: 'Full card with large artwork and controls',
        icon: Icons.dashboard_outlined,
      ),
    ];

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: isDark ? AppTheme.darkCard : AppTheme.lightCard,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
      ),
      builder: (sheetCtx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Add BeatBoss Widget',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: isDark ? Colors.white : Colors.black,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Choose a widget size to pin to your home screen',
                style: TextStyle(
                  fontSize: 13,
                  color: isDark ? Colors.white60 : Colors.black54,
                ),
              ),
              const SizedBox(height: 12),
              for (final opt in options)
                ListTile(
                  leading: Icon(opt.icon, color: AppTheme.primaryGreen),
                  title: Text(opt.title),
                  subtitle: Text(opt.subtitle),
                  trailing: const Icon(Icons.add_circle_outline_rounded),
                  onTap: () async {
                    Navigator.pop(sheetCtx);
                    final pinned =
                        await AndroidHomeWidgetService.requestPinWidget(
                            opt.size);
                    if (!context.mounted) return;
                    if (!pinned) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                            'Long-press your home screen → Widgets → BeatBoss to add it.',
                          ),
                        ),
                      );
                    }
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SettingsGlassBackdrop extends StatelessWidget {
  const _SettingsGlassBackdrop({required this.isDark});
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;
    return IgnorePointer(
        child: DecoratedBox(
            decoration: BoxDecoration(
      gradient: RadialGradient(
        center: const Alignment(.8, -.95),
        radius: 1.12,
        colors: [
          Color.alphaBlend(accent.withValues(alpha: isDark ? .22 : .15),
              LiquidGlassTheme.scaffoldBackground(isDark)),
          LiquidGlassTheme.scaffoldBackground(isDark),
        ],
      ),
    )));
  }
}

class _AppIconsSettingsPage extends StatelessWidget {
  const _AppIconsSettingsPage();

  @override
  Widget build(BuildContext context) => _SettingsPageScaffold(
        title: 'App icon',
        children: [
          AppIconPicker(
              liquid:
                  context.watch<SettingsService>().uiStyle == AppUiStyle.liquid)
        ],
      );
}

class _SettingsSearch extends StatefulWidget {
  const _SettingsSearch();

  @override
  State<_SettingsSearch> createState() => _SettingsSearchState();
}

class _SettingsSearchState extends State<_SettingsSearch> {
  String query = '';

  String normalize(String value) => value
      .toLowerCase()
      .replaceAll(RegExp(r'[أإآ]'), 'ا')
      .replaceAll(RegExp(r'[ً-ْـ]'), '')
      .replaceAll('ة', 'ه')
      .trim();

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final style = context.select<SettingsService, AppUiStyle>((v) => v.uiStyle);
    final arabic = Localizations.localeOf(context).languageCode == 'ar';
    final global = arabic ? 'عام' : 'Global';
    final current = styleName(s, style);
    final themes = AppUiStyle.values.map((v) => styleName(s, v)).join(' ');
    final mixed = arabic ? 'عام و$current' : 'Global & $current';
    final mobile = !kIsWeb && (defaultTargetPlatform == TargetPlatform.iOS ||
        defaultTargetPlatform == TargetPlatform.android);
    final words = normalize(query).split(RegExp(r'\s+'));
    final entries = <(String, String, String, Widget)>[
      (arabic ? 'الحركة والاهتزاز' : 'Motion & haptics', mixed,
          'motion speed reduce animation feedback test vibration حركة اهتزاز سرعة تقليل',
          MotionPage(themeName: current)),
      if (mobile)
        (arabic ? 'تصميم المشغّل' : 'Player design', current,
          'now playing layout مشغل تشغيل تصميم', const PlayerDesignSettingsPage()),
      if (mobile)
        (arabic ? 'المشغّل المصغّر' : 'Mini Player', current,
          'mini player dock مشغل مصغر', const MiniPlayerPicker()),
      if (!kIsWeb && defaultTargetPlatform == TargetPlatform.iOS)
        (arabic ? 'أيقونة التطبيق' : 'App icon', global,
          'icon ios ايقونة رمز', const _AppIconsSettingsPage()),
      if (!kIsWeb) ...[
        (arabic ? 'المؤثرات المرئية والغلاف' : 'Visualizer & artwork', mixed,
          'visualizer effect palette video cover مؤثرات فيديو غلاف', const _CustomFuturesSettingsPage()),
        (arabic ? 'الصوت المحيطي' : 'Immersive 3D audio', global,
          'hrir binaural surround صوت محيطي', const HrirSettingsPage()),
        (arabic ? 'سجل التشخيص' : 'Diagnostic logs', global,
          'debug logs crash سجل تشخيص اعطال', const BeatBossLogsScreen()),
      ],
      (arabic ? 'مراقبة الأداء' : 'Performance monitor', global,
          'frame timing fps cache performance اداء اطارات ذاكرة', const PerformancePage()),
      (s.equalizer, global, 'equalizer eq bass معادل الصوت', const _EqualizerSettingsPage()),
      (arabic ? 'إعدادات الصوت المتقدمة' : 'Advanced audio', global,
          'prefetch output driver podcast preload تحميل مسبق مخرج صوت', const _GeneralSettingsPage(advanced: true)),
      (arabic ? 'استعادة إعدادات الثيم' : 'Restore theme defaults', current,
          'reset defaults section تخصيص إعادة ضبط افتراضي', const StyleResetPage()),
      (s.uiTheme, global, 'themes ثيمات مظهر $themes', const AppearanceGallery()),
      (s.themeAndColors, current, 'accent colors لون ألوان', const _ColorThemeSettingsPage()),
      (arabic ? 'تنزيلات الرئيسية' : 'Downloads on Home', current,
          'home offline collections songs الرئيسية تنزيلات أغاني', const HomeDownloadsPage()),
      if (!kIsWeb && (defaultTargetPlatform == TargetPlatform.iOS ||
          defaultTargetPlatform == TargetPlatform.android))
        ('Player controls', current, 'shortcuts swipes إيماءات اختصارات', const PlayerControlsPage()),
      (arabic ? 'صفحة البداية' : 'Start page', current,
          'start page launch startup بداية فتح', const StartPagePicker()),
      (arabic ? 'تخطيط الرئيسية' : 'Home layout', current,
          'home layout editorial compact bento minimal immersive dashboard تخطيط الرئيسية',
          const HomeLayoutPicker()),
      if (defaultTargetPlatform == TargetPlatform.iOS || defaultTargetPlatform == TargetPlatform.android)
        (arabic ? 'شريط التنقل' : 'Navigation bar', current,
          'dock navigation bar tabs تبويبات تنقل', const NavigationPicker()),
      (arabic ? 'تخطيط المكتبة' : 'Library layout', current,
          'library grid list layout filters مكتبة تخطيط أقسام', const LibraryLayoutPicker()),
      (s.lyrics, current, 'lyrics karaoke كلمات كاريوكي', const LyricsAppearancePage()),
      (s.seekbarStyle, current, 'seekbar موجة شريط التقدم',
          const _AppearanceSettingsPage(advanced: true)),
      (s.appFont, global, 'font خط خطوط', const _AppearanceSettingsPage(fontsOnly: true)),
      (s.playbackSection, global, 'playback crossfade sleep صوت تشغيل مؤقت',
          const _GeneralSettingsPage()),
      (s.downloadsAndStorage, global, 'offline downloads تنزيل تحميل تخزين',
          const _StorageSettingsPage()),
      (arabic ? 'النسخ الاحتياطي والاستعادة' : 'Backup & Restore',
          global, 'backup restore نسخة استعادة', const _BackupRestoreSettingsPage()),
      (s.integrationsAndRecs, global, 'recommendations توصيات',
          const _IntegrationsSettingsPage()),
      (s.addonsAndSources, global, 'addons sources إضافات مصادر', const AddonsScreen()),
      (s.about, global, 'version update إصدار تحديث', const _AboutSettingsPage()),
    ];
    final matches = [
      for (final scope in [current, mixed, global])
        ...entries.where((entry) {
          if (entry.$2 != scope) return false;
          final text = normalize('${entry.$1} ${entry.$2} ${entry.$3}');
          return words.every(text.contains);
        }),
    ];
    return Scaffold(
      appBar: AppBar(title: Text(s.settings)),
      body: SafeArea(
        child: Column(children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              autofocus: true,
              decoration: InputDecoration(
                labelText: s.search,
                prefixIcon: const Icon(Icons.search_rounded),
              ),
              onChanged: (value) => setState(() => query = value),
            ),
          ),
          Expanded(
            child: matches.isEmpty
                ? Center(child: Text(s.noResultsFound))
                : ListView.builder(
                    keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                    itemCount: matches.length,
                    itemBuilder: (context, index) {
                      final entry = matches[index];
                      final first = index == 0 || matches[index - 1].$2 != entry.$2;
                      return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        if (first)
                          Semantics(
                            header: true,
                            child: Padding(
                              padding: const EdgeInsetsDirectional.fromSTEB(16, 16, 16, 4),
                              child: Text(entry.$2, style: Theme.of(context).textTheme.titleSmall
                                  ?.copyWith(color: Theme.of(context).colorScheme.primary)),
                            ),
                          ),
                        ListTile(
                        title: Text(entry.$1),
                        trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 16),
                        onTap: () {
                          FocusScope.of(context).unfocus();
                          _pushSettingsPage(context, entry.$4);
                        },
                      ),
                      ]);
                    },
                  ),
          ),
        ]),
      ),
    );
  }
}

class _AdvancedSettingsPage extends StatelessWidget {
  const _AdvancedSettingsPage();

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsService>();
    final isDark = settings.isDarkMode;
    final strings = AppStrings.of(context);
    Widget row(IconData icon, String title, String subtitle, Widget page) =>
        _SettingsNavRow(
            icon: icon,
            title: title,
            subtitle: subtitle,
            isDark: isDark,
            onTap: () => _pushSettingsPage(context, page));
    return _SettingsPageScaffold(title: 'Advanced settings', children: [
      _SettingsSection(title: 'Fine-tuning', isDark: isDark, children: [
        row(Icons.speed_rounded,
            Localizations.localeOf(context).languageCode == 'ar'
                ? 'مراقبة الأداء' : 'Performance monitor',
            Localizations.localeOf(context).languageCode == 'ar'
                ? 'زمن الإطارات وذاكرة الصور' : 'Frame times and image cache',
            const PerformancePage()),
        row(
            CupertinoIcons.waveform,
            'Playback & audio',
            'Prefetch, podcast intervals and audio output',
            const _GeneralSettingsPage(advanced: true)),
        row(
            CupertinoIcons.paintbrush,
            'Display & player',
            'Fonts, lists, lyrics and the seekbar',
            const _AppearanceSettingsPage(advanced: true)),
        if (!kIsWeb)
          row(
              CupertinoIcons.sparkles,
              'Visualizer & artwork',
              'Visualizer, artwork and personal controls',
              const _CustomFuturesSettingsPage()),
      ]),
      const SizedBox(height: 16),
      _SettingsSection(title: 'Connections', isDark: isDark, children: [
        row(
            CupertinoIcons.link,
            strings.integrationsAndRecs,
            'Scrobbling, Discord and recommendations',
            const _IntegrationsSettingsPage()),
        row(CupertinoIcons.cube_box, strings.addonsAndSources,
            'Manage music sources and add-ons', const AddonsScreen()),
      ]),
      if (!kIsWeb) ...[
        const SizedBox(height: 16),
        _SettingsSection(title: 'System', isDark: isDark, children: [
          if (!kIsWeb &&
              (defaultTargetPlatform == TargetPlatform.windows ||
                  defaultTargetPlatform == TargetPlatform.linux))
            ListTile(
              leading: const Icon(Icons.dock_rounded),
              title: Text(
                strings.dockToTrayOnClose,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              subtitle: Text(
                settings.closeToTray
                    ? strings.dockCloseSubOn
                    : strings.dockCloseSubOff,
                style: TextStyle(
                  fontSize: 12,
                  color: isDark ? Colors.white54 : Colors.black54,
                ),
              ),
              trailing: _ThemedSwitch(
                value: settings.closeToTray,
                onChanged: (val) => settings.setCloseToTray(val),
                activeThumbColor: AppTheme.primaryGreen,
              ),
            ),
          ListTile(
            leading: Icon(
              Icons.bug_report_outlined,
              color: isDark ? Colors.white70 : Colors.black54,
            ),
            title: Text(
              strings.crashAndAppLogs,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
            subtitle: Text(
              settings.enableDiagnosticLogging
                  ? 'Active · view or export local logs'
                  : 'Off · enable on demand to capture crashes',
              style: TextStyle(
                fontSize: 12,
                color: isDark ? Colors.white54 : Colors.black54,
              ),
            ),
            trailing: Icon(
              Icons.chevron_right_rounded,
              color: isDark ? Colors.white54 : Colors.black45,
            ),
            onTap: () => _pushSettingsPage(context, const BeatBossLogsScreen()),
          ),
        ]),
      ],
    ]);
  }
}

class _CustomFuturesSettingsPage extends StatelessWidget {
  const _CustomFuturesSettingsPage();

  @override
  Widget build(BuildContext context) => _SettingsPageScaffold(
        title: 'Visualizer & artwork',
        children: [
          CustomFuturesSettingsSection(showIosFeatures: PlatformHelper.isIOS)
        ],
      );
}

class _AboutSettingsPage extends StatelessWidget {
  const _AboutSettingsPage();

  @override
  Widget build(BuildContext context) {
    final isDark = context.watch<SettingsService>().isDarkMode;
    final strings = AppStrings.of(context);
    return _SettingsPageScaffold(title: strings.about, children: [
      _SettingsSection(
        title: strings.about,
        isDark: isDark,
        children: [
          ListTile(
            leading: Icon(
              Icons.info_outline_rounded,
              color: isDark ? Colors.white70 : Colors.black54,
            ),
            title: Text(
              '${strings.versionLabel} ${UpdateService.currentVersion} (Flutter)',
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
            subtitle: Text(
              'BeatBoss · Cross-platform modular music player',
              style: TextStyle(
                fontSize: 12,
                color: isDark ? Colors.white54 : Colors.black54,
              ),
            ),
          ),
          if (!kIsWeb) ...[
            if (!UpdateService.isFdroid)
              Builder(
                builder: (context) {
                  final updater = context.watch<UpdateService>();
                  final available = updater.availableUpdate;
                  final isChecking = updater.status == UpdateStatus.checking;
                  final subtitle = isChecking
                      ? strings.checkingUpdates
                      : available != null
                          ? strings.updateAvailableVer(available.version)
                          : strings.checkNewReleases;
                  return ListTile(
                    leading: Icon(
                      Icons.system_update_rounded,
                      color: available != null
                          ? AppTheme.primaryGreen
                          : (isDark ? Colors.white70 : Colors.black54),
                    ),
                    title: Text(
                      strings.appUpdates,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    subtitle: Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: 12,
                        color: available != null
                            ? AppTheme.primaryGreen
                            : (isDark ? Colors.white54 : Colors.black54),
                      ),
                    ),
                    trailing: FilledButton.tonal(
                      onPressed: isChecking
                          ? null
                          : () => const SettingsScreen()
                              ._handleCheckForUpdates(context, updater),
                      child: isChecking
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                              ),
                            )
                          : Text(
                              available != null
                                  ? strings.updateNow
                                  : strings.checkForUpdates,
                            ),
                    ),
                    onTap: isChecking
                        ? null
                        : () => const SettingsScreen()
                            ._handleCheckForUpdates(context, updater),
                  );
                },
              ),
          ],
          ListTile(
            leading: Icon(
              Icons.code_rounded,
              color: isDark ? Colors.white70 : Colors.black54,
            ),
            title: Text(
              strings.sourceRepository,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
            subtitle: Text(
              'github.com/TheVolecitor/BeatBoss · CC BY-NC 4.0',
              style: TextStyle(
                fontSize: 12,
                color: isDark ? Colors.white54 : Colors.black54,
              ),
            ),
            trailing: Icon(
              Icons.open_in_new_rounded,
              size: 18,
              color: isDark ? Colors.white54 : Colors.black45,
            ),
            onTap: () => launchUrl(
              Uri.parse('https://github.com/TheVolecitor/BeatBoss'),
              mode: LaunchMode.externalApplication,
            ),
          ),
        ],
      ),
    ]);
  }
}

class _SettingsNavRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final bool isDark;
  final VoidCallback onTap;
  final Color? badgeColor;

  const _SettingsNavRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.isDark,
    required this.onTap,
    this.badgeColor,
  });

  @override
  Widget build(BuildContext context) {
    final uiStyle =
        context.select<SettingsService, AppUiStyle>((s) => s.uiStyle);
    final scheme = Theme.of(context).colorScheme;

    if (uiStyle == AppUiStyle.aurora) {
      return InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            children: [
              Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  color: badgeColor ?? scheme.primary,
                  borderRadius: BorderRadius.circular(9),
                ),
                child: Icon(icon, color: Colors.white, size: 18),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w700,
                    color: scheme.onSurface,
                  ),
                ),
              ),
              if (subtitle.isNotEmpty)
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 165),
                  child: Text(
                    subtitle,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.end,
                    style: TextStyle(
                      fontSize: 13,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ),
              const SizedBox(width: 2),
              Icon(
                Directionality.of(context) == TextDirection.rtl
                    ? Broken.arrow_left_3
                    : Broken.arrow_right_3,
                size: 18,
                color: scheme.onSurfaceVariant,
              ),
            ],
          ),
        ),
      );
    }

    if (uiStyle == AppUiStyle.liquid) {
      return GlassListTile(
        leading: Container(
          width: 30,
          height: 30,
          decoration: BoxDecoration(
            color: badgeColor ?? scheme.primary,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, color: Colors.white, size: 17),
        ),
        title: Text(
          title,
          style: TextStyle(
            fontFamily: Theme.of(context).textTheme.bodyMedium?.fontFamily,
            fontSize: 15,
            fontWeight: FontWeight.w600,
            color: isDark ? Colors.white : Colors.black,
          ),
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (subtitle.isNotEmpty)
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 165),
                child: Text(
                  subtitle,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.end,
                  style: TextStyle(
                    fontFamily:
                        Theme.of(context).textTheme.bodyMedium?.fontFamily,
                    fontSize: 12.5,
                    color: isDark ? Colors.white54 : Colors.black54,
                  ),
                ),
              ),
            GlassListTile.chevron,
          ],
        ),
        onTap: onTap,
      );
    }

    if (uiStyle == AppUiStyle.mornye) {
      return InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
          child: Row(
            children: [
              Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  color: badgeColor ?? scheme.primary,
                  borderRadius: BorderRadius.circular(7),
                ),
                child: Icon(icon, color: Colors.white, size: 17),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: isDark ? Colors.white : Colors.black,
                  ),
                ),
              ),
              if (subtitle.isNotEmpty)
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 165),
                  child: Text(
                    subtitle,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.end,
                    style: TextStyle(
                      fontSize: 13,
                      color: isDark ? Colors.white54 : Colors.black54,
                    ),
                  ),
                ),
              Icon(
                Directionality.of(context) == TextDirection.rtl
                    ? CupertinoIcons.chevron_back
                    : CupertinoIcons.chevron_forward,
                size: 16,
                color: isDark ? Colors.white38 : Colors.black38,
              ),
            ],
          ),
        ),
      );
    }

    // Grouped-card row: coloured icon tile, the label, then the current value
    // on the right so the hub answers "what is it set to" without opening the
    // page, and a chevron that flips with the reading direction.
    // A short value (a theme name, "Theme default") fits on the trailing edge.
    // A sentence would only ever be cut off there, so it becomes the row's
    // second line instead of a truncated value. The label keeps the larger
    // share of the row so a long word is never split down the middle.
    final sentence = subtitle.length > 24;
    final valueStyle = TextStyle(
      fontSize: 13.5,
      color: isDark ? Colors.white54 : Colors.black45,
    );
    final labelStyle = TextStyle(
      fontSize: 15.5,
      fontWeight: FontWeight.w600,
      color: isDark ? Colors.white : Colors.black,
    );
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
        child: Row(
          children: [
            Container(
              width: 30,
              height: 30,
              decoration: BoxDecoration(
                color: badgeColor ?? scheme.primary,
                borderRadius: BorderRadius.circular(9),
              ),
              child: Icon(icon, color: Colors.white, size: 18),
            ),
            const SizedBox(width: 12),
            Expanded(
              flex: 3,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: labelStyle),
                  if (sentence) ...[
                    const SizedBox(height: 2),
                    Text(subtitle,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: valueStyle),
                  ],
                ],
              ),
            ),
            if (subtitle.isNotEmpty && !sentence) ...[
              const SizedBox(width: 10),
              Flexible(
                flex: 2,
                child: Text(subtitle,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.end,
                    style: valueStyle),
              ),
            ],
            const SizedBox(width: 2),
            Icon(
              Directionality.of(context) == TextDirection.rtl
                  ? Icons.chevron_left_rounded
                  : Icons.chevron_right_rounded,
              size: 20,
              color: isDark ? Colors.white30 : Colors.black26,
            ),
          ],
        ),
      ),
    );
  }
}

class _SettingsPageScaffold extends StatelessWidget {
  final String title;
  final List<Widget> children;

  const _SettingsPageScaffold({
    required this.title,
    required this.children,
  });

  @override
  Widget build(BuildContext context) {
    final uiStyle =
        context.select<SettingsService, AppUiStyle>((s) => s.uiStyle);
    final isDark = context.select<SettingsService, bool>((s) => s.isDarkMode);
    if (uiStyle == AppUiStyle.liquid && !MotionScope.opaqueSurfaces(context)) {
      return GlassScaffold(
        backgroundColor: LiquidGlassTheme.scaffoldBackground(isDark),
        appBar: GlassAppBar(
          surfaceStyle: GlassAppBarSurfaceStyle.transparent,
          leading: Navigator.canPop(context)
              ? GlassIconButton(
                  icon: const Icon(CupertinoIcons.back),
                  onPressed: () => Navigator.of(context).maybePop(),
                )
              : null,
          title: Text(title,
              style: TextStyle(
                  fontFamily:
                      Theme.of(context).textTheme.titleLarge?.fontFamily,
                  fontWeight: FontWeight.bold)),
        ),
        body: Material(
          type: MaterialType.transparency,
          child: Stack(children: [
            Positioned.fill(child: _SettingsGlassBackdrop(isDark: isDark)),
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 800),
                child: SilkyScroll(
                  builder: (context, controller, physics, _) {
                    final safePad = MediaQuery.paddingOf(context);
                    final viewTop = MediaQuery.viewPaddingOf(context).top;
                    final baseTop =
                        safePad.top > viewTop ? safePad.top : viewTop;
                    final topOffset = safePad.top > viewTop + 36
                        ? safePad.top + 12.0
                        : baseTop + 68.0;
                    return ListView(
                      controller: controller,
                      physics: physics,
                      padding: EdgeInsets.fromLTRB(
                        20,
                        topOffset,
                        20,
                        safePad.bottom + 40,
                      ),
                      children: children,
                    );
                  },
                ),
              ),
            ),
          ]),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 800),
          child: SilkyScroll(
            builder: (context, controller, physics, _) => ListView(
              controller: controller,
              physics: physics,
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 40),
              children: children,
            ),
          ),
        ),
      ),
    );
  }
}

class _ColorThemeSettingsPage extends StatelessWidget {
  const _ColorThemeSettingsPage();

  Future<void> _showCustomAccentPicker(
    BuildContext context,
    SettingsService settings,
    Color initialColor,
  ) async {
    var picked = initialColor;
    final s = AppStrings.of(context);
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        insetPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 24),
        contentPadding: const EdgeInsets.fromLTRB(12, 16, 12, 12),
        title: Text(s.customColor),
        content: SingleChildScrollView(
          child: ColorPicker(
            pickerColor: picked,
            onColorChanged: (color) => picked = color,
            enableAlpha: false,
            hexInputBar: true,
            pickerAreaHeightPercent: 0.7,
            portraitOnly: true,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(s.cancel),
          ),
          FilledButton(
            onPressed: () {
              settings.setAccentColor(picked.toARGB32());
              Navigator.of(ctx).pop();
            },
            child: Text(s.apply),
          ),
        ],
      ),
    );
  }

  String _fontName(SettingsService settings) {
    final family = settings.fontFamily;
    if (family == null && settings.uiStyle == AppUiStyle.liquid) {
      return 'Google Sans Flex';
    }
    for (final preset in SettingsService.builtInFonts) {
      if (preset.family == family) return preset.label;
    }
    for (final font in settings.customFonts) {
      if (font.family == family) return font.name;
    }
    return family ?? 'System Default';
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsService>();
    final strings = AppStrings.of(context);
    final current = Color(settings.accentColorValue);
    return _SettingsPageScaffold(title: strings.themeAndColors, children: [
      AccentThemePicker(
        current: current,
        fontLabel: strings.appFont,
        fontValue: _fontName(settings),
        onFont: () => Navigator.of(context).push(MaterialPageRoute<void>(
          builder: (_) => const _AppearanceSettingsPage(fontsOnly: true),
        )),
        onCustom: () => _showCustomAccentPicker(context, settings, current),
        onPreview: (index) =>
            Navigator.of(context).push(MaterialPageRoute<void>(
          builder: (_) => _AccentThemeDetailPage(index: index),
        )),
      ),
    ]);
  }
}

class _AccentThemeDetailPage extends StatefulWidget {
  const _AccentThemeDetailPage({required this.index});
  final int index;

  @override
  State<_AccentThemeDetailPage> createState() => _AccentThemeDetailPageState();
}

class _AccentThemeDetailPageState extends State<_AccentThemeDetailPage> {
  bool _saving = false;
  double? _draftTint;

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsService>();
    final preset = AppTheme.accentPresets[widget.index];
    return _SettingsPageScaffold(title: preset.name, children: [
      AccentThemeDetail(
        index: widget.index,
        current: Color(settings.accentColorValue),
        savedTint: settings.liquidDockTint,
        tint: _draftTint ?? settings.liquidDockTint,
        onTintChanged:
            _saving ? null : (value) => setState(() => _draftTint = value),
        onApply: _saving
            ? null
            : () async {
                setState(() => _saving = true);
                BeatBossHaptics.tap(settings);
                try {
                  await settings.applyAccentTheme(preset.color.toARGB32(),
                      _draftTint ?? settings.liquidDockTint);
                  if (context.mounted &&
                      ModalRoute.of(context)?.isCurrent == true) {
                    Navigator.of(context).pop();
                  }
                } catch (_) {
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                          content: Text('Could not save the theme settings.')),
                    );
                  }
                } finally {
                  if (mounted) setState(() => _saving = false);
                }
              },
      ),
    ]);
  }
}

// ========== APPEARANCE SUBPAGE ==========

class _AppearanceSettingsPage extends StatefulWidget {
  const _AppearanceSettingsPage(
      {this.advanced = false, this.fontsOnly = false});
  final bool advanced;
  final bool fontsOnly;

  @override
  State<_AppearanceSettingsPage> createState() =>
      _AppearanceSettingsPageState();
}

class _AppearanceSettingsPageState extends State<_AppearanceSettingsPage> {

  bool _importingFont = false;

  Future<void> _pickAndImportFont(SettingsService settings) async {
    if (_importingFont) return;
    setState(() => _importingFont = true);
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: const ['ttf', 'otf'],
        withData: kIsWeb,
      );
      if (result == null || result.files.isEmpty) return;
      final file = result.files.first;
      final entry = await settings.importCustomFont(
        fileName: file.name,
        sourcePath: file.path,
        bytes: file.bytes,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            entry != null
                ? 'Imported & applied "${entry.name}"'
                : 'Could not load font file "${file.name}"',
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _importingFont = false);
    }
  }

  Widget _appFontPanel(AppStrings s, SettingsService settings, bool isDark) =>
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  s.appFont,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: isDark ? Colors.white : Colors.black,
                  ),
                ),
                TextButton.icon(
                  onPressed: _importingFont
                      ? null
                      : () => _pickAndImportFont(settings),
                  style: TextButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  ),
                  icon: _importingFont
                      ? const SizedBox(
                          width: 14,
                          height: 14,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.add_rounded, size: 17),
                  label: Text(
                    _importingFont ? 'Importing...' : s.importFont,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final preset in SettingsService.builtInFonts)
                  _FontOptionCard(
                    label: preset.label,
                    fontFamily: preset.family,
                    selected: settings.fontFamily == preset.family,
                    isDark: isDark,
                    onTap: () => settings.setFontFamily(preset.family),
                  ),
                for (final custom in settings.customFonts)
                  _FontOptionCard(
                    label: custom.name,
                    fontFamily: custom.family,
                    selected: settings.fontFamily == custom.family,
                    isDark: isDark,
                    onTap: () => settings.setFontFamily(custom.family),
                    onDelete: () => settings.removeCustomFont(custom.family),
                  ),
              ],
            ),
          ],
        ),
      );

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsService>();
    final s = AppStrings.of(context);
    final isDark = settings.isDarkMode;

    if (widget.fontsOnly) {
      return _SettingsPageScaffold(title: s.appFont, children: [
        _SettingsSection(
            title: s.appFont,
            isDark: isDark,
            children: [_appFontPanel(s, settings, isDark)]),
      ]);
    }

    return _SettingsPageScaffold(
      title: widget.advanced ? 'Display & player' : s.appearance,
      children: [
        if (!widget.advanced)
          _SettingsSection(
            title: s.themeAndColors,
            isDark: isDark,
            children: [
              ListTile(
                leading: const Icon(Icons.dashboard_customize_outlined),
                title: Text(s.uiTheme),
                subtitle: Text(styleName(s, settings.uiStyle)),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => _pushSettingsPage(context, const AppearanceGallery()),
              ),
              ListTile(
                leading: const Icon(Icons.dark_mode_outlined),
                title: Text(s.darkMode),
                subtitle: Text(s.darkModeSub),
                trailing: _ThemedSwitch(
                  value: isDark,
                  onChanged: (_) => settings.toggleTheme(),
                  activeThumbColor: AppTheme.primaryGreen,
                ),
              ),
              ListTile(
                leading: const Icon(Icons.auto_awesome_outlined),
                title: Text(s.dynamicPlayerColors),
                subtitle: Text(s.dynamicPlayerColorsSub),
                trailing: _ThemedSwitch(
                  value: settings.useDynamicPlayerColors,
                  onChanged: (v) => settings.setUseDynamicPlayerColors(v),
                  activeThumbColor: AppTheme.primaryGreen,
                ),
              ),
              _buildResponsiveDropdownTile<String>(
                context: context,
                isDark: isDark,
                icon: Icons.language_rounded,
                title: AppStrings.of(context).languageSettingTitle,
                subtitle: AppStrings.of(context).languageSettingSubtitle,
                value: AppStrings.supportedLanguages
                        .any((l) => l.code == settings.localeCode)
                    ? settings.localeCode
                    : 'en',
                dropdownColor: isDark ? const Color(0xFF282828) : Colors.white,
                selectedLabels: [
                  for (final lang in AppStrings.supportedLanguages)
                    lang.displayLabel,
                ],
                items: [
                  for (final lang in AppStrings.supportedLanguages)
                    DropdownMenuItem(
                      value: lang.code,
                      child: Text(lang.displayLabel),
                    ),
                ],
                onChanged: (code) {
                  if (code != null) settings.setLocaleCode(code);
                },
              ),
            ],
          ),
        if (widget.advanced) ...[
          _SettingsSection(
            title: s.typographyAndFonts,
            isDark: isDark,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: (isDark ? Colors.white : Colors.black)
                        .withValues(alpha: 0.035),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: (isDark ? Colors.white : Colors.black)
                          .withValues(alpha: 0.07),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              'Now Playing - BeatBoss',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                color: isDark ? Colors.white : Colors.black,
                              ),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color:
                                  AppTheme.primaryGreen.withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              '${(settings.fontScale * 100).round()}%',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: AppTheme.primaryGreen,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'The quick brown fox jumps over the lazy dog • 123456',
                        style: TextStyle(
                          fontSize: 12.5,
                          color: isDark ? Colors.white70 : Colors.black87,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.format_size_rounded,
                          size: 18,
                          color: isDark ? Colors.white70 : Colors.black87,
                        ),
                        const SizedBox(width: 10),
                        Text(
                          s.textSize,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: isDark ? Colors.white : Colors.black,
                          ),
                        ),
                        const Spacer(),
                        if ((settings.fontScale - 1.0).abs() > 0.01)
                          TextButton.icon(
                            onPressed: () => settings.setFontScale(1.0),
                            style: TextButton.styleFrom(
                              visualDensity: VisualDensity.compact,
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 8),
                            ),
                            icon:
                                const Icon(Icons.restart_alt_rounded, size: 15),
                            label: Text(s.reset),
                          ),
                      ],
                    ),
                    Row(
                      children: [
                        Text(
                          'A',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: isDark ? Colors.white54 : Colors.black54,
                          ),
                        ),
                        Expanded(
                          child: Slider(
                            value: settings.fontScale,
                            min: 0.80,
                            max: 1.40,
                            divisions: 12,
                            activeColor: AppTheme.primaryGreen,
                            onChanged: (v) => settings.setFontScale(v),
                          ),
                        ),
                        Text(
                          'A',
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                            color: isDark ? Colors.white70 : Colors.black87,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              Divider(
                height: 1,
                indent: 16,
                endIndent: 16,
                color: (isDark ? Colors.white : Colors.black)
                    .withValues(alpha: 0.06),
              ),
              _appFontPanel(s, settings, isDark),
            ],
          ),
          const SizedBox(height: 20),
          _SettingsSection(
            title: s.fullscreenPlayerAndSeekbar,
            isDark: isDark,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      s.seekbarStyle,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: isDark ? Colors.white70 : Colors.black87,
                      ),
                    ),
                    const SizedBox(height: 8),
                    SeekbarChoices(
                      key: ValueKey(settings.uiStyle),
                      current: settings.seekbarStyle,
                      thickness: settings.seekbarHeight,
                      amplitude: settings.wavyAmplitude,
                      onApply: settings.setSeekbarStyle,
                    ),
                    const SizedBox(height: 8),
                  ],
                ),
              ),
              ListTile(
                leading: const Icon(Icons.line_weight_rounded),
                title: Text(s.seekbarThickness),
                subtitle:
                    Text('${settings.seekbarHeight.toStringAsFixed(1)} px'),
                trailing: SizedBox(
                  width: 150,
                  child: Slider(
                    value: settings.seekbarHeight,
                    min: 2.0,
                    max: 6.0,
                    divisions: 8,
                    activeColor: AppTheme.primaryGreen,
                    onChanged: (v) => settings.setSeekbarHeight(v),
                  ),
                ),
              ),
              if (settings.seekbarStyle == 'wavy')
                ListTile(
                  leading: const Icon(Icons.waves_rounded),
                  title: Text(s.wavySquiggleHeight),
                  subtitle:
                      Text('${settings.wavyAmplitude.toStringAsFixed(1)} px'),
                  trailing: SizedBox(
                    width: 150,
                    child: Slider(
                      value: settings.wavyAmplitude,
                      min: 1.5,
                      max: 6.0,
                      divisions: 9,
                      activeColor: AppTheme.primaryGreen,
                      onChanged: (v) => settings.setWavyAmplitude(v),
                    ),
                  ),
                ),
              ListTile(
                leading: const Icon(Icons.rounded_corner_rounded),
                title: Text(s.coverArtCorners),
                subtitle: Text(s.coverArtCornersSub),
                trailing: DropdownButton<double>(
                  value:
                      const [6.0, 16.0, 26.0].contains(settings.playerArtRadius)
                          ? settings.playerArtRadius
                          : 16.0,
                  underline: const SizedBox.shrink(),
                  items: [
                    DropdownMenuItem(value: 6.0, child: Text(s.sharp)),
                    DropdownMenuItem(value: 16.0, child: Text(s.rounded)),
                    DropdownMenuItem(value: 26.0, child: Text(s.soft)),
                  ],
                  onChanged: (v) {
                    if (v != null) settings.setPlayerArtRadius(v);
                  },
                ),
              ),
              ListTile(
                leading: const Icon(Icons.layers_outlined),
                title: Text(s.coverArtShadow),
                subtitle: Text(s.coverArtShadowSub),
                trailing: _ThemedSwitch(
                  value: settings.playerArtShadow,
                  onChanged: (v) => settings.setPlayerArtShadow(v),
                  activeThumbColor: AppTheme.primaryGreen,
                ),
              ),
              ListTile(
                leading: const Icon(Icons.wallpaper_outlined),
                title: Text(s.blurredBackdrop),
                subtitle: Text(s.blurredBackdropSub),
                trailing: _ThemedSwitch(
                  value: settings.playerShowBgArt,
                  onChanged: (v) => settings.setPlayerShowBgArt(v),
                  activeThumbColor: AppTheme.primaryGreen,
                ),
              ),
              ListTile(
                leading: const Icon(Icons.motion_photos_on_outlined),
                title: Text(s.animatedCoverArt),
                subtitle: Text(s.animatedCoverArtSub),
                trailing: _ThemedSwitch(
                  value: settings.animatedCoverArt,
                  onChanged: (v) => settings.setAnimatedCoverArt(v),
                  activeThumbColor: AppTheme.primaryGreen,
                ),
              ),
              ListTile(
                leading: const Icon(Icons.blur_on_outlined),
                title: Text(s.backgroundBlur),
                subtitle: Text('${settings.playerBgBlur.round()} px'),
                trailing: SizedBox(
                  width: 150,
                  child: Slider(
                    value: settings.playerBgBlur,
                    min: 0,
                    max: 90,
                    divisions: 9,
                    activeColor: AppTheme.primaryGreen,
                    onChanged: (v) => settings.setPlayerBgBlur(v),
                  ),
                ),
              ),
              ListTile(
                leading: const Icon(Icons.opacity_outlined),
                title: Text(s.backdropDim),
                subtitle:
                    Text('${(settings.playerGradientOpacity * 100).round()}%'),
                trailing: SizedBox(
                  width: 150,
                  child: Slider(
                    value: settings.playerGradientOpacity,
                    min: 0.35,
                    max: 0.95,
                    divisions: 12,
                    activeColor: AppTheme.primaryGreen,
                    onChanged: (v) => settings.setPlayerGradientOpacity(v),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          _SettingsSection(
            title: s.listsCardsLyrics,
            isDark: isDark,
            children: [
              ListTile(
                leading: const Icon(Icons.text_rotation_none_rounded),
                title: Text(s.marqueeTitle),
                subtitle: Text(s.marqueeSub),
                trailing: _ThemedSwitch(
                  value: settings.enableMarquee,
                  onChanged: (v) => settings.setEnableMarquee(v),
                  activeThumbColor: AppTheme.primaryGreen,
                ),
              ),
              ListTile(
                leading: const Icon(Icons.speed_rounded),
                title: Text(s.highFpsMode),
                subtitle: Text(s.highFpsModeSub),
                trailing: _ThemedSwitch(
                  value: settings.highFpsMode,
                  onChanged: (v) => settings.setHighFpsMode(v),
                  activeThumbColor: AppTheme.primaryGreen,
                ),
              ),
              ListTile(
                leading: const Icon(Icons.density_small_rounded),
                title: Text(s.compactTrackLists),
                subtitle: Text(s.compactTrackListsSub),
                trailing: _ThemedSwitch(
                  value: settings.compactTrackList,
                  onChanged: (v) => settings.setCompactTrackList(v),
                  activeThumbColor: AppTheme.primaryGreen,
                ),
              ),
              ListTile(
                leading: const Icon(Icons.image_outlined),
                title: Text(s.showTrackArt),
                subtitle: Text(s.showTrackArtSub),
                trailing: _ThemedSwitch(
                  value: settings.showTrackArtInLists,
                  onChanged: (v) => settings.setShowTrackArtInLists(v),
                  activeThumbColor: AppTheme.primaryGreen,
                ),
              ),
              ListTile(
                leading: const Icon(Icons.high_quality_outlined),
                title: Text(s.showQualityBadges),
                subtitle: Text(s.showQualityBadgesSub),
                trailing: _ThemedSwitch(
                  value: settings.showQualityBadges,
                  onChanged: (v) => settings.setShowQualityBadges(v),
                  activeThumbColor: AppTheme.primaryGreen,
                ),
              ),
              ListTile(
                leading: const Icon(Icons.subtitles_outlined),
                title: Text(s.wordSyncedLyrics),
                subtitle: Text(s.wordSyncedLyricsSub),
                trailing: _ThemedSwitch(
                  value: settings.wordSyncedLyrics,
                  onChanged: (v) => settings.setWordSyncedLyrics(v),
                  activeThumbColor: AppTheme.primaryGreen,
                ),
              ),
              ListTile(
                title: Text(s.cardCornerRadius),
                subtitle: Text(s.cardCornerRadiusSub),
                leading: SizedBox.square(
                  dimension: 44,
                  child: CoverFrame(
                    style: settings.uiStyle,
                    preference: settings.cardRadius,
                    child: const CoverArt(
                      seed: 'Midnight', imageUrl: null, iconSize: 22,
                    ),
                  ),
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => CoverChoices.edit(context, settings),
              ),
              ListTile(
                leading: const Icon(Icons.lyrics_outlined),
                title: Text(s.lyrics),
                subtitle: Text(
                    '${s.lyricsTextSize} · ${settings.lyricsFontSize.round()} pt'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () =>
                    _pushSettingsPage(context, const LyricsAppearancePage()),
              ),
              ListTile(
                leading: const Icon(Icons.translate_rounded),
                title: const Text('Side-by-Side Transliteration'),
                subtitle: const Text(
                  'Show original lyrics slightly dimmed above transliterated lines',
                ),
                trailing: _ThemedSwitch(
                  value: settings.lyricsDualScript,
                  onChanged: (v) => settings.setLyricsDualScript(v),
                  activeThumbColor: AppTheme.primaryGreen,
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }
}

// ========== GENERAL & PLAYBACK SUBPAGE ==========

class _GeneralSettingsPage extends StatelessWidget {
  const _GeneralSettingsPage({this.advanced = false});
  final bool advanced;

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsService>();
    final isDark = settings.isDarkMode;
    final s = AppStrings.of(context);

    return _SettingsPageScaffold(
      title: advanced ? 'Playback & audio' : s.playbackSection,
      children: [
        _SettingsSection(
          title: s.playbackSection,
          isDark: isDark,
          children: [
            if (advanced) ...[
              if (!kIsWeb)
                _SettingsNavRow(
                  icon: Icons.surround_sound_outlined,
                  title: 'Immersive 3D Audio',
                  subtitle: settings.bitPerfectMode
                      ? s.bypassedBitPerfect
                      : 'Binaural Convolver · ${settings.hrirEnabled ? '${s.onLabel} (${settings.hrirName ?? 'oal_dflt.wav'})' : s.offLabel}',
                  isDark: isDark,
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const HrirSettingsPage()),
                  ),
                ),
              ListTile(
                leading: const Icon(Icons.bolt),
                title: Text(s.instantTrackSwitching),
                subtitle: Text(s.instantTrackSwitchingSub),
                trailing: _ThemedSwitch(
                  value: settings.enablePrefetch,
                  onChanged: (val) => settings.setEnablePrefetch(val),
                  activeThumbColor: AppTheme.primaryGreen,
                ),
              ),
              if (settings.enablePrefetch)
                ListTile(
                  leading: const SizedBox(width: 24),
                  title: Text(s.prefetchDuration),
                  subtitle: Text(s.nSeconds(settings.prefetchDuration)),
                  trailing: _buildStepper(
                    currentValue: settings.prefetchDuration,
                    step: 5,
                    minValue: 0,
                    isDark: isDark,
                    onChanged: (val) => settings.setPrefetchDuration(val),
                  ),
                ),
              ListTile(
                leading: const Icon(Icons.replay_10),
                title: Text(s.podcastSkipBack),
                subtitle: Text(s.nSeconds(settings.podcastBackwardSeconds)),
                trailing: _buildStepper(
                  currentValue: settings.podcastBackwardSeconds,
                  step: 5,
                  minValue: 5,
                  isDark: isDark,
                  onChanged: (val) => settings.setPodcastBackwardSeconds(val),
                ),
              ),
              ListTile(
                leading: const Icon(Icons.forward_30),
                title: Text(s.podcastSkipForward),
                subtitle: Text(s.nSeconds(settings.podcastForwardSeconds)),
                trailing: _buildStepper(
                  currentValue: settings.podcastForwardSeconds,
                  step: 5,
                  minValue: 5,
                  isDark: isDark,
                  onChanged: (val) => settings.setPodcastForwardSeconds(val),
                ),
              ),
            ] else ...[
              ListTile(
                leading: const Icon(Icons.link_rounded),
                title: const Text('Gapless Playback'),
                subtitle: const Text(
                  'Pre-buffer next track for seamless zero-gap transitions',
                ),
                trailing: _ThemedSwitch(
                  value: settings.gaplessPlayback,
                  onChanged: settings.bitPerfectMode
                      ? null
                      : (val) => settings.setGaplessPlayback(val),
                  activeThumbColor: AppTheme.primaryGreen,
                ),
              ),
              ListTile(
                leading: const Icon(Icons.auto_fix_high_rounded),
                title: const Text('Smart Crossfade (AutoMix)'),
                subtitle: const Text(
                  'Adaptive transitions; keeps gapless flow on same-album tracks',
                ),
                trailing: _ThemedSwitch(
                  value: settings.smartCrossfade,
                  onChanged: settings.bitPerfectMode
                      ? null
                      : (val) => settings.setSmartCrossfade(val),
                  activeThumbColor: AppTheme.primaryGreen,
                ),
              ),
              Opacity(
                opacity: (settings.bitPerfectMode || settings.smartCrossfade)
                    ? 0.45
                    : 1.0,
                child: ListTile(
                  leading: const Icon(Icons.swap_horiz),
                  title: Text(s.crossfadeDuration),
                  subtitle: Text(
                    settings.bitPerfectMode
                        ? s.disabledBitPerfect
                        : settings.smartCrossfade
                            ? 'Disabled while Smart Crossfade (AutoMix) is active'
                            : (settings.crossfadeDuration > 0
                                ? s.nSeconds(settings.crossfadeDuration)
                                : s.offLabel),
                  ),
                  trailing: IgnorePointer(
                    ignoring:
                        settings.bitPerfectMode || settings.smartCrossfade,
                    child: _buildStepper(
                      currentValue: settings.crossfadeDuration,
                      step: 1,
                      minValue: 0,
                      isDark: isDark,
                      onChanged: (val) => settings.setCrossfadeDuration(val),
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
        if (!kIsWeb) ...[
          const SizedBox(height: 20),
          _SettingsSection(
            title: advanced ? s.audioOutputAndEq : 'Listening tools',
            isDark: isDark,
            children: [
              if (advanced) ...[
                ListTile(
                  leading: const Icon(Icons.high_quality_outlined),
                  title: Text(s.bitPerfectMode),
                  subtitle: Text(
                    s.bitPerfectModeSub,
                  ),
                  trailing: _ThemedSwitch(
                    value: settings.bitPerfectMode,
                    onChanged: (val) => settings.setBitPerfectMode(val),
                    activeThumbColor: AppTheme.primaryGreen,
                  ),
                ),
                ListTile(
                  enabled: !settings.bitPerfectMode,
                  leading: const Icon(Icons.graphic_eq_rounded),
                  title: const Text('Loudness Normalization'),
                  subtitle: Text(
                    settings.bitPerfectMode
                        ? s.bypassedBitPerfect
                        : 'Balance volume across tracks & sources (EBU R128)',
                  ),
                  trailing: _ThemedSwitch(
                    value: settings.loudnessNormalization &&
                        !settings.bitPerfectMode,
                    onChanged: settings.bitPerfectMode
                        ? null
                        : (val) => settings.setLoudnessNormalization(val),
                    activeThumbColor: AppTheme.primaryGreen,
                  ),
                ),
                _buildResponsiveDropdownTile<String>(
                  context: context,
                  isDark: isDark,
                  icon: Icons.speaker_outlined,
                  title: s.audioOutputDriver,
                  subtitle: settings.audioDriver == 'auto'
                      ? s.autoRecommended
                      : settings.audioDriver,
                  value: settings.audioDriver,
                  dropdownColor:
                      isDark ? const Color(0xFF282828) : Colors.white,
                  selectedLabels: [
                    s.autoLabel,
                    'WASAPI',
                    'CoreAudio',
                    'PipeWire',
                    'PulseAudio',
                    'ALSA',
                    'AAudio',
                  ],
                  items: [
                    DropdownMenuItem(value: 'auto', child: Text(s.autoLabel)),
                    const DropdownMenuItem(
                        value: 'wasapi', child: Text('WASAPI (Windows)')),
                    const DropdownMenuItem(
                        value: 'coreaudio',
                        child: Text('CoreAudio (macOS/iOS)')),
                    const DropdownMenuItem(
                        value: 'pipewire', child: Text('PipeWire (Linux)')),
                    const DropdownMenuItem(
                        value: 'pulse', child: Text('PulseAudio (Linux)')),
                    const DropdownMenuItem(
                        value: 'alsa', child: Text('ALSA (Linux)')),
                    const DropdownMenuItem(
                        value: 'aaudio', child: Text('AAudio (Android)')),
                  ],
                  onChanged: (val) {
                    if (val != null) settings.setAudioDriver(val);
                  },
                ),
                _SettingsNavRow(
                  icon: Icons.equalizer_outlined,
                  title: s.equalizer,
                  subtitle: settings.bitPerfectMode
                      ? s.bypassedBitPerfect
                      : (settings.equalizerEnabled
                          ? '${s.onLabel} · ${settings.equalizerPreset}'
                          : s.offLabel),
                  isDark: isDark,
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => const _EqualizerSettingsPage()),
                  ),
                ),
              ] else ...[
                Consumer<AudioPlayerService>(
                  builder: (context, player, _) {
                    final rem = player.sleepTimerRemaining;
                    final sub = rem != null
                        ? '${rem.inMinutes}:${(rem.inSeconds % 60).toString().padLeft(2, '0')} remaining'
                        : (player.sleepAfterCurrentTrack
                            ? 'Stops after current track'
                            : s.offLabel);
                    return ListTile(
                      leading: Icon(
                        player.isSleepTimerActive
                            ? Icons.bedtime_rounded
                            : Icons.bedtime_outlined,
                        color: player.isSleepTimerActive
                            ? AppTheme.primaryGreen
                            : null,
                      ),
                      title: const Text('Sleep Timer'),
                      subtitle: Text(sub),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => showSleepTimerSheet(context),
                    );
                  },
                ),
              ],
            ],
          ),
        ],
      ],
    );
  }

  Widget _buildStepper({
    required int currentValue,
    required int step,
    required int minValue,
    required bool isDark,
    required ValueChanged<int> onChanged,
  }) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          icon: const Icon(Icons.remove),
          color: isDark ? Colors.white70 : Colors.black87,
          onPressed: currentValue <= minValue
              ? null
              : () => onChanged(currentValue - step),
        ),
        SizedBox(
          width: 35,
          child: Text(
            '$currentValue',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 16,
              color: isDark ? Colors.white : Colors.black,
            ),
          ),
        ),
        IconButton(
          icon: const Icon(Icons.add),
          color: isDark ? Colors.white70 : Colors.black87,
          onPressed: () => onChanged(currentValue + step),
        ),
      ],
    );
  }
}

Widget _buildResponsiveDropdownTile<T>({
  required BuildContext context,
  required bool isDark,
  required IconData icon,
  required String title,
  required String subtitle,
  required T value,
  required List<DropdownMenuItem<T>> items,
  required ValueChanged<T?>? onChanged,
  bool enabled = true,
  Color? dropdownColor,
  List<String>? selectedLabels,
  double trailingMaxWidth = 170,
}) {
  final isCompact = MediaQuery.sizeOf(context).width < 600;
  List<Widget> selectedBuilder(AlignmentGeometry align) => [
        for (var i = 0; i < items.length; i++)
          Align(
            alignment: align,
            child: DefaultTextStyle.merge(
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              child: (selectedLabels != null && i < selectedLabels.length)
                  ? Text(selectedLabels[i])
                  : items[i].child,
            ),
          ),
      ];

  return ListTile(
    enabled: enabled,
    leading: Icon(icon),
    title: Text(title),
    subtitle: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(subtitle),
        if (isCompact) ...[
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
            decoration: BoxDecoration(
              color: isDark
                  ? Colors.white.withValues(alpha: 0.06)
                  : Colors.black.withValues(alpha: 0.04),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: isDark
                    ? Colors.white.withValues(alpha: 0.12)
                    : Colors.black.withValues(alpha: 0.12),
              ),
            ),
            child: DropdownButton<T>(
              value: value,
              isExpanded: true,
              isDense: true,
              dropdownColor: dropdownColor,
              underline: const SizedBox.shrink(),
              selectedItemBuilder: (_) =>
                  selectedBuilder(AlignmentDirectional.centerStart),
              items: items,
              onChanged: onChanged,
            ),
          ),
        ],
      ],
    ),
    trailing: isCompact
        ? null
        : ConstrainedBox(
            constraints: BoxConstraints(maxWidth: trailingMaxWidth),
            child: DropdownButton<T>(
              value: value,
              isExpanded: true,
              isDense: true,
              dropdownColor: dropdownColor,
              alignment: AlignmentDirectional.centerEnd,
              underline: const SizedBox.shrink(),
              selectedItemBuilder: (_) =>
                  selectedBuilder(AlignmentDirectional.centerEnd),
              items: items,
              onChanged: onChanged,
            ),
          ),
  );
}

// ========== INTEGRATIONS & RECOMMENDATIONS SUBPAGE ==========

class _IntegrationsSettingsPage extends StatelessWidget {
  const _IntegrationsSettingsPage();

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsService>();
    final isDark = settings.isDarkMode;
    final providers = context.read<RecommendationService>().providers;
    final selected = !settings.recSourceEnabled
        ? SettingsService.recSourceOff
        : (providers.any((p) => p.id == settings.recProviderId)
            ? settings.recProviderId
            : providers.first.id);
    final sourceName = context.read<RecommendationService>().active.displayName;
    final s = AppStrings.of(context);

    return _SettingsPageScaffold(
      title: s.integrationsAndRecs,
      children: [
        _SettingsSection(
          title: 'Scrobbling & Accounts',
          isDark: isDark,
          children: [
            _LastFmTile(isDark: isDark),
            _ListenBrainzTile(isDark: isDark),
            _DiscordAccountTile(isDark: isDark),
          ],
        ),
        const SizedBox(height: 20),
        _SettingsSection(
          title: 'Recommendations',
          isDark: isDark,
          children: [
            if (!kIsWeb) ...[
              _buildResponsiveDropdownTile<String>(
                context: context,
                isDark: isDark,
                icon: Icons.hub_outlined,
                title: s.homeRecSource,
                subtitle: s.homeRecSourceSub,
                value: selected,
                items: [
                  for (final p in providers)
                    DropdownMenuItem<String>(
                      value: p.id,
                      child: Text(p.displayName),
                    ),
                  const DropdownMenuItem<String>(
                    value: SettingsService.recSourceOff,
                    child: Text('Off'),
                  ),
                ],
                onChanged: (id) {
                  if (id != null) settings.setRecProviderId(id);
                },
              ),
              ListTile(
                enabled: settings.recSourceEnabled,
                leading: const Icon(Icons.recommend_outlined),
                title: Text(s.personalRecs),
                subtitle: Text(s.personalRecsSub(sourceName)),
                trailing: _ThemedSwitch(
                  value: settings.useLastFmRecommendations,
                  onChanged: settings.recSourceEnabled
                      ? (val) => settings.setUseLastFmRecommendations(val)
                      : null,
                  activeThumbColor: AppTheme.primaryGreen,
                ),
              ),
              ListTile(
                enabled: settings.recSourceEnabled,
                leading: const Icon(Icons.auto_awesome),
                title: Text(s.autoplaySimilar),
                subtitle: Text(s.autoplaySimilarSub),
                trailing: _ThemedSwitch(
                  value: settings.autoplaySimilar,
                  onChanged: settings.recSourceEnabled
                      ? (val) => settings.setAutoplaySimilar(val)
                      : null,
                  activeThumbColor: AppTheme.primaryGreen,
                ),
              ),
              _buildResponsiveDropdownTile<String>(
                context: context,
                isDark: isDark,
                enabled: settings.recSourceEnabled && settings.autoplaySimilar,
                icon: Icons.queue_music_outlined,
                title: s.autoplayRadioSource,
                subtitle: s.autoplayRadioSourceSub,
                value: settings.autoplayProviderId ==
                            SettingsService.autoplayAuto ||
                        providers.any((p) =>
                            p.id == settings.autoplayProviderId &&
                            (!p.needsLogin || p.isLoggedIn) &&
                            p.capabilities
                                .contains(RecCapability.similarTracks))
                    ? settings.autoplayProviderId
                    : SettingsService.autoplayAuto,
                items: [
                  DropdownMenuItem(
                    value: SettingsService.autoplayAuto,
                    child: Text(s.autoLabel),
                  ),
                  for (final p in providers)
                    if ((!p.needsLogin || p.isLoggedIn) &&
                        p.capabilities.contains(RecCapability.similarTracks))
                      DropdownMenuItem(
                        value: p.id,
                        child: Text(p.displayName),
                      ),
                ],
                onChanged: settings.recSourceEnabled && settings.autoplaySimilar
                    ? (id) {
                        if (id != null) {
                          settings.setAutoplayProviderId(id);
                        }
                      }
                    : null,
              ),
              _buildResponsiveDropdownTile<String>(
                context: context,
                isDark: isDark,
                icon: Icons.manage_search_outlined,
                title: s.primaryResolveMethod,
                subtitle: s.primaryResolveMethodSub,
                value: settings.primaryResolveMethod ==
                        SettingsService.resolveMethodTitleArtist
                    ? SettingsService.resolveMethodTitleArtist
                    : SettingsService.resolveMethodIsrc,
                items: [
                  const DropdownMenuItem(
                    value: SettingsService.resolveMethodIsrc,
                    child: Text('ISRC'),
                  ),
                  DropdownMenuItem(
                    value: SettingsService.resolveMethodTitleArtist,
                    child: Text(s.titlePlusArtist),
                  ),
                ],
                onChanged: (method) {
                  if (method != null) {
                    settings.setPrimaryResolveMethod(method);
                  }
                },
              ),
            ],
            ListTile(
              leading: const Icon(Icons.extension_outlined),
              title: Text(s.addonRecommendations),
              subtitle: Text(s.addonRecommendationsSub),
              trailing: _ThemedSwitch(
                value: settings.useAddonCatalogRecommendations,
                onChanged: (val) =>
                    settings.setUseAddonCatalogRecommendations(val),
                activeThumbColor: AppTheme.primaryGreen,
              ),
            ),
            if (settings.useAddonCatalogRecommendations)
              for (var i = 0; i < settings.addonCatalogShelfOrder.length; i++)
                Builder(
                  builder: (context) {
                    final order = settings.addonCatalogShelfOrder;
                    final key = order[i];
                    final label = switch (key) {
                      'tracks' => 'Addon Tracks',
                      'albums' => s.albums,
                      'playlists' => s.playlists,
                      _ => key,
                    };
                    final icon = switch (key) {
                      'tracks' => Icons.music_note_outlined,
                      'albums' => Icons.album_outlined,
                      'playlists' => Icons.playlist_play_rounded,
                      _ => Icons.view_carousel_outlined,
                    };
                    final enabled = settings.isAddonCatalogShelfEnabled(key);
                    return ListTile(
                      leading: Icon(icon, size: 20),
                      title: Text(label),
                      subtitle: const Text('Reorder or toggle addon shelf'),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            visualDensity: VisualDensity.compact,
                            tooltip: 'Move up',
                            onPressed: i > 0
                                ? () {
                                    final next = List<String>.from(order);
                                    final item = next.removeAt(i);
                                    next.insert(i - 1, item);
                                    settings.setAddonCatalogShelfOrder(next);
                                  }
                                : null,
                            icon: const Icon(Icons.arrow_upward_rounded,
                                size: 18),
                          ),
                          IconButton(
                            visualDensity: VisualDensity.compact,
                            tooltip: 'Move down',
                            onPressed: i < order.length - 1
                                ? () {
                                    final next = List<String>.from(order);
                                    final item = next.removeAt(i);
                                    next.insert(i + 1, item);
                                    settings.setAddonCatalogShelfOrder(next);
                                  }
                                : null,
                            icon: const Icon(Icons.arrow_downward_rounded,
                                size: 18),
                          ),
                          _ThemedSwitch(
                            value: enabled,
                            onChanged: (v) =>
                                settings.setAddonCatalogShelfEnabled(key, v),
                            activeThumbColor: AppTheme.primaryGreen,
                          ),
                        ],
                      ),
                    );
                  },
                ),
          ],
        ),
        if (!kIsWeb) ...[
          const SizedBox(height: 20),
          _SettingsSection(
            title: s.discordRpc,
            isDark: isDark,
            children: [
              ListTile(
                leading: const Icon(Icons.headset_mic_outlined),
                title: Text(s.enableDiscordRpc),
                subtitle: Text(s.discordRpcSub),
                trailing: _ThemedSwitch(
                  value: settings.discordRpcEnabled,
                  onChanged: (val) => settings.setDiscordRpcEnabled(val),
                  activeThumbColor: AppTheme.primaryGreen,
                ),
              ),
              ListTile(
                enabled: settings.discordRpcEnabled,
                leading: const Icon(Icons.extension_rounded),
                title: Text(s.showAddonName),
                subtitle: Text(s.showAddonNameSub),
                trailing: _ThemedSwitch(
                  value: settings.discordShowAddonName,
                  onChanged: settings.discordRpcEnabled
                      ? (val) => settings.setDiscordShowAddonName(val)
                      : null,
                  activeThumbColor: AppTheme.primaryGreen,
                ),
              ),
              _buildResponsiveDropdownTile<String>(
                context: context,
                isDark: isDark,
                enabled: settings.discordRpcEnabled,
                icon: Icons.timer_outlined,
                title: s.timerDisplay,
                subtitle: s.timerDisplaySub,
                value: const ['bar', 'elapsed', 'off']
                        .contains(settings.discordTimerMode)
                    ? settings.discordTimerMode
                    : 'bar',
                items: [
                  DropdownMenuItem(value: 'bar', child: Text(s.progressBar)),
                  DropdownMenuItem(value: 'elapsed', child: Text(s.basicTimer)),
                  DropdownMenuItem(value: 'off', child: Text(s.offLabel)),
                ],
                onChanged: settings.discordRpcEnabled
                    ? (mode) {
                        if (mode != null) settings.setDiscordTimerMode(mode);
                      }
                    : null,
              ),
              ListTile(
                enabled: settings.discordRpcEnabled,
                leading: const Icon(Icons.album_outlined),
                title: Text(s.showAlbumName),
                subtitle: Text(s.showAlbumNameSub),
                trailing: _ThemedSwitch(
                  value: settings.discordShowAlbum,
                  onChanged: settings.discordRpcEnabled
                      ? (val) => settings.setDiscordShowAlbum(val)
                      : null,
                  activeThumbColor: AppTheme.primaryGreen,
                ),
              ),
              ListTile(
                enabled: settings.discordRpcEnabled,
                leading: const Icon(Icons.image_outlined),
                title: Text(s.showCoverArt),
                subtitle: Text(s.showCoverArtSub),
                trailing: _ThemedSwitch(
                  value: settings.discordShowCoverArt,
                  onChanged: settings.discordRpcEnabled
                      ? (val) => settings.setDiscordShowCoverArt(val)
                      : null,
                  activeThumbColor: AppTheme.primaryGreen,
                ),
              ),
              ListTile(
                enabled: settings.discordRpcEnabled,
                leading: const Icon(Icons.pause_circle_outline),
                title: Text(s.showPlayPauseBadge),
                subtitle: Text(s.showPlayPauseBadgeSub),
                trailing: _ThemedSwitch(
                  value: settings.discordShowPauseState,
                  onChanged: settings.discordRpcEnabled
                      ? (val) => settings.setDiscordShowPauseState(val)
                      : null,
                  activeThumbColor: AppTheme.primaryGreen,
                ),
              ),
              ListTile(
                enabled: settings.discordRpcEnabled,
                leading: const Icon(Icons.visibility_off_outlined),
                title: Text(s.clearOnPause),
                subtitle: Text(s.clearOnPauseSub),
                trailing: _ThemedSwitch(
                  value: settings.discordClearOnPause,
                  onChanged: settings.discordRpcEnabled
                      ? (val) => settings.setDiscordClearOnPause(val)
                      : null,
                  activeThumbColor: AppTheme.primaryGreen,
                ),
              ),
              ListTile(
                enabled: settings.discordRpcEnabled,
                leading: const Icon(Icons.link_rounded),
                title: Text(s.showVisitButton),
                trailing: _ThemedSwitch(
                  value: settings.discordShowButtons,
                  onChanged: settings.discordRpcEnabled
                      ? (val) => settings.setDiscordShowButtons(val)
                      : null,
                  activeThumbColor: AppTheme.primaryGreen,
                ),
              ),
              ListTile(
                enabled: settings.discordRpcEnabled,
                leading: const Icon(Icons.text_fields_rounded),
                title: Text(s.titleArtistOnly),
                subtitle: Text(s.titleArtistOnlySub),
                trailing: _ThemedSwitch(
                  value: settings.discordTitleArtistOnly,
                  onChanged: settings.discordRpcEnabled
                      ? (val) => settings.setDiscordTitleArtistOnly(val)
                      : null,
                  activeThumbColor: AppTheme.primaryGreen,
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }
}

// ========== DOWNLOADS & STORAGE SUBPAGE ==========

class _BackupRestoreSettingsPage extends StatelessWidget {
  const _BackupRestoreSettingsPage();

  Future<void> _showExportBbdatDialog(BuildContext context) async {
    bool incLibs = true;
    bool incAddons = false;
    bool incUser = true;
    bool incHistory = false;
    final ar = Localizations.localeOf(context).languageCode == 'ar';
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          title: const Text('Export Backup (.bbdat)'),
            scrollable: true,
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CheckboxListTile(
                value: incLibs,
                onChanged: (v) => setLocal(() => incLibs = v ?? false),
                title: const Text('Libraries'),
                subtitle: const Text('Playlists, folders, favourites & albums'),
                controlAffinity: ListTileControlAffinity.leading,
              ),
              CheckboxListTile(
                value: incAddons,
                onChanged: (v) => setLocal(() => incAddons = v ?? false),
                title: const Text('Addons'),
                subtitle: const Text('Plugins & sources only. Private configuration stays on this device.'),
                controlAffinity: ListTileControlAffinity.leading,
              ),
              CheckboxListTile(
                value: incUser,
                onChanged: (v) => setLocal(() => incUser = v ?? false),
                title: Text(ar ? 'التفضيلات' : 'Preferences'),
                subtitle: Text(ar ? 'الثيم وإعدادات الصوت دون تسجيل الدخول' : 'Theme and EQ. Excludes account login.'),
                controlAffinity: ListTileControlAffinity.leading,
              ),
              CheckboxListTile(
                value: incHistory,
                onChanged: (v) => setLocal(() => incHistory = v ?? false),
                title: Text(ar ? 'السجل الأخير' : 'Recent history'),
                subtitle: Text(ar ? 'آخر الأغاني وعمليات البحث. الملف غير مشفر.'
                    : 'Recent plays and searches. The file is not encrypted.'),
                controlAffinity: ListTileControlAffinity.leading,
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: (!incLibs && !incAddons && !incUser && !incHistory)
                  ? null
                  : () => Navigator.pop(ctx, true),
              child: const Text('Export .bbdat'),
            ),
          ],
        ),
      ),
    );
    if (confirmed != true || !context.mounted) return;
    try {
      final history = context.read<HistoryService>();
      final bytes = await BackupService.instance.exportToBytes(
        includeLibraries: incLibs,
        includeAddons: incAddons,
        includeUserData: incUser,
        includeHistory: incHistory,
        historyService: history,
      );
      final now = DateTime.now();
      final stamp =
          '${now.year}${now.month.toString().padLeft(2, '0')}${now.day.toString().padLeft(2, '0')}_'
          '${now.hour.toString().padLeft(2, '0')}${now.minute.toString().padLeft(2, '0')}${now.second.toString().padLeft(2, '0')}';
      final fileName = 'beatboss_backup_$stamp.bbdat';
      final isMobileOrWeb =
          kIsWeb || PlatformHelper.isAndroid || PlatformHelper.isIOS;
      final outPath = await FilePicker.platform.saveFile(
        dialogTitle: 'Export BeatBoss Backup',
        fileName: fileName,
        type: FileType.custom,
        allowedExtensions: const ['bbdat'],
        bytes: isMobileOrWeb ? bytes : null,
      );
      if (outPath == null && !kIsWeb) return;
      if (!isMobileOrWeb && outPath != null) {
        final finalPath = outPath.toLowerCase().endsWith('.bbdat')
            ? outPath
            : '$outPath.bbdat';
        await PlatformHelper.writeBytesFile(finalPath, bytes);
      }
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Exported backup ($fileName)')),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Export failed: $e')),
        );
      }
    }
  }

  Future<({Uint8List? bytes, String? path})?> _pickBbdatBackup(
      BuildContext context) async {
    try {
      final res = await FilePicker.platform.pickFiles(
        type: FileType.any,
        withData: true,
      );
      final picked = res?.files.singleOrNull;
      if (picked != null) {
        return (bytes: picked.bytes, path: picked.path);
      }
    } catch (_) {
      if (!PlatformHelper.isLinux) rethrow;
    }

    if (PlatformHelper.isLinux) {
      final linuxPicked =
          await PlatformHelper.pickLinuxFile('Import BeatBoss Backup');
      if (linuxPicked != null) {
        if (linuxPicked.isEmpty) return null; // cancelled
        return (bytes: null, path: linuxPicked);
      }
    }

    if (!context.mounted) return null;
    final ctrl = TextEditingController();
    final manualPath = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Import Backup (.bbdat)'),
        content: TextField(
          controller: ctrl,
          decoration: const InputDecoration(
            labelText: 'Path to .bbdat file',
            hintText: '/home/user/Downloads/beatboss_backup.bbdat',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, ctrl.text.trim()),
            child: const Text('Open'),
          ),
        ],
      ),
    );
    if (manualPath == null || manualPath.isEmpty) return null;
    return (bytes: null, path: manualPath);
  }

  Future<void> _showImportBbdatDialog(BuildContext context) async {
    try {
      final chosen = await _pickBbdatBackup(context);
      if (chosen == null || !context.mounted) return;
      Uint8List? bytes = chosen.bytes;
      if (bytes == null && chosen.path != null) {
        bytes = Uint8List.fromList(
            await PlatformHelper.readBytesFile(chosen.path!));
      }
      if (bytes == null || bytes.isEmpty) {
        throw Exception('Could not read backup file');
      }
      final preview = BackupService.instance.parseBytes(bytes);
      if (!context.mounted) return;

      bool restLibs = preview.hasLibraries;
      bool restAddons = false;
      bool restUser = preview.hasUserData;
      bool restHistory = false;
      final ar = Localizations.localeOf(context).languageCode == 'ar';

      final confirmed = await showDialog<bool>(
        context: context,
        builder: (ctx) => StatefulBuilder(
          builder: (ctx, setLocal) => AlertDialog(
            title: const Text('Import Backup (.bbdat)'),
            scrollable: true,
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CheckboxListTile(
                  value: restLibs,
                  onChanged: preview.hasLibraries
                      ? (v) => setLocal(() => restLibs = v ?? false)
                      : null,
                  title: const Text('Libraries'),
                  subtitle: Text(preview.hasLibraries
                      ? 'Playlists, folders, favourites & albums'
                      : 'Not included in this file'),
                  controlAffinity: ListTileControlAffinity.leading,
                ),
                CheckboxListTile(
                  value: restAddons,
                  onChanged: preview.hasAddons
                      ? (v) => setLocal(() => restAddons = v ?? false)
                      : null,
                  title: const Text('Addons'),
                  subtitle: Text(preview.hasAddons
                      ? 'Plugins & sources only. Private configuration stays on this device.'
                      : 'Not included in this file'),
                  controlAffinity: ListTileControlAffinity.leading,
                ),
                CheckboxListTile(
                  value: restUser,
                  onChanged: preview.hasUserData
                      ? (v) => setLocal(() => restUser = v ?? false)
                      : null,
                  title: Text(ar ? 'التفضيلات' : 'Preferences'),
                  subtitle: Text(preview.hasUserData
                      ? (ar ? 'الثيم وإعدادات الصوت' : 'Theme and EQ')
                      : 'Not included in this file'),
                  controlAffinity: ListTileControlAffinity.leading,
                ),
                CheckboxListTile(
                  value: restHistory,
                  onChanged: preview.hasHistory
                      ? (v) => setLocal(() => restHistory = v ?? false) : null,
                  title: Text(ar ? 'السجل الأخير' : 'Recent history'),
                  subtitle: Text(preview.hasHistory
                      ? (ar ? 'يستبدل السجل الموجود بالقوائم المضمّنة في الملف'
                          : 'Replace recent plays and searches included in the file')
                      : 'Not included in this file'),
                  controlAffinity: ListTileControlAffinity.leading,
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: (!restLibs && !restAddons && !restUser && !restHistory)
                    ? null
                    : () => Navigator.pop(ctx, true),
                child: const Text('Import'),
              ),
            ],
          ),
        ),
      );
      if (confirmed != true || !context.mounted) return;

      await BackupService.instance.restoreFromPreview(
        preview,
        restoreLibraries: restLibs,
        restoreAddons: restAddons,
        restoreUserData: restUser,
        restoreHistory: restHistory,
        settingsService: context.read<SettingsService>(),
        localLibraryService: context.read<LocalLibraryService>(),
        addonService: context.read<AddonService>(),
        historyService: context.read<HistoryService>(),
      );
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Backup imported successfully')),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Import failed: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.watch<SettingsService>().isDarkMode;
    return _SettingsPageScaffold(
      title: 'Backup & Restore',
      children: [
        _SettingsSection(
          title: 'BACKUP (.bbdat)',
          isDark: isDark,
          children: [
            ListTile(
              leading: const Icon(Icons.upload_file_outlined),
              title: const Text('Export Backup (.bbdat)'),
              subtitle: const Text(
                'Save libraries, addons & user data to a .bbdat file',
              ),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () => _showExportBbdatDialog(context),
            ),
            ListTile(
              leading: const Icon(Icons.download_for_offline_outlined),
              title: const Text('Import Backup (.bbdat)'),
              subtitle: const Text(
                'Restore libraries, addons & user data from a .bbdat file',
              ),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () => _showImportBbdatDialog(context),
            ),
          ],
        ),
      ],
    );
  }
}

class _StorageSettingsPage extends StatefulWidget {
  const _StorageSettingsPage();

  @override
  State<_StorageSettingsPage> createState() => _StorageSettingsPageState();
}

class _StorageSettingsPageState extends State<_StorageSettingsPage> {
  String _formatBytes(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    if (bytes < 1024 * 1024 * 1024) {
      return '${(bytes / (1024 * 1024)).toStringAsFixed(2)} MB';
    }
    return '${(bytes / (1024 * 1024 * 1024)).toStringAsFixed(2)} GB';
  }

  String _formatMb(int mb) => mb >= 1024 ? '${mb ~/ 1024} GB' : '$mb MB';

  void _clearStreamCache() {
    final s = AppStrings.of(context);
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(s.clearCacheConfirmTitle),
        content: Text(s.clearCacheConfirmBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text(s.cancel),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () async {
              final cache = context.read<StreamCacheService>();
              await cache.clear();
              if (dialogContext.mounted) Navigator.pop(dialogContext);
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Cache cleared')),
                );
              }
            },
            child: Text(s.clearLabel),
          ),
        ],
      ),
    );
  }

  void _clearDownloads() {
    final s = AppStrings.of(context);
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(s.clearDownloadsConfirmTitle),
        content: Text(s.clearDownloadsConfirmBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text(s.cancel),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () async {
              final settings = context.read<SettingsService>();
              await settings.clearCache();
              if (dialogContext.mounted) Navigator.pop(dialogContext);
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Downloaded tracks cleared')),
                );
              }
            },
            child: Text(s.clearLabel),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsService>();
    final downloadManager = context.watch<DownloadManagerService>();
    final streamCache = context.watch<StreamCacheService>();
    final isDark = settings.isDarkMode;
    final s = AppStrings.of(context);

    return _SettingsPageScaffold(
      title: s.downloadsAndStorage,
      children: [
        _SettingsSection(
          title: s.downloads,
          isDark: isDark,
          children: [
            ListTile(
              leading: const Icon(Icons.folder_open),
              title: Text(s.downloadLocation),
              subtitle: FutureBuilder<String>(
                future: settings.getDownloadLocation(),
                builder: (context, snapshot) => Text(
                  snapshot.data ?? 'Loading...',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              trailing: kIsWeb
                  ? null
                  : Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (settings.hasCustomDownloadLocation)
                          IconButton(
                            tooltip: s.reset,
                            icon:
                                const Icon(Icons.restart_alt_rounded, size: 20),
                            onPressed: () async {
                              await settings.resetDownloadLocation();
                              if (!context.mounted) return;
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text(
                                      'Download location reset to default'),
                                ),
                              );
                            },
                          ),
                        const Icon(Icons.edit_outlined, size: 19),
                      ],
                    ),
              onTap: kIsWeb
                  ? null
                  : () async {
                      final picked = await FilePicker.platform.getDirectoryPath(
                        dialogTitle: s.downloadLocation,
                      );
                      if (picked == null || picked.trim().isEmpty) return;
                      await settings.setDownloadLocation(picked.trim());
                      if (!context.mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('Download location set to $picked'),
                        ),
                      );
                    },
            ),
            ListTile(
              leading: const Icon(Icons.download_done),
              title: Text(s.downloadedTracks),
              subtitle: Text('${settings.downloadedCount}'),
            ),
            ListTile(
              leading: const Icon(Icons.storage),
              title: Text(s.storageUsed),
              subtitle: FutureBuilder<int>(
                future: settings.getStorageSize(),
                builder: (context, snapshot) =>
                    Text(_formatBytes(snapshot.data ?? 0)),
              ),
            ),
            if (downloadManager.hasActiveDownloads)
              ListTile(
                leading: const SizedBox(
                    width: 24,
                    height: 24,
                    child: CircularProgressIndicator(strokeWidth: 2)),
                title: Text(
                    '${downloadManager.activeDownloads.length} ${s.downloads}'),
              ),
            ListTile(
              leading: const Icon(Icons.delete_outline, color: Colors.red),
              title: Text(s.clearDownloads,
                  style: const TextStyle(
                      color: Colors.red, fontWeight: FontWeight.w600)),
              onTap: _clearDownloads,
            ),
          ],
        ),
        if (streamCache.isSupported) ...[
          const SizedBox(height: 20),
          _SettingsSection(
            title: s.localStreamCache,
            isDark: isDark,
            children: [
              SwitchListTile(
                secondary: const Icon(Icons.cached),
                title: Text(s.enableLocalCache),
                subtitle: Text(s.enableLocalCacheSub),
                value: settings.localCacheEnabled,
                onChanged: (value) => settings.setLocalCacheEnabled(value),
              ),
              if (settings.localCacheEnabled)
                ListTile(
                  leading: const Icon(Icons.data_usage),
                  title: Text(s.cacheSizeLimit),
                  subtitle: Text(s.cacheSizeLimitSub),
                  trailing: DropdownButton<int>(
                    value:
                        kCacheSizeOptionsMb.contains(settings.localCacheMaxMb)
                            ? settings.localCacheMaxMb
                            : null,
                    hint: Text(_formatMb(settings.localCacheMaxMb)),
                    items: [
                      for (final mb in kCacheSizeOptionsMb)
                        DropdownMenuItem(value: mb, child: Text(_formatMb(mb))),
                    ],
                    onChanged: (mb) {
                      if (mb != null) settings.setLocalCacheMaxMb(mb);
                    },
                  ),
                ),
              if (settings.localCacheEnabled || streamCache.entryCount > 0)
                ListTile(
                  leading: const Icon(Icons.folder_zip_outlined),
                  title: Text(s.cacheUsed),
                  subtitle: Text(
                      '${_formatBytes(streamCache.usedBytes)} / ${_formatBytes(streamCache.maxBytes)} · ${streamCache.entryCount}'),
                ),
              if (streamCache.entryCount > 0)
                ListTile(
                  leading: const Icon(Icons.delete_sweep_outlined,
                      color: Colors.red),
                  title: Text(s.clearCache,
                      style: const TextStyle(
                          color: Colors.red, fontWeight: FontWeight.w600)),
                  onTap: _clearStreamCache,
                ),
            ],
          ),
        ],
      ],
    );
  }
}

class _ThemedSwitch extends StatelessWidget {
  final bool value;
  final ValueChanged<bool>? onChanged;
  final Color? activeThumbColor;

  const _ThemedSwitch({
    required this.value,
    required this.onChanged,
    this.activeThumbColor,
  });

  @override
  Widget build(BuildContext context) {
    final uiStyle =
        context.select<SettingsService, AppUiStyle>((s) => s.uiStyle);
    final Widget control;
    if (uiStyle == AppUiStyle.monolith) {
      control = MonolithSwitch(value: value, onChanged: onChanged);
    } else if (uiStyle == AppUiStyle.liquid) {
      control = GlassSwitch(
        value: value,
        onChanged: onChanged,
        activeColor: Theme.of(context).colorScheme.primary,
      );
    } else {
      control = Switch(value: value, onChanged: onChanged, activeThumbColor: activeThumbColor);
    }
    return MotionPress(enabled: onChanged != null, child: control);
  }
}

/// Personal playback controls grouped separately from the standard Appearance settings.
class CustomFuturesSettingsSection extends StatelessWidget {
  const CustomFuturesSettingsSection({
    super.key,
    required this.showIosFeatures,
  });

  final bool showIosFeatures;

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsService>();
    final isDark = settings.isDarkMode;
    return _SettingsSection(
      title: 'Visualizer & artwork',
      preserveTitleCase: true,
      isDark: isDark,
      children: <Widget>[
        ListTile(
          leading: const Icon(Icons.lyrics_outlined),
          title: const Text('Karaoke Lyrics'),
          subtitle: const Text('Highlight timed lyrics as the song plays'),
          trailing: _ThemedSwitch(
            value: settings.karaokeLyrics,
            onChanged: settings.setKaraokeLyrics,
            activeThumbColor: AppTheme.primaryGreen,
          ),
        ),
        ListTile(
          leading: const Icon(Icons.album_outlined),
          title: const Text('Spinning Vinyl'),
          subtitle: const Text('Spin album art in the Liquid Glass mini-player'),
          trailing: _ThemedSwitch(
            value: settings.miniPlayerVinyl,
            onChanged: settings.setMiniPlayerVinyl,
            activeThumbColor: AppTheme.primaryGreen,
          ),
        ),
        ListTile(
          leading: const Icon(Icons.blur_circular_rounded),
          title: const Text('Particle Orb'),
          subtitle: const Text('Use the audio-reactive dotted sphere'),
          trailing: _ThemedSwitch(
            value: settings.useParticleOrb,
            onChanged: settings.setUseParticleOrb,
            activeThumbColor: AppTheme.primaryGreen,
          ),
        ),
        ListTile(
          leading: const Icon(Icons.bubble_chart_outlined),
          title: const Text('Liquid Orb Cover Colors'),
          subtitle: const Text(
            'Use the album colors instead of the original orb palette',
          ),
          trailing: _ThemedSwitch(
            value: settings.liquidVoiceOrbCoverPalette,
            onChanged: settings.setLiquidVoiceOrbCoverPalette,
            activeThumbColor: AppTheme.primaryGreen,
          ),
        ),
        ListTile(
          leading: const Icon(Icons.gradient_rounded),
          title: const Text('Animated Cover Colors'),
          subtitle: const Text(
            'Show your selected background in the Visualizer and in Now Playing outside Reflect',
          ),
          trailing: _ThemedSwitch(
            value: settings.visualizerArtworkGradient,
            onChanged: settings.setVisualizerArtworkGradient,
            activeThumbColor: AppTheme.primaryGreen,
          ),
        ),
        if (settings.visualizerArtworkGradient)
          ListTile(
            leading: const Icon(Icons.style_outlined),
            title: const Text('Background Style'),
            trailing: DropdownButton<VisualizerBackdropStyle>(
              value: VisualizerBackdropStyle.fromId(
                settings.visualizerBackdropStyle,
              ),
              underline: const SizedBox.shrink(),
              items: [
                for (final style in VisualizerBackdropStyle.menuOrder)
                  DropdownMenuItem(
                    value: style,
                    child: Text(style.label),
                  ),
              ],
              onChanged: (style) {
                if (style != null) {
                  settings.setVisualizerBackdropStyle(style.name);
                }
              },
            ),
          ),
        if (settings.visualizerArtworkGradient)
          ListTile(
            leading: const Icon(Icons.palette_outlined),
            title: const Text('Use Album Cover Palette'),
            subtitle: const Text('Off uses the preset colors'),
            trailing: _ThemedSwitch(
              value: settings.visualizerCoverPalette,
              onChanged: settings.setVisualizerCoverPalette,
              activeThumbColor: AppTheme.primaryGreen,
            ),
          ),
        if (settings.visualizerArtworkGradient &&
            (settings.visualizerCoverPalette ||
                settings.visualizerBackdropStyle == 'cover'))
          ListTile(
            leading: const Icon(Icons.color_lens_outlined),
            title: const Text('Cover Color Strength'),
            subtitle: Text(
              '${(settings.visualizerColorStrength * 100).round()}%',
            ),
            trailing: SizedBox(
              width: 128,
              child: Slider(
                value: settings.visualizerColorStrength,
                divisions: 20,
                label: '${(settings.visualizerColorStrength * 100).round()}%',
                activeColor: AppTheme.primaryGreen,
                onChanged: settings.setVisualizerColorStrength,
              ),
            ),
          ),
        if (settings.visualizerArtworkGradient)
          ListTile(
            leading: const Icon(Icons.multitrack_audio_rounded),
            title: const Text('Audio-reactive background'),
            subtitle: const Text('Move the background with the music'),
            trailing: _ThemedSwitch(
              value: settings.visualizerBackgroundBend,
              onChanged: settings.setVisualizerBackgroundBend,
              activeThumbColor: AppTheme.primaryGreen,
            ),
          ),
        ListTile(
          leading: const Icon(Icons.bubble_chart_rounded),
          title: const Text('Strong orb deformation'),
          subtitle: const Text(
            'Move the orb more strongly with the music',
          ),
          trailing: _ThemedSwitch(
            value: settings.visualizerOrbBend,
            onChanged: settings.setVisualizerOrbBend,
            activeThumbColor: AppTheme.primaryGreen,
          ),
        ),
        if (showIosFeatures)
          ListTile(
            leading: const Icon(Icons.lock_outline),
            title: const Text('Lock Screen Preset Artwork'),
            subtitle: const Text(
              'Show a still of the selected background around the cover in iPhone media controls',
            ),
            trailing: _ThemedSwitch(
              value: settings.lockScreenPresetArtwork,
              onChanged: settings.setLockScreenPresetArtwork,
              activeThumbColor: AppTheme.primaryGreen,
            ),
          ),
        if (showIosFeatures) ...[
          ListTile(
            leading: const Icon(Icons.movie_outlined),
            title: const Text('Private Video Backdrops'),
            subtitle: const Text(
              'Loop your own videos silently in Now Playing',
            ),
            trailing: _ThemedSwitch(
              value: settings.privateVideoBackdrops,
              onChanged: settings.setPrivateVideoBackdrops,
              activeThumbColor: AppTheme.primaryGreen,
            ),
          ),
          Selector<AudioPlayerService, Track?>(
            selector: (_, player) => player.currentTrack,
            builder: (context, track, _) {
              return ListTile(
                leading: const Icon(Icons.video_file_outlined),
                title: const Text('Manage Video for Current Song'),
                subtitle: Text(
                  track == null
                      ? 'Play a song first'
                      : '${track.title} • ${track.artist}',
                ),
                enabled: track != null,
                onTap: track == null
                    ? null
                    : () => showPrivateVideoOptions(context, track),
              );
            },
          ),
        ],
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.graphic_eq_rounded, size: 22),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Audio Visualiser',
                          style: TextStyle(
                            fontSize: 15.5,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        Text(
                          AudioVisualizerView.labelFor(
                            settings.visualizerStyle,
                          ),
                          style: TextStyle(
                            fontSize: 12.5,
                            color: isDark ? Colors.white60 : Colors.black54,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              if (settings.visualizerStyle != 'off')
                Semantics(
                  image: true,
                  label: AudioVisualizerView.labelFor(settings.visualizerStyle),
                  child: TickerMode(
                    enabled: false,
                    child: AudioVisualizerView(
                      key: ValueKey('effect-preview-${settings.visualizerStyle}'),
                      preview: true,
                      styleOverride: settings.visualizerStyle,
                      height: 156,
                      lightSurface: !isDark,
                    ),
                  ),
                ),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final style in AudioVisualizerView.styles)
                    ChoiceChip(
                      label: Text(style.label),
                      selected: settings.visualizerStyle == style.id,
                      selectedColor: AppTheme.primaryGreen.withValues(
                        alpha: isDark ? 0.22 : 0.18,
                      ),
                      labelStyle: TextStyle(
                        fontWeight: settings.visualizerStyle == style.id
                            ? FontWeight.w700
                            : FontWeight.w500,
                        color: settings.visualizerStyle == style.id
                            ? AppTheme.primaryGreen
                            : (isDark ? Colors.white70 : Colors.black87),
                      ),
                      onSelected: (_) => settings.setVisualizerStyle(style.id),
                    ),
                ],
              ),
            ],
          ),
        ),
      ]
          .map(
            (item) => Material(type: MaterialType.transparency, child: item),
          )
          .toList(),
    );
  }
}

class _SettingsSection extends StatelessWidget {
  final String title;
  final bool isDark;
  final bool preserveTitleCase;
  final List<Widget> children;

  const _SettingsSection({
    required this.title,
    required this.isDark,
    required this.children,
    this.preserveTitleCase = false,
  });

  @override
  Widget build(BuildContext context) {
    final uiStyle =
        context.select<SettingsService, AppUiStyle>((s) => s.uiStyle);
    final scheme = Theme.of(context).colorScheme;
    if (uiStyle == AppUiStyle.liquid) {
      return GlassGroupedSection(
        surfaceStyle: GlassSurfaceStyle.glass,
        margin: EdgeInsets.zero,
        header: Padding(
          padding: const EdgeInsets.only(left: 6, bottom: 8),
          child: Text(
            preserveTitleCase ? title : title.toUpperCase(),
            style: TextStyle(
              fontFamily: Theme.of(context).textTheme.bodyMedium?.fontFamily,
              color: isDark ? Colors.white54 : Colors.black54,
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.1,
            ),
          ),
        ),
        children: children,
      );
    }

    final radius = switch (uiStyle) {
      AppUiStyle.aurora => 24.0,
      AppUiStyle.mornye => 12.0,
      AppUiStyle.nightGlow ||
      AppUiStyle.outlinePop ||
      AppUiStyle.beatboss =>
        16.0,
      AppUiStyle.monolith => 0.0,
      AppUiStyle.liquid => 16.0,
      AppUiStyle.retroAnalog => 6.0,
      AppUiStyle.cyberpunk => 2.0,
      AppUiStyle.amoledBlack => 14.0,
      AppUiStyle.monochrome => 10.0,
      AppUiStyle.softTouch => 20.0,
      AppUiStyle.soft3d => 16.0,
    };
    final cardColor = AppTheme.cardBackground(isDark, uiStyle);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: EdgeInsets.only(
            left: uiStyle == AppUiStyle.aurora ? 10 : 6,
            bottom: 8,
          ),
          child: Text(
            preserveTitleCase || uiStyle == AppUiStyle.aurora
                ? title
                : title.toUpperCase(),
            style: TextStyle(
              fontFamily: preserveTitleCase
                  ? Theme.of(context).textTheme.bodyMedium?.fontFamily
                  : null,
              color: uiStyle == AppUiStyle.aurora
                  ? scheme.primary
                  : (isDark ? Colors.white54 : Colors.black54),
              fontSize: uiStyle == AppUiStyle.aurora ? 14 : 11.5,
              fontWeight: FontWeight.w700,
              letterSpacing: uiStyle == AppUiStyle.aurora ? 0 : 1.1,
            ),
          ),
        ),
        Material(
          color: cardColor,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(radius),
            side: uiStyle == AppUiStyle.aurora
                ? BorderSide.none
                : BorderSide(
                    color: uiStyle == AppUiStyle.mornye
                        ? MornyeTheme.hairlineBorder(isDark)
                        : (isDark
                            ? Colors.white.withValues(alpha: 0.06)
                            : Colors.black.withValues(alpha: 0.06)),
                    width: uiStyle == AppUiStyle.mornye ? 0.5 : 1,
                  ),
          ),
          clipBehavior: Clip.antiAlias,
          child: ListTileTheme(
            data: const ListTileThemeData(
              contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            ),
            child: Column(
              children: [
                for (int i = 0; i < children.length; i++) ...[
                  if (i > 0)
                    Divider(
                      height: 1,
                      indent: uiStyle == AppUiStyle.mornye ? 56 : 56,
                      endIndent: uiStyle == AppUiStyle.mornye ? 0 : 16,
                      color: uiStyle == AppUiStyle.mornye
                          ? MornyeTheme.hairlineBorder(isDark)
                          : uiStyle == AppUiStyle.aurora
                              ? scheme.outlineVariant.withValues(alpha: 0.25)
                              : (isDark
                                  ? Colors.white10
                                  : Colors.black.withValues(alpha: 0.05)),
                    ),
                  children[i],
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _LastFmTile extends StatefulWidget {
  final bool isDark;
  const _LastFmTile({required this.isDark});

  @override
  State<_LastFmTile> createState() => _LastFmTileState();
}

class _LastFmTileState extends State<_LastFmTile> {
  String? _pendingToken;
  bool _isLoading = false;

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _start(LastFmService lastFm) async {
    setState(() => _isLoading = true);
    final token = await lastFm.startAuth();
    if (!mounted) return;
    setState(() {
      _isLoading = false;
      _pendingToken = token;
    });
    if (token == null) {
      _showMessage(
          lastFm.lastAuthError ?? 'Could not start Last.fm authorization');
    }
  }

  Future<void> _finish(LastFmService lastFm) async {
    setState(() => _isLoading = true);
    final success = await lastFm.completeAuth(_pendingToken!);
    if (!mounted) return;
    setState(() {
      _isLoading = false;
      if (success) _pendingToken = null;
    });
    if (!success) {
      _showMessage('Not authorized yet. Approve access in your browser, '
          'then try again.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final lastFm = context.watch<LastFmService>();

    if (lastFm.isAuthenticated) {
      return ListTile(
        leading: const Icon(Icons.radio, color: Colors.blue),
        title: const Text('Last.fm'),
        subtitle: Text('Connected as ${lastFm.username}'),
        trailing: TextButton(
          onPressed: () async => await lastFm.logout(),
          child: const Text('Disconnect', style: TextStyle(color: Colors.red)),
        ),
      );
    }

    return ExpansionTile(
      leading: const Icon(Icons.radio, color: Colors.blue),
      title: const Text('Connect Last.fm'),
      subtitle: const Text('Scrobble your music history'),
      childrenPadding: const EdgeInsets.all(20),
      children: [
        Text(
          _pendingToken == null
              ? 'You will sign in on the Last.fm website. BeatBoss never sees '
                  'your password.'
              : 'Approve access in your browser, then come back and tap '
                  '"I\'ve authorized".',
        ),
        const SizedBox(height: 15),
        SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            onPressed: _isLoading
                ? null
                : () =>
                    _pendingToken == null ? _start(lastFm) : _finish(lastFm),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.primaryGreen,
              foregroundColor: Colors.black,
            ),
            child: _isLoading
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(color: Colors.black))
                : Text(
                    _pendingToken == null
                        ? 'Connect with Last.fm'
                        : "I've authorized",
                    style: const TextStyle(fontWeight: FontWeight.bold)),
          ),
        ),
        if (_pendingToken != null)
          TextButton(
            onPressed:
                _isLoading ? null : () => setState(() => _pendingToken = null),
            child: const Text('Cancel'),
          ),
      ],
    );
  }
}

class _ListenBrainzTile extends StatefulWidget {
  final bool isDark;
  const _ListenBrainzTile({required this.isDark});

  @override
  State<_ListenBrainzTile> createState() => _ListenBrainzTileState();
}

class _ListenBrainzTileState extends State<_ListenBrainzTile> {
  final _tokenCtrl = TextEditingController();
  bool _isLoading = false;

  @override
  void dispose() {
    _tokenCtrl.dispose();
    super.dispose();
  }

  Future<void> _connect(ListenBrainzService lb) async {
    setState(() => _isLoading = true);
    final ok = await lb.connect(_tokenCtrl.text);
    if (!mounted) return;
    setState(() => _isLoading = false);
    if (ok) {
      _tokenCtrl.clear();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Connected to ListenBrainz as ${lb.username}')),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(lb.lastAuthError ?? 'Could not connect ListenBrainz'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final lb = context.watch<ListenBrainzService>();

    if (lb.isAuthenticated) {
      return ListTile(
        leading: const Icon(Icons.graphic_eq, color: Color(0xFFEB743B)),
        title: const Text('ListenBrainz'),
        subtitle: Text('Connected as ${lb.username}'),
        trailing: TextButton(
          onPressed: () async => await lb.logout(),
          child: const Text('Disconnect', style: TextStyle(color: Colors.red)),
        ),
      );
    }

    return ExpansionTile(
      leading: const Icon(Icons.graphic_eq, color: Color(0xFFEB743B)),
      title: const Text('Connect ListenBrainz'),
      subtitle: const Text('Open-source scrobbling & recommendations'),
      childrenPadding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
      children: [
        const Text(
          'Paste your User Token from ListenBrainz settings. BeatBoss uses it to submit listens and power recommendations.',
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _tokenCtrl,
          obscureText: true,
          decoration: InputDecoration(
            labelText: 'ListenBrainz User Token',
            filled: true,
            fillColor: (widget.isDark ? Colors.white : Colors.black)
                .withValues(alpha: 0.04),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide.none,
            ),
          ),
          onSubmitted: (_) => _isLoading ? null : _connect(lb),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => lb.openTokenPage(),
                icon: const Icon(Icons.open_in_new, size: 16),
                label: const Text('Get Token'),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: ElevatedButton(
                onPressed: _isLoading ? null : () => _connect(lb),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.primaryGreen,
                  foregroundColor: Colors.black,
                ),
                child: _isLoading
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.black,
                        ),
                      )
                    : const Text('Connect',
                        style: TextStyle(fontWeight: FontWeight.bold)),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _DiscordAccountTile extends StatefulWidget {
  final bool isDark;
  const _DiscordAccountTile({required this.isDark});

  @override
  State<_DiscordAccountTile> createState() => _DiscordAccountTileState();
}

class _DiscordAccountTileState extends State<_DiscordAccountTile> {
  final _tokenCtrl = TextEditingController();
  bool _isLoading = false;
  bool _showManualToken = false;

  bool get _supportsWebViewLogin =>
      !kIsWeb &&
      (PlatformHelper.isAndroid ||
          PlatformHelper.isIOS ||
          PlatformHelper.isMacOS ||
          PlatformHelper.isWindows);

  @override
  void dispose() {
    _tokenCtrl.dispose();
    super.dispose();
  }

  Future<bool> _showTosWarning() async {
    final agreed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Discord Terms of Service Notice'),
        content: const Text(
          'Using this may violate Discord ToS. Although people have been '
          'using this for 4-5 years regularly and there are no confirmed '
          'cases of people being actually affected, you still bear any '
          'consequences that follow BeatBoss is not responsible.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.primaryGreen,
              foregroundColor: Colors.black,
            ),
            child: const Text(
              'I Agree',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
    return agreed == true;
  }

  Future<void> _loginWithWebView(DiscordAuthService discord) async {
    final agreed = await _showTosWarning();
    if (!agreed || !mounted) return;

    final token = await Navigator.of(context, rootNavigator: true).push<String>(
      MaterialPageRoute(builder: (_) => const DiscordLoginScreen()),
    );
    if (token == null || token.isEmpty || !mounted) return;

    await _finishConnect(discord, token);
  }

  Future<void> _connectManualToken(DiscordAuthService discord) async {
    if (_tokenCtrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter your Discord token'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }
    final agreed = await _showTosWarning();
    if (!agreed || !mounted) return;

    await _finishConnect(discord, _tokenCtrl.text);
  }

  Future<void> _finishConnect(DiscordAuthService discord, String token) async {
    setState(() => _isLoading = true);
    final ok = await discord.connect(token);
    if (!mounted) return;
    setState(() => _isLoading = false);
    if (ok) {
      _tokenCtrl.clear();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Connected to Discord as ${discord.displayName ?? discord.username}',
          ),
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(discord.lastAuthError ?? 'Could not connect Discord'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final discord = context.watch<DiscordAuthService>();

    if (discord.isAuthenticated) {
      final avatar = discord.avatarUrl;
      return ListTile(
        leading: avatar != null
            ? CircleAvatar(
                radius: 14,
                backgroundImage: NetworkImage(avatar),
                backgroundColor: const Color(0xFF5865F2),
              )
            : const Icon(Icons.discord, color: Color(0xFF5865F2)),
        title: const Text('Discord (RPC)'),
        subtitle: Text(
          'Connected as ${discord.displayName ?? discord.username ?? 'User'}',
        ),
        trailing: TextButton(
          onPressed: () async => await discord.logout(),
          child: const Text('Disconnect', style: TextStyle(color: Colors.red)),
        ),
      );
    }

    return ExpansionTile(
      leading: const Icon(Icons.discord, color: Color(0xFF5865F2)),
      title: const Text('Connect Discord (RPC)'),
      subtitle:
          const Text('Optional on Windows/Linux if Discord client is running'),
      childrenPadding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
      children: [
        const Text(
          'Sign in with Discord to enable Rich Presence on mobile or without the Discord app open. Login is not needed if you use the Discord desktop client on Windows or Linux.',
        ),
        const SizedBox(height: 12),
        if (_supportsWebViewLogin) ...[
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: _isLoading ? null : () => _loginWithWebView(discord),
              icon: _isLoading
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.discord),
              label: const Text(
                'Login with Discord',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF5865F2),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 12),
              ),
            ),
          ),
          const SizedBox(height: 6),
          TextButton(
            onPressed: () =>
                setState(() => _showManualToken = !_showManualToken),
            child: Text(
              _showManualToken
                  ? 'Hide manual token'
                  : 'Or paste token manually',
            ),
          ),
        ],
        if (!_supportsWebViewLogin || _showManualToken) ...[
          const SizedBox(height: 6),
          TextField(
            controller: _tokenCtrl,
            obscureText: true,
            decoration: InputDecoration(
              labelText: 'Discord Token',
              filled: true,
              fillColor: (widget.isDark ? Colors.white : Colors.black)
                  .withValues(alpha: 0.04),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide.none,
              ),
            ),
            onSubmitted: (_) =>
                _isLoading ? null : _connectManualToken(discord),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _isLoading ? null : () => _connectManualToken(discord),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.primaryGreen,
                foregroundColor: Colors.black,
              ),
              child: _isLoading
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.black,
                      ),
                    )
                  : const Text(
                      'Connect',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
            ),
          ),
        ],
      ],
    );
  }
}

class _FontOptionCard extends StatelessWidget {
  final String label;
  final String? fontFamily;
  final bool selected;
  final bool isDark;
  final VoidCallback onTap;
  final VoidCallback? onDelete;

  const _FontOptionCard({
    required this.label,
    required this.fontFamily,
    required this.selected,
    required this.isDark,
    required this.onTap,
    this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final accent = AppTheme.primaryGreen;
    final bg = selected
        ? accent.withValues(alpha: isDark ? 0.16 : 0.12)
        : (isDark ? Colors.white : Colors.black).withValues(alpha: 0.04);
    final border = selected
        ? accent.withValues(alpha: 0.7)
        : (isDark ? Colors.white : Colors.black).withValues(alpha: 0.08);

    return Material(
      color: bg,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          padding: EdgeInsets.fromLTRB(12, 8, onDelete != null ? 6 : 12, 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: border, width: selected ? 1.5 : 1),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Aa',
                style: TextStyle(
                  fontFamily: fontFamily,
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: selected
                      ? accent
                      : (isDark ? Colors.white70 : Colors.black87),
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                  child: Text(
                label,
                style: TextStyle(
                  fontFamily: fontFamily,
                  fontSize: 13,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  color: selected
                      ? accent
                      : (isDark ? Colors.white : Colors.black87),
                ),
              )),
              if (onDelete != null) ...[
                const SizedBox(width: 4),
                InkWell(
                  onTap: onDelete,
                  borderRadius: BorderRadius.circular(999),
                  child: Padding(
                    padding: const EdgeInsets.all(4),
                    child: Icon(
                      Icons.close_rounded,
                      size: 14,
                      color: isDark ? Colors.white54 : Colors.black54,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _EqualizerSettingsPage extends StatelessWidget {
  const _EqualizerSettingsPage();

  static String _formatFreq(double hz) {
    if (hz >= 1000) {
      final k = hz / 1000;
      return '${k == k.roundToDouble() ? k.toInt() : k}k';
    }
    return '${hz.toInt()}';
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsService>();
    final isDark = settings.isDarkMode;
    final bands = settings.equalizerBands;
    const freqs = SettingsService.equalizerFrequencies;
    final active = settings.equalizerEnabled && !settings.bitPerfectMode;

    return _SettingsPageScaffold(
      title: 'Equalizer',
      children: [
        if (settings.bitPerfectMode)
          Container(
            margin: const EdgeInsets.only(bottom: 16),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.amber.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.amber.withValues(alpha: 0.35)),
            ),
            child: const Row(
              children: [
                Icon(Icons.info_outline, color: Colors.amber, size: 20),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Bit-Perfect Mode is active, so Equalizer DSP is bypassed until Bit-Perfect Mode is turned off.',
                    style: TextStyle(fontSize: 13),
                  ),
                ),
              ],
            ),
          ),
        _SettingsSection(
          title: 'Equalizer',
          isDark: isDark,
          children: [
            ListTile(
              leading: const Icon(Icons.equalizer),
              title: const Text('Enable Equalizer'),
              subtitle: Text(
                active
                    ? 'Preset: ${settings.equalizerPreset}'
                    : 'Flat / Bypassed',
              ),
              trailing: _ThemedSwitch(
                value: settings.equalizerEnabled,
                onChanged: settings.bitPerfectMode
                    ? null
                    : (val) => settings.setEqualizerEnabled(val),
                activeThumbColor: AppTheme.primaryGreen,
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final preset in SettingsService.equalizerPresets.keys)
              ChoiceChip(
                label: Text(preset),
                selected: settings.equalizerPreset == preset,
                selectedColor: AppTheme.primaryGreen.withValues(alpha: 0.25),
                onSelected: settings.bitPerfectMode
                    ? null
                    : (_) {
                        if (!settings.equalizerEnabled) {
                          settings.setEqualizerEnabled(true);
                        }
                        settings.applyEqualizerPreset(preset);
                      },
              ),
          ],
        ),
        const SizedBox(height: 20),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
          decoration: BoxDecoration(
            color: isDark
                ? Colors.white.withValues(alpha: 0.04)
                : Colors.black.withValues(alpha: 0.03),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Column(
            children: [
              SizedBox(
                height: 220,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    for (int i = 0; i < freqs.length; i++)
                      Expanded(
                        child: Column(
                          children: [
                            Text(
                              '${bands[i] >= 0 ? '+' : ''}${bands[i].toStringAsFixed(1)}',
                              style: TextStyle(
                                fontSize: 10,
                                color: isDark ? Colors.white70 : Colors.black54,
                              ),
                            ),
                            Expanded(
                              child: RotatedBox(
                                quarterTurns: 3,
                                child: Slider(
                                  value: bands[i],
                                  min: -12.0,
                                  max: 12.0,
                                  divisions: 48,
                                  activeColor: active
                                      ? AppTheme.primaryGreen
                                      : Colors.grey,
                                  onChanged: settings.bitPerfectMode
                                      ? null
                                      : (val) {
                                          if (!settings.equalizerEnabled) {
                                            settings.setEqualizerEnabled(true);
                                          }
                                          final updated =
                                              List<double>.from(bands);
                                          updated[i] = val;
                                          settings.setEqualizerBands(updated);
                                        },
                                ),
                              ),
                            ),
                            Text(
                              _formatFreq(freqs[i]),
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: isDark ? Colors.white70 : Colors.black87,
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton.icon(
                  onPressed: settings.bitPerfectMode
                      ? null
                      : () => settings.applyEqualizerPreset('Flat'),
                  icon: const Icon(Icons.refresh, size: 18),
                  label: const Text('Reset to Flat'),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  void _showPresetPicker(
    BuildContext context,
    SettingsService settings,
    bool isDark,
  ) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: isDark ? const Color(0xFF1E1E1E) : Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Equalizer Presets',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  color: isDark ? Colors.white : Colors.black87,
                ),
              ),
              const SizedBox(height: 8),
              Flexible(
                child: ListView(
                  shrinkWrap: true,
                  children: [
                    for (final preset in SettingsService.equalizerPresets.keys)
                      ListTile(
                        contentPadding:
                            const EdgeInsets.symmetric(horizontal: 4),
                        title: Text(preset),
                        trailing: settings.equalizerPreset == preset
                            ? Icon(Icons.check_rounded,
                                color: AppTheme.primaryGreen)
                            : null,
                        onTap: () {
                          if (!settings.equalizerEnabled) {
                            settings.setEqualizerEnabled(true);
                          }
                          settings.applyEqualizerPreset(preset);
                          Navigator.pop(ctx);
                        },
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ========== BINAURAL CONVOLVER (HRIR) SUBPAGE ==========

class HrirSettingsPage extends StatefulWidget {
  const HrirSettingsPage({super.key});

  @override
  State<HrirSettingsPage> createState() => _HrirSettingsPageState();
}

class _HrirSettingsPageState extends State<HrirSettingsPage> {
  List<HrirInfo> _installed = const [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _refreshInstalled();
  }

  Future<void> _refreshInstalled() async {
    final list = await HrirService.instance.listInstalledHrirs();
    if (!mounted) return;
    setState(() {
      _installed = list;
      _loading = false;
    });
  }

  Future<void> _importWav(SettingsService settings) async {
    final picked = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: const ['wav'],
    );
    final file = picked?.files.firstOrNull;
    final path = file?.path;
    if (path == null) return;
    try {
      final info = await HrirService.instance.importHrirFile(
        path,
        fileName: file?.name,
      );
      await settings.setHrirProfile(
        path: info.path,
        name: info.name,
        channels: info.channels,
        sampleRate: info.sampleRate,
      );
      await _refreshInstalled();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Loaded ${info.name} (${info.channels}ch, ${info.sampleRate} Hz)',
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('HRIR import failed: $e')),
        );
      }
    }
  }

  Future<void> _deleteHrir(SettingsService settings, HrirInfo item) async {
    final wasActive = settings.hrirPath == item.path;
    await HrirService.instance.removeHrirFile(item.path);
    await _refreshInstalled();
    if (wasActive) {
      final fallback = _installed.firstOrNull;
      if (fallback != null) {
        await settings.setHrirProfile(
          path: fallback.path,
          name: fallback.name,
          channels: fallback.channels,
          sampleRate: fallback.sampleRate,
        );
      } else {
        await settings.clearHrirProfile();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsService>();
    final isDark = settings.isDarkMode;
    final active = settings.hrirEnabled && !settings.bitPerfectMode;

    return _SettingsPageScaffold(
      title: 'Binaural Convolver (HRIR)',
      children: [
        if (settings.bitPerfectMode)
          Container(
            margin: const EdgeInsets.only(bottom: 16),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.amber.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.amber.withValues(alpha: 0.35)),
            ),
            child: const Row(
              children: [
                Icon(Icons.info_outline, color: Colors.amber, size: 20),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Bit-Perfect Mode is active, so Binaural Convolver DSP is bypassed until Bit-Perfect Mode is turned off.',
                    style: TextStyle(fontSize: 13),
                  ),
                ),
              ],
            ),
          ),
        _SettingsSection(
          title: 'Convolver',
          isDark: isDark,
          children: [
            ListTile(
              enabled: !settings.bitPerfectMode && settings.hrirPath != null,
              leading: const Icon(Icons.surround_sound_outlined),
              title: const Text('Enable Binaural Convolver'),
              subtitle: Text(
                active
                    ? 'Active · ${settings.hrirName ?? 'oal_dflt.wav'}'
                    : 'Bypassed',
              ),
              trailing: _ThemedSwitch(
                value: settings.hrirEnabled && !settings.bitPerfectMode,
                onChanged:
                    (!settings.bitPerfectMode && settings.hrirPath != null)
                        ? (val) => settings.setHrirEnabled(val)
                        : null,
                activeThumbColor: AppTheme.primaryGreen,
              ),
            ),
            ListTile(
              enabled: !settings.bitPerfectMode && settings.hrirEnabled,
              leading: const Icon(Icons.spatial_audio_off_outlined),
              title: const Text('Only for Spatial Audio'),
              subtitle: const Text(
                'Apply only to multichannel tracks (skip stereo)',
              ),
              trailing: _ThemedSwitch(
                value: settings.hrirSpatialOnly,
                onChanged: (!settings.bitPerfectMode && settings.hrirEnabled)
                    ? (val) => settings.setHrirSpatialOnly(val)
                    : null,
                activeThumbColor: AppTheme.primaryGreen,
              ),
            ),
            ListTile(
              enabled: !settings.bitPerfectMode && settings.hrirEnabled,
              leading: const Icon(Icons.volume_up_outlined),
              title: const Text('Makeup Gain'),
              subtitle: Slider(
                value: settings.hrirGainDb.clamp(0.0, 15.0),
                min: 0.0,
                max: 15.0,
                divisions: 30,
                label: '+${settings.hrirGainDb.toStringAsFixed(1)} dB',
                activeColor: AppTheme.primaryGreen,
                onChanged: (!settings.bitPerfectMode && settings.hrirEnabled)
                    ? (val) => settings.setHrirGainDb(val)
                    : null,
              ),
              trailing: Text(
                '+${settings.hrirGainDb.toStringAsFixed(1)} dB',
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
            ListTile(
              enabled: !settings.bitPerfectMode && settings.hrirEnabled,
              leading: const Icon(Icons.graphic_eq_rounded),
              title: const Text('Auto Loudness Normalizer (Spatial)'),
              subtitle: const Text(
                'Normalize spatial tracks automatically when HRIR is active',
              ),
              trailing: _ThemedSwitch(
                value: settings.hrirSpatialAutoLoudnorm,
                onChanged: (!settings.bitPerfectMode && settings.hrirEnabled)
                    ? (val) => settings.setHrirSpatialAutoLoudnorm(val)
                    : null,
                activeThumbColor: AppTheme.primaryGreen,
              ),
            ),
            if (!settings.hrirSpatialAutoLoudnorm)
              ListTile(
                enabled: !settings.bitPerfectMode && settings.hrirEnabled,
                leading: const Icon(Icons.graphic_eq_outlined),
                title: const Text('Spatial Extra Gain'),
                subtitle: Slider(
                  value: settings.hrirSpatialBoostDb.clamp(0.0, 12.0),
                  min: 0.0,
                  max: 12.0,
                  divisions: 24,
                  label:
                      '+${settings.hrirSpatialBoostDb.toStringAsFixed(1)} dB',
                  activeColor: AppTheme.primaryGreen,
                  onChanged: (!settings.bitPerfectMode && settings.hrirEnabled)
                      ? (val) => settings.setHrirSpatialBoostDb(val)
                      : null,
                ),
                trailing: Text(
                  '+${settings.hrirSpatialBoostDb.toStringAsFixed(1)} dB',
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
              ),
            ListTile(
              enabled: !settings.bitPerfectMode && settings.hrirEnabled,
              leading: const Icon(Icons.width_wide_outlined),
              title: const Text('Soundstage Width'),
              subtitle: Slider(
                value: settings.hrirWidth.clamp(1.0, 2.0),
                min: 1.0,
                max: 2.0,
                divisions: 20,
                label: '${settings.hrirWidth.toStringAsFixed(2)}x',
                activeColor: AppTheme.primaryGreen,
                onChanged: (!settings.bitPerfectMode && settings.hrirEnabled)
                    ? (val) => settings.setHrirWidth(val)
                    : null,
              ),
              trailing: Text(
                '${settings.hrirWidth.toStringAsFixed(2)}x',
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
            ListTile(
              enabled: !settings.bitPerfectMode && settings.hrirEnabled,
              leading: const Icon(Icons.headphones_outlined),
              title: const Text('Crossfeed'),
              subtitle: Slider(
                value: settings.hrirCrossfeed.clamp(0.0, 0.7),
                min: 0.0,
                max: 0.7,
                divisions: 14,
                label: '${(settings.hrirCrossfeed * 100).round()}%',
                activeColor: AppTheme.primaryGreen,
                onChanged: (!settings.bitPerfectMode && settings.hrirEnabled)
                    ? (val) => settings.setHrirCrossfeed(val)
                    : null,
              ),
              trailing: Text(
                '${(settings.hrirCrossfeed * 100).round()}%',
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),
        _SettingsSection(
          title: 'Installed HRIRs',
          isDark: isDark,
          children: [
            if (_loading)
              const Padding(
                padding: EdgeInsets.all(16),
                child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
              )
            else if (_installed.isEmpty)
              const ListTile(
                title: Text('No HRIR files found'),
                subtitle: Text('Import a 48 kHz .wav HRIR below'),
              )
            else
              for (final item in _installed)
                ListTile(
                  leading: Icon(
                    settings.hrirPath == item.path
                        ? Icons.radio_button_checked
                        : Icons.radio_button_off,
                    color: settings.hrirPath == item.path
                        ? AppTheme.primaryGreen
                        : null,
                  ),
                  title: Text(item.name),
                  subtitle: Text(
                    '${item.channels}ch · ${(item.sampleRate / 1000).toStringAsFixed(item.sampleRate % 1000 == 0 ? 0 : 1)} kHz',
                  ),
                  trailing: item.name == 'oal_dflt.wav'
                      ? const Text(
                          'Default',
                          style: TextStyle(fontSize: 12, color: Colors.grey),
                        )
                      : IconButton(
                          icon: const Icon(Icons.delete_outline),
                          tooltip: 'Remove HRIR',
                          onPressed: () => _deleteHrir(settings, item),
                        ),
                  onTap: () => settings.setHrirProfile(
                    path: item.path,
                    name: item.name,
                    channels: item.channels,
                    sampleRate: item.sampleRate,
                  ),
                ),
          ],
        ),
        const SizedBox(height: 20),
        _SettingsSection(
          title: 'Add HRIR',
          isDark: isDark,
          children: [
            ListTile(
              leading: const Icon(Icons.upload_file_outlined),
              title: const Text('Import HRIR'),
              subtitle: const Text('Load a local .wav impulse file'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => _importWav(settings),
            ),
            ListTile(
              leading: const Icon(Icons.open_in_new),
              title: const Text('Get HRIR Packs'),
              subtitle: const Text('Browse & download HRIR .wav packs'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => launchUrl(
                Uri.parse(HrirService.airtableUrl),
                mode: LaunchMode.externalApplication,
              ),
            ),
          ],
        ),
      ],
    );
  }
}
