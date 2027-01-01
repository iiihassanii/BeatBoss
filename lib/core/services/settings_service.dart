import '../models/lyrics_text_style.dart';
import '../models/mobile_navigation.dart';
import '../models/home_layout.dart';
import '../models/start_page.dart';
import '../models/offline_layout.dart';
import '../models/player_controls.dart';
import '../models/mini_player_design.dart';
import '../models/collection_treatment.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import '../utils/hive/hive_provider.dart';
import 'dart:convert';
import '../utils/platform_helper.dart'; // compile-time conditional
import '../utils/custom_font_loader.dart';

import '../models/models.dart';
import '../models/player_design.dart';
import '../theme/amoled_theme.dart';
import '../theme/monochrome_theme.dart';
import '../models/downloaded_playlist.dart';
import '../models/addon_models.dart';
import '../theme/app_theme.dart';
import 'stream_cache/cache_models.dart';
import 'hrir_service.dart';
import 'local_folder_service.dart';

/// Settings service - matches original Python Settings class
/// Handles theme, download location, play history, user credentials
class SettingsService extends ChangeNotifier {
  static const String _boxName = 'beatboss_settings';
  late Box _box;

  bool _initialized = false;
  bool get isInitialized => _initialized;

  // Settings keys
  static const String _keyTheme = 'theme';
  static const String _keyDownloadLocation = 'download_location';
  static const String _keyPlayHistory = 'play_history';
  static const String _keyUser = 'user';

  static const String _keyDownloadedTracks = 'downloaded_tracks';
  // New: Store Track metadata (ID -> JSON)
  static const String _keyDownloadedTracksMeta = 'downloaded_tracks_meta';
  static const String _keyDownloadedPlaylists = 'downloaded_playlists';
  // Addon system
  static const String _keyAddonsList = 'addons_list';
  /// Recovery switch: no add-on is contacted until the owner turns it off.
  static const String _keySafeMode = 'safe_mode';
  static const String _keyActiveAddonId = 'active_addon_id';
  static const String _keyRemovedBuiltins = 'removed_builtins';
  static const String _keyAccentColor = 'accent_color';
  static const String _keySeekbarStyle = 'seekbar_style';
  static const String _keyVisualizerStyle = 'visualizer_style';
  static const String _keyPreviousVisualizerStyle = 'previous_visualizer_style';
  static const String _keyVisualizerArtworkGradient = 'visualizer_artwork_gradient';
  static const String _keyVisualizerColorStrength = 'visualizer_color_strength';
  static const String _keyVisualizerBackdropStyle = 'visualizer_backdrop_style';
  static const String _keyVisualizerPlainBackdrop = 'visualizer_plain_backdrop';
  static const String _keyVisualizerCoverPalette = 'visualizer_cover_palette';
  static const String _keyLiquidVoiceOrbCoverPalette = 'liquid_voice_orb_cover_palette';
  static const String _keyPlayerDesign = 'player_design';
  // Every profile is seeded with a player design, so the stored value alone
  // cannot say whether the user chose one. This flag records an actual pick.
  static const String _keyPlayerDesignChosen = 'player_design_chosen';
  static const String _keyUseDynamicPlayerColors = 'dynamic_player_colors';
  static const String _keyCompactTrackList = 'compact_track_list';
  static const String _keyPlayerArtRadius = 'player_art_radius';
  static const String _keyPlayerBgBlur = 'player_bg_blur';
  static const String _keyPlayerGradientOpacity = 'player_gradient_opacity';
  static const String _keyCardRadius = 'card_radius';
  static const String _keyShowTrackArtInLists = 'show_track_art_in_lists';
  static const String _keyShowQualityBadges = 'show_quality_badges';
  static const String _keyLyricsFontSize = 'lyrics_font_size';
  static const String _keyLyricsTextStyle = 'lyrics_text_style';
  static const String _keySeekbarHeight = 'seekbar_height';
  static const String _keyWavyAmplitude = 'wavy_amplitude';
  static const String _keyPlayerArtShadow = 'player_art_shadow';
  static const String _keyPlayerShowBgArt = 'player_show_bg_art';
  static const String _keyAnimatedCoverArt = 'animated_cover_art';
  static const String _keyPrivateVideoBackdrops = 'private_video_backdrops';
  static const String _keyLyricsCentered = 'lyrics_centered';
  static const String _keyLyricsDimOpacity = 'lyrics_dim_opacity';
  static const String _keyWordSyncedLyrics = 'word_synced_lyrics';
  static const String _keyLyricsScriptMode = 'lyrics_script_mode';
  static const String _keyLyricsDualScript = 'lyrics_dual_script';
  static const String _keyEnableMarquee = 'enable_marquee';
  static const String _keyHighFpsMode = 'high_fps_mode';

  // Local stream cache
  static const String _keyLocalCacheEnabled = 'local_cache_enabled';
  static const String _keyLocalCacheMaxMb = 'local_cache_max_mb';
  static const String _keyStreamCacheIndex = 'stream_cache_index';

  // New settings
  static const String _keyUseLastFmRecommendations = 'use_lastfm_recs';
  static const String _keyRecProvider = 'rec_provider';
  static const String _keyAutoplayProvider = 'autoplay_provider';
  static const String _keyResolveMethod = 'primary_resolve_method';
  static const String _keyUseAddonCatalogRecs = 'use_addon_catalog_recs';
  static const String _keyAutoplaySimilar = 'autoplay_similar';
  static const String _keyEnablePrefetch = 'enable_prefetch';
  static const String _keyPrefetchDuration = 'prefetch_duration';
  static const String _keyCrossfadeDuration = 'crossfade_duration';
  static const String _keyGaplessPlayback = 'gapless_playback';
  static const String _keySmartCrossfade = 'smart_crossfade';
  static const String _keyFullscreenLeftPaneProportion =
      'fullscreen_left_pane_proportion';
  static const String _keyFontFamily = 'app_font_family';
  static const String _keyFontScale = 'app_font_scale';
  static const String _keyCustomFonts = 'custom_fonts';

  // Audio Engine (mpv_audio_kit): Bit-Perfect, Loudness Normalization & Equalizer
  static const String _keyBitPerfectMode = 'bit_perfect_mode';
  static const String _keyLoudnessNormalization = 'loudness_normalization';
  static const String _keyAudioDriver = 'audio_driver';
  static const String _keyEqualizerEnabled = 'equalizer_enabled';
  static const String _keyEqualizerPreset = 'equalizer_preset';
  static const String _keyEqualizerBands = 'equalizer_bands';
  static const String _keyHrirEnabled = 'hrir_enabled';
  static const String _keyHrirSpatialOnly = 'hrir_spatial_only';
  static const String _keyHrirPath = 'hrir_path';
  static const String _keyHrirName = 'hrir_name';
  static const String _keyHrirChannels = 'hrir_channels';
  static const String _keyHrirSampleRate = 'hrir_sample_rate';
  static const String _keyHrirGainDb = 'hrir_gain_db';
  static const String _keyHrirSpatialAutoLoudnorm = 'hrir_spatial_auto_loudnorm';
  static const String _keyHrirSpatialBoostDb = 'hrir_spatial_boost_db';
  static const String _keyHrirWidth = 'hrir_width';
  static const String _keyHrirCrossfeed = 'hrir_crossfeed';

  // Podcast skip intervals
  static const String _keyPodcastForwardSeconds = 'podcast_forward_seconds';
  static const String _keyPodcastBackwardSeconds = 'podcast_backward_seconds';

  // Auto-updater
  static const String _keySkippedUpdateVersion = 'skipped_update_version';

  // On-demand crash & diagnostic logging
  static const String _keyDiagnosticLogging = 'enable_diagnostic_logging';

  // Discord Rich Presence
  static const String _keyDiscordRpcEnabled = 'discord_rpc_enabled';
  static const String _keyDiscordShowAddonName = 'discord_show_addon_name';
  static const String _keyDiscordTimerMode = 'discord_timer_mode';
  static const String _keyDiscordShowAlbum = 'discord_show_album';
  static const String _keyPlayerVolume = 'player_volume';
  static const String _keyDiscordShowCoverArt = 'discord_show_cover_art';
  static const String _keyDiscordShowPauseState = 'discord_show_pause_state';
  static const String _keyDiscordClearOnPause = 'discord_clear_on_pause';
  static const String _keyDiscordShowButtons = 'discord_show_buttons';

  // Desktop Window / System Tray
  static const String _keyCloseToTray = 'close_to_tray';

  // App Language
  static const String _keyLocaleCode = 'app_locale_code';

  // UI Style Preset (beatboss, aurora, mornye)
  static const String _keyUiStyle = 'ui_style';

  Future<void> init() async {
    _box = await Hive.openBox(_boxName);
    await _stageLegacyAppearance();
    _initialized = true;
    AppTheme.accentColor = Color(accentColorValue);
    AppTheme.uiStyle = uiStyle;
    await _loadSavedCustomFonts();
    if (!kIsWeb && (hrirPath == null || hrirPath!.isEmpty)) {
      final def = await HrirService.instance.ensureDefaultHrir();
      if (def != null) {
        await _box.put(_keyHrirPath, def.path);
        await _box.put(_keyHrirName, def.name);
        await _box.put(_keyHrirChannels, def.channels);
        await _box.put(_keyHrirSampleRate, def.sampleRate);
      }
    }
    notifyListeners();
  }

  Future<void> reloadFromStorage() async {
    await _stageLegacyAppearance();
    _downloadedTracksCache = null;
    _downloadFileExistsCache.clear();
    AppTheme.accentColor = Color(accentColorValue);
    AppTheme.uiStyle = uiStyle;
    await _loadSavedCustomFonts();
    if (!kIsWeb && (hrirPath == null || hrirPath!.isEmpty)) {
      final def = await HrirService.instance.ensureDefaultHrir();
      if (def != null) {
        await _box.put(_keyHrirPath, def.path);
        await _box.put(_keyHrirName, def.name);
        await _box.put(_keyHrirChannels, def.channels);
        await _box.put(_keyHrirSampleRate, def.sampleRate);
      }
    }
    notifyListeners();
  }

  int get accentColorValue =>
      _box.get(_keyAccentColor, defaultValue: 0xFF1DB954) as int;

  Future<void> setAccentColor(int argb) async {
    await _box.put(_keyAccentColor, argb);
    AppTheme.accentColor = Color(argb);
    notifyListeners();
  }

  static const _keyLiquidDockTint = 'liquid_dock_tint';

  double get liquidDockTint {
    if (!_initialized) return 0;
    final stored = _box.get(_keyLiquidDockTint);
    return stored is num && stored.isFinite
        ? stored.toDouble().clamp(0.0, 1.0)
        : 0;
  }

  Future<void> applyAccentTheme(int argb, double tint) async {
    final normalized = tint.isFinite ? tint.clamp(0.0, 1.0).toDouble() : 0.0;
    final accentChanged = accentColorValue != argb;
    final tintChanged = liquidDockTint != normalized;
    if (!accentChanged && !tintChanged) return;
    await _box.putAll({
      if (accentChanged) _keyAccentColor: argb,
      if (tintChanged) _keyLiquidDockTint: normalized,
    });
    if (accentChanged) AppTheme.accentColor = Color(argb);
    notifyListeners();
  }

  static const _keyKaraokeLyrics = 'karaoke_lyrics';

  bool get karaokeLyrics => !_initialized ||
      _box.get(_keyKaraokeLyrics, defaultValue: LyricsDefaults.karaoke) == true;

  Future<void> setKaraokeLyrics(bool value) async {
    await _box.put(_keyKaraokeLyrics, value);
    notifyListeners();
  }

  static const _downloadView = 'downloads_view_v1';
  static const _downloadViews = {'classic', 'grid', 'manager', 'storage'};
  String get downloadView {
    final value = _hubString(_downloadView);
    return _downloadViews.contains(value) ? value : 'classic';
  }

  Future<void> setDownloadView(String id) async {
    if (!_downloadViews.contains(id)) return;
    await _box.put(_downloadView, id);
    notifyListeners();
  }

  static const _queueLayout = 'queue_layout_v1';
  static const _queueLayoutOptions = ['classic','floating','compact','artwork'];

  String get queueLayout {
    final value = _hubString(_queueLayout);
    return _queueLayoutOptions.contains(value) ? value : 'classic';
  }

  Future<void> setQueueLayout(String id) async {
    if (!_queueLayoutOptions.contains(id)) return;
    await _box.put(_queueLayout, id);
    notifyListeners();
  }

  static const _searchLayout = 'search_layout_v1';
  static const _searchLayoutOptions = ['classic','minimal','grid','editorial'];

  String get searchLayout {
    final value = _hubString(_searchLayout);
    return _searchLayoutOptions.contains(value) ? value : 'classic';
  }

  Future<void> setSearchLayout(String id) async {
    if (!_searchLayoutOptions.contains(id)) return;
    await _box.put(_searchLayout, id);
    notifyListeners();
  }

  static const _hubLayout = 'library_layout_v1';
  static const _hubColumns = 'library_columns_v1';
  static const _hubSpacing = 'library_spacing_v1';
  static const _hubOrder = 'library_order_v1';
  static const _hubHidden = 'library_hidden_v1';

  String _hubString(String key) {
    final raw = _initialized ? _box.get(key) : null;
    return raw is String ? raw : '';
  }

  String get libraryLayoutId => _hubString(_hubLayout);
  int get libraryColumns => (int.tryParse(_hubString(_hubColumns)) ?? 2).clamp(2, 4).toInt();
  double get librarySpacing => (int.tryParse(_hubString(_hubSpacing)) ?? 12).clamp(4, 20).toDouble();
  List<String> get hubOrder {
    final raw = _hubString(_hubOrder);
    if (raw.isEmpty) return librarySectionOrder;
    return raw.split(',').where((id) => id.isNotEmpty).toSet().toList();
  }
  Set<String> get hubHidden => _hubString(_hubHidden).split(',').where((id) => id.isNotEmpty).toSet();

  Future<void> setLibraryLayout(String id, int columns, double spacing,
      List<String> order, Set<String> hidden) async {
    await _box.putAll({
      _hubLayout: id, _hubColumns: columns.toString(),
      _hubSpacing: spacing.round().toString(), _hubOrder: order.join(','),
      _hubHidden: hidden.join(','),
    });
    notifyListeners();
  }

  static const _navigation = 'mobile_navigation_v1';
  MobileNavigation get mobileNavigation => MobileNavigation.parse(
      _initialized ? _box.get(_navigation) : null);
  Future<void> setMobileNavigation(MobileNavigation config) async {
    await _box.put(_navigation, config.encoded);
    notifyListeners();
  }

  static const _homeLayout = 'home_layout_v1';
  HomeLayout get homeLayout => HomeLayout.read(_initialized ? _box.get(_homeLayout) : null);
  static const _homeSections = 'home_sections_v1';
  String get homeSections {
    final raw = _initialized ? _box.get(_homeSections) : null;
    return raw is String ? raw : '';
  }

  Future<void> setHomeLayout(HomeLayout layout, {String? sections}) async {
    await _box.putAll({
      _homeLayout: layout.id,
      if (sections != null) _homeSections: sections,
    });
    notifyListeners();
  }

  static const _startPage = 'start_page_v1';
  StartPage get startPage => StartPage.read(_initialized ? _box.get(_startPage) : null);
  Future<void> setStartPage(StartPage page) async {
    if (page == startPage) return;
    await _box.put(_startPage, page.id);
    notifyListeners();
  }

  static const _smallOfflineCards = 'small_offline_cards_v1';
  bool get smallOfflineCards => _initialized && _box.get(_smallOfflineCards) == true;
  static const _offlineLayout = 'home_offline_layout_v1';
  OfflineLayout get offlineLayout => OfflineLayout.read(
      _initialized ? _box.get(_offlineLayout) : null);

  Future<void> setOfflineLayout(OfflineLayout value, {bool? small}) async {
    if (offlineLayout == value && (small == null || small == smallOfflineCards)) return;
    await _box.putAll({
      _offlineLayout: value.id,
      if (small != null) _smallOfflineCards: small,
    });
    notifyListeners();
  }

  static const _coverLyrics = 'cover_lyrics_v1';
  CoverLyrics get coverLyrics => CoverLyrics.read(
      _initialized ? _box.get(_coverLyrics) : null);
  static const _transportOrder = 'transport_order_v1';
  TransportOrder get transportOrder => TransportOrder.read(
      _initialized ? _box.get(_transportOrder) : null);

  static const _coverHold = 'cover_hold_v1';
  ExtraControl? get coverHold {
    final id = _initialized ? _box.get(_coverHold) : null;
    for (final item in ExtraControl.values) {
      if (item.id == id) return item;
    }
    return null;
  }

  static const _doubleTapCover = 'double_tap_cover_v1';
  bool get doubleTapCover => _initialized && _box.get(_doubleTapCover) == true;

  static const _extraControls = 'player_extras_v1';
  static const _trackSwipe = 'track_swipe_v1';

  List<ExtraControl> get extraControls =>
      ExtraControl.read(_initialized ? _box.get(_extraControls) : null);
  TrackSwipe get trackSwipe =>
      TrackSwipe.read(_initialized ? _box.get(_trackSwipe) : null);

  Future<void> setPlayerControls(List<ExtraControl> actions, TrackSwipe swipe, {bool? doubleTap, String? holdId, TransportOrder? order, CoverLyrics? lyrics}) async {
    await _box.putAll({
      _extraControls: actions.toSet().map((e) => e.id).join(','),
      _trackSwipe: swipe.id,
      if (lyrics != null) _coverLyrics: lyrics.id,
      if (order != null) _transportOrder: order.id,
      if (holdId != null) _coverHold: holdId,
      if (doubleTap != null) _doubleTapCover: doubleTap,
    });
    notifyListeners();
  }

  static const _keyMiniDesign = 'mini_design_v1';

  MiniPlayerDesign? get miniDesign => _initialized
      ? MiniPlayerDesign.read(_box.get(_keyMiniDesign))
      : null;

  Future<void> setMiniDesign(MiniPlayerDesign? design) async {
    if (miniDesign == design) return;
    await _box.put(_keyMiniDesign, design?.id ?? 'theme');
    notifyListeners();
  }

  static const _keyMiniPlayerVinyl = 'mini_player_vinyl';

  bool get miniPlayerVinyl => !_initialized ||
      _box.get(_keyMiniPlayerVinyl, defaultValue: true) == true;

  Future<void> setMiniPlayerVinyl(bool value) async {
    await _box.put(_keyMiniPlayerVinyl, value);
    notifyListeners();
  }

  static const _tempo = 'theme_motion_tempo_v1';
  static const _strength = 'theme_haptic_strength_v1';
  static const _reduce = 'reduce_motion_v1';

  double get motionTempo {
    final value = _initialized ? _box.get(_tempo) : null;
    return value == 0.7 || value == 1.4 ? (value as num).toDouble() : 1.0;
  }

  String get hapticStrength {
    final value = _initialized ? _box.get(_strength) : null;
    return const ['light', 'medium', 'heavy'].contains(value)
        ? value as String : 'selection';
  }

  bool get reduceTransparency =>
      _initialized && _box.get('reduce_transparency_v1') == true;

  Future<void> setReduceTransparency(bool enabled) async {
    await _box.put('reduce_transparency_v1', enabled);
    notifyListeners();
  }

  bool get reduceMotion => _initialized && _box.get(_reduce) == true;

  Future<void> setMotionTempo(double value) async {
    if (!const [0.7, 1.0, 1.4].contains(value)) return;
    await _box.put(_tempo, value);
    notifyListeners();
  }

  Future<void> setHapticStrength(String value) async {
    if (!const ['selection', 'light', 'medium', 'heavy'].contains(value)) return;
    await _box.put(_strength, value);
    notifyListeners();
  }

  Future<void> setReduceMotion(bool value) async {
    await _box.put(_reduce, value);
    notifyListeners();
  }

  static const _keyHapticFeedback = 'haptic_feedback';

  bool get hapticFeedback => !_initialized ||
      (_box.get(_keyHapticFeedback, defaultValue: true) as bool);

  Future<void> setHapticFeedback(bool value) async {
    await _box.put(_keyHapticFeedback, value);
    notifyListeners();
  }

  /// Fullscreen player seekbar style: 'normal', 'wavy', 'sleek', 'waveform', 'heartbeat', 'bars'.
  String get seekbarStyle =>
      (_box.get(_keySeekbarStyle, defaultValue: 'normal') as String?) ??
      'normal';

  Future<void> setSeekbarStyle(String style) async {
    await _box.put(_keySeekbarStyle, style);
    notifyListeners();
  }

  /// Audio visualiser style ID ('off' or one of the selectable presets).
  String get visualizerStyle =>
      (_box.get(_keyVisualizerStyle, defaultValue: 'particleOrb') as String?) ??
      'particleOrb';

  Future<void> setVisualizerStyle(String style) async {
    final previous = visualizerStyle;
    if (style == previous) return;
    await _box.putAll({
      if (style == 'particleOrb') _keyPreviousVisualizerStyle: previous,
      _keyVisualizerStyle: style,
    });
    notifyListeners();
  }

  bool get useParticleOrb => visualizerStyle == 'particleOrb';

  Future<void> setUseParticleOrb(bool enabled) {
    if (enabled) return setVisualizerStyle('particleOrb');
    if (!useParticleOrb) return Future.value();
    final previous = _box.get(_keyPreviousVisualizerStyle, defaultValue: 'bars');
    return setVisualizerStyle(
        previous is String && previous != 'particleOrb' ? previous : 'bars');
  }

  bool get visualizerArtworkGradient =>
      _box.get(_keyVisualizerArtworkGradient, defaultValue: true) == true;

  Future<void> setVisualizerArtworkGradient(bool enabled) async {
    await _box.put(_keyVisualizerArtworkGradient, enabled);
    notifyListeners();
  }

  String get visualizerBackdropStyle =>
      (_box.get(_keyVisualizerBackdropStyle, defaultValue: 'cover') as String?) ?? 'cover';

  Future<void> setVisualizerBackdropStyle(String value) async {
    await _box.put(_keyVisualizerBackdropStyle, value);
    notifyListeners();
  }

  /// The full-screen Visualizer can hide its backdrop without changing the
  /// shared preset used by Now Playing and other surfaces.
  bool get visualizerPlainBackdrop =>
      _box.get(_keyVisualizerPlainBackdrop, defaultValue: false) == true;

  Future<void> hideVisualizerBackdrop() async {
    await _box.put(_keyVisualizerPlainBackdrop, true);
    notifyListeners();
  }

  /// Choosing a preset in the visualizer also turns the backdrop on.
  Future<void> selectVisualizerBackdrop(String value) async {
    await _box.putAll({
      _keyVisualizerBackdropStyle: value,
      _keyVisualizerArtworkGradient: true,
      _keyVisualizerPlainBackdrop: false,
    });
    notifyListeners();
  }

  bool get lockScreenPresetArtwork =>
      _box.get('ios_lock_screen_preset_artwork', defaultValue: false) == true;

  Future<void> setLockScreenPresetArtwork(bool enabled) async {
    await _box.put('ios_lock_screen_preset_artwork', enabled);
    notifyListeners();
  }

  bool get liquidVoiceOrbCoverPalette =>
      _box.get(_keyLiquidVoiceOrbCoverPalette, defaultValue: true) == true;

  Future<void> setLiquidVoiceOrbCoverPalette(bool enabled) async {
    await _box.put(_keyLiquidVoiceOrbCoverPalette, enabled);
    notifyListeners();
  }

  bool get visualizerBackgroundBend =>
      _box.get('visualizer_background_bend', defaultValue: true) == true;

  Future<void> setVisualizerBackgroundBend(bool enabled) async {
    await _box.put('visualizer_background_bend', enabled);
    notifyListeners();
  }

  bool get visualizerLyrics =>
      _initialized && _box.get('visualizer_lyrics_v1') == true;

  Future<void> setVisualizerLyrics(bool value) async {
    await _box.put('visualizer_lyrics_v1', value);
    notifyListeners();
  }

  bool get visualizerOrbBend =>
      _box.get('visualizer_orb_bend', defaultValue: false) == true;

  Future<void> setVisualizerOrbBend(bool enabled) async {
    await _box.put('visualizer_orb_bend', enabled);
    notifyListeners();
  }

  bool get visualizerCoverPalette =>
      _box.get(_keyVisualizerCoverPalette, defaultValue: true) == true;

  Future<void> setVisualizerCoverPalette(bool value) async {
    await _box.put(_keyVisualizerCoverPalette, value);
    notifyListeners();
  }

  double get visualizerColorStrength {
    final stored = _box.get(_keyVisualizerColorStrength, defaultValue: 0.85);
    return stored is num && stored.isFinite ? stored.toDouble().clamp(0.0, 1.0) : 0.85;
  }

  Future<void> setVisualizerColorStrength(double value) async {
    if (!value.isFinite) return;
    await _box.put(_keyVisualizerColorStrength, value.clamp(0.0, 1.0));
    notifyListeners();
  }

  static const _playlistHeader = 'playlist_header_v1';

  CollectionTreatment? get playlistHeader =>
      CollectionTreatment.read(_box.get(_playlistHeader));

  Future<void> setPlaylistHeader(CollectionTreatment? choice) async {
    if (playlistHeader == choice) return;
    await _box.put(_playlistHeader, choice?.id ?? 'default');
    notifyListeners();
  }

  PlayerDesign get playerDesign =>
      PlayerDesign.fromStorage(_box.get(_keyPlayerDesign));

  bool get playerDesignChosen =>
      (_box.get(_keyPlayerDesignChosen, defaultValue: false) as bool?) ??
      false;

  Future<void> setPlayerDesign(PlayerDesign design) async {
    if (design == playerDesign && playerDesignChosen) return;
    await _box.putAll({
      _keyPlayerDesign: design.id,
      _keyPlayerDesignChosen: true,
    });
    notifyListeners();
  }

  /// Back to this theme's own player: the stored design stops counting.
  Future<void> clearPlayerDesign() async {
    if (!playerDesignChosen) return;
    await _box.putAll({
      _keyPlayerDesignChosen: false,
      _keyPlayerDesign: _appearanceDefaults(uiStyle)[_keyPlayerDesign],
    });
    notifyListeners();
  }

  bool get useDynamicPlayerColors =>
      (_box.get(_keyUseDynamicPlayerColors, defaultValue: true) as bool?) ??
      true;

  Future<void> setUseDynamicPlayerColors(bool value) async {
    await _box.put(_keyUseDynamicPlayerColors, value);
    notifyListeners();
  }

  bool get compactTrackList =>
      (_box.get(_keyCompactTrackList, defaultValue: false) as bool?) ?? false;

  Future<void> setCompactTrackList(bool value) async {
    await _box.put(_keyCompactTrackList, value);
    notifyListeners();
  }

  double get playerBgBlur =>
      ((_box.get(_keyPlayerBgBlur, defaultValue: 50.0) as num?)?.toDouble() ??
              50.0)
          .clamp(0.0, 90.0);

  Future<void> setPlayerBgBlur(double sigma) async {
    await _box.put(_keyPlayerBgBlur, sigma.clamp(0.0, 90.0));
    notifyListeners();
  }

  double get playerGradientOpacity =>
      ((_box.get(_keyPlayerGradientOpacity, defaultValue: 0.75) as num?)
                  ?.toDouble() ??
              0.75)
          .clamp(0.35, 0.95);

  Future<void> setPlayerGradientOpacity(double value) async {
    await _box.put(_keyPlayerGradientOpacity, value.clamp(0.35, 0.95));
    notifyListeners();
  }

  double get cardRadius =>
      ((_box.get(_keyCardRadius, defaultValue: 12.0) as num?)?.toDouble() ??
              12.0)
          .clamp(0.0, 24.0);

  Future<void> setCardRadius(double radius) async {
    await _box.put(_keyCardRadius, radius.clamp(0.0, 24.0));
    notifyListeners();
  }

  bool get showTrackArtInLists =>
      (_box.get(_keyShowTrackArtInLists, defaultValue: true) as bool?) ?? true;

  Future<void> setShowTrackArtInLists(bool value) async {
    await _box.put(_keyShowTrackArtInLists, value);
    notifyListeners();
  }

  bool get showQualityBadges =>
      (_box.get(_keyShowQualityBadges, defaultValue: true) as bool?) ?? true;

  Future<void> setShowQualityBadges(bool value) async {
    await _box.put(_keyShowQualityBadges, value);
    notifyListeners();
  }

  Future<void> applyLyricsAppearance({
    required AppUiStyle style,
    required double size,
    required double opacity,
    required bool centered,
    required bool karaoke,
    LyricsTextStyle? textStyle,
  }) async {
    if (uiStyle != style) throw StateError('Theme changed during preview');
    await _box.putAll({
      _keyLyricsFontSize: size.clamp(LyricsDefaults.minSize, LyricsDefaults.maxSize),
      _keyLyricsDimOpacity: opacity.clamp(LyricsDefaults.minDim, LyricsDefaults.maxDim),
      _keyLyricsCentered: centered,
      _keyKaraokeLyrics: karaoke,
      if (textStyle != null) _keyLyricsTextStyle: textStyle.id,
    });
    notifyListeners();
  }

  double get lyricsFontSize =>
      ((_box.get(_keyLyricsFontSize, defaultValue: LyricsDefaults.size) as num?)
                  ?.toDouble() ?? LyricsDefaults.size)
          .clamp(LyricsDefaults.minSize, LyricsDefaults.maxSize);

  Future<void> setLyricsFontSize(double size) async {
    await _box.put(_keyLyricsFontSize, size.clamp(LyricsDefaults.minSize, LyricsDefaults.maxSize));
    notifyListeners();
  }

  LyricsTextStyle get lyricsTextStyle =>
      LyricsTextStyle.read(_box.get(_keyLyricsTextStyle));

  Future<void> setLyricsTextStyle(LyricsTextStyle style) async {
    await _box.put(_keyLyricsTextStyle, style.id);
    notifyListeners();
  }

  double get seekbarHeight =>
      ((_box.get(_keySeekbarHeight, defaultValue: 3.5) as num?)?.toDouble() ??
              3.5)
          .clamp(2.0, 6.0);

  Future<void> setSeekbarHeight(double h) async {
    await _box.put(_keySeekbarHeight, h.clamp(2.0, 6.0));
    notifyListeners();
  }

  double get wavyAmplitude =>
      ((_box.get(_keyWavyAmplitude, defaultValue: 3.5) as num?)?.toDouble() ??
              3.5)
          .clamp(1.5, 6.0);

  Future<void> setWavyAmplitude(double amp) async {
    await _box.put(_keyWavyAmplitude, amp.clamp(1.5, 6.0));
    notifyListeners();
  }

  bool get playerArtShadow =>
      (_box.get(_keyPlayerArtShadow, defaultValue: true) as bool?) ?? true;

  Future<void> setPlayerArtShadow(bool value) async {
    await _box.put(_keyPlayerArtShadow, value);
    notifyListeners();
  }

  bool get playerShowBgArt =>
      (_box.get(_keyPlayerShowBgArt, defaultValue: true) as bool?) ?? true;

  Future<void> setPlayerShowBgArt(bool value) async {
    await _box.put(_keyPlayerShowBgArt, value);
    notifyListeners();
  }

  bool get animatedCoverArt =>
      (_box.get(_keyAnimatedCoverArt, defaultValue: true) as bool?) ?? true;

  Future<void> setAnimatedCoverArt(bool value) async {
    await _box.put(_keyAnimatedCoverArt, value);
    notifyListeners();
  }

  bool get privateVideoBackdrops =>
      _box.get(_keyPrivateVideoBackdrops, defaultValue: true) == true;

  Future<void> setPrivateVideoBackdrops(bool value) async {
    await _box.put(_keyPrivateVideoBackdrops, value);
    notifyListeners();
  }

  bool get lyricsCentered =>
      (_box.get(_keyLyricsCentered, defaultValue: true) as bool?) ?? true;

  /// Use the reference layouts' leading alignment unless the user explicitly
  /// chose a lyric alignment. The default for all existing themes is unchanged.
  bool get referenceLyricsCentered =>
      (_box.get(_keyLyricsCentered) as bool?) ?? false;

  Future<void> setLyricsCentered(bool value) async {
    await _box.put(_keyLyricsCentered, value);
    notifyListeners();
  }

  double get lyricsDimOpacity =>
      ((_box.get(_keyLyricsDimOpacity, defaultValue: LyricsDefaults.dim) as num?)
                  ?.toDouble() ?? LyricsDefaults.dim)
          .clamp(LyricsDefaults.minDim, LyricsDefaults.maxDim);

  Future<void> setLyricsDimOpacity(double opacity) async {
    await _box.put(_keyLyricsDimOpacity, opacity.clamp(LyricsDefaults.minDim, LyricsDefaults.maxDim));
    notifyListeners();
  }

  bool get wordSyncedLyrics =>
      (_box.get(_keyWordSyncedLyrics, defaultValue: true) as bool?) ?? true;

  Future<void> setWordSyncedLyrics(bool value) async {
    await _box.put(_keyWordSyncedLyrics, value);
    notifyListeners();
  }

  /// Lyrics transliteration mode: 'original', 'romanised', 'devanagari'.
  String get lyricsScriptMode =>
      (_box.get(_keyLyricsScriptMode, defaultValue: 'original') as String?) ??
      'original';

  Future<void> setLyricsScriptMode(String mode) async {
    await _box.put(_keyLyricsScriptMode, mode);
    notifyListeners();
  }

  bool get enableMarquee =>
      (_box.get(_keyEnableMarquee, defaultValue: true) as bool?) ?? true;

  Future<void> setEnableMarquee(bool value) async {
    await _box.put(_keyEnableMarquee, value);
    notifyListeners();
  }

  /// Unlock device display refresh rate (90/120Hz+ on Android) and higher
  /// lyric/seekbar frame pacing.
  bool get highFpsMode =>
      (_box.get(_keyHighFpsMode, defaultValue: false) as bool?) ?? false;

  Future<void> setHighFpsMode(bool value) async {
    await _box.put(_keyHighFpsMode, value);
    await applyDisplayRefreshRate();
    notifyListeners();
  }

  bool get loudnessNormalization =>
      (_box.get(_keyLoudnessNormalization, defaultValue: false) as bool?) ??
      false;

  Future<void> setLoudnessNormalization(bool value) async {
    await _box.put(_keyLoudnessNormalization, value);
    notifyListeners();
  }

  Future<void> applyDisplayRefreshRate() async {
    if (kIsWeb || !PlatformHelper.isAndroid) return;
    try {
      const channel = MethodChannel('com.beatboss.app/display');
      await channel.invokeMethod<bool>('setHighFps', {'enabled': highFpsMode});
    } catch (_) {}
  }

  double get playerArtRadius =>
      ((_box.get(_keyPlayerArtRadius, defaultValue: 16.0) as num?)
          ?.toDouble()) ??
      16.0;

  Future<void> setPlayerArtRadius(double value) async {
    await _box.put(_keyPlayerArtRadius, value);
    notifyListeners();
  }

  // ========== Theme ==========
  bool get isDarkMode => (_box.get(_keyTheme, defaultValue: 'dark')) == 'dark';

  String get theme => _box.get(_keyTheme, defaultValue: 'dark');

  Future<void> setTheme(String theme) async {
    await _box.put(_keyTheme, theme);
    notifyListeners();
  }

  Future<void> toggleTheme() async {
    await setTheme(isDarkMode ? 'light' : 'dark');
  }

  AppUiStyle get uiStyle => uiStyleFromString(
      _box.get(_keyUiStyle, defaultValue: 'beatboss') as String?);

  static const appearanceStage = 'appearance_migration_stage_v1';

  // Rebuild a partial stage from legacy slots. The profile itself is the
  // commit marker, and old clients keep reading their original keys.
  Future<void> _stageLegacyAppearance() async {
    final raw = _box.get(_keyUiStyle);
    if (raw != null && raw is! String) return;
    final style = uiStyleFromString(raw as String?);
    if (raw != null && raw != style.storageId) return;
    final target = _profileKey(style);
    if (!_box.containsKey(target)) {
      final values = _appearanceDefaults(style);
      if (!values.keys.any(_box.containsKey)) return;
      values.updateAll((key, fallback) => _box.get(key) ?? fallback);
      try {
        validateAppearanceBackup(values);
      } on FormatException {
        return;
      }
      await _box.put(appearanceStage, values);
      final staged = _box.get(appearanceStage);
      if (staged is! Map || !mapEquals(staged, values)) return;
      if (_box.get(_keyUiStyle) != raw || _box.containsKey(target)) return;
      await _box.put(target, values);
      final saved = _box.get(target);
      if (saved is! Map || !mapEquals(saved, values)) return;
    }
    if (_box.containsKey(appearanceStage)) await _box.delete(appearanceStage);
  }

  String _profileKey(AppUiStyle style) => 'appearance_v1_${style.storageId}';

  // Keep the active values in their original slots for existing readers and
  // backups. The first switch captures legacy settings for the outgoing style.
  Map<String, Object?> _appearanceDefaults(AppUiStyle style) => {
        _keyAccentColor: style.defaultAccent.toARGB32(),
        _keyLiquidDockTint: 0.0,
        // Each identity starts at its own geometry; the user can still change
        // any of it and the value is stored in that style's own profile.
        _keyCardRadius: switch (style) {
          AppUiStyle.amoledBlack => AmoledTheme.radius,
          AppUiStyle.monochrome => MonochromeTheme.radius,
          _ => 12.0,
        },
        _tempo: 1.0,
    _strength: 'selection',
    _downloadView: 'classic',
    _queueLayout: 'classic',
    _searchLayout: 'classic',
    _hubLayout: 'theme',
        _hubColumns: '2',
        _hubSpacing: '12',
        _hubOrder: '',
        _hubHidden: '',
        _navigation: const MobileNavigation().encoded,
        _homeSections: '',
        _homeLayout: HomeLayout.theme.id,
        _startPage: StartPage.home.id,
        _smallOfflineCards: false,
        _offlineLayout: OfflineLayout.groupsFirst.id,
        _coverLyrics: CoverLyrics.hidden.id,
        _transportOrder: TransportOrder.standard.id,
        _coverHold: 'off',
        _doubleTapCover: false,
        _extraControls: 'lyrics,queue',
        _trackSwipe: TrackSwipe.standard.id,
        _keyMiniDesign: 'theme',
        _keyMiniPlayerVinyl: true,
        _keyPlayerShowBgArt: true,
        _keyPlayerBgBlur: 50.0,
        // Each identity opens with the renderer that matches its composition.
        // The user's choice is still stored in that style's own profile.
        _keyVisualizerStyle: switch (style) {
          AppUiStyle.retroAnalog => 'analogVu',
          AppUiStyle.cyberpunk => 'infinityTunnel',
          AppUiStyle.amoledBlack => 'minimalLine',
          AppUiStyle.monochrome => 'bars',
          AppUiStyle.softTouch => 'fluidMotion',
          AppUiStyle.soft3d => 'pulseRings',
          _ => 'particleOrb',
        },
        _keyPreviousVisualizerStyle: 'bars',
        _keyVisualizerArtworkGradient: true,
        _keyVisualizerColorStrength: 0.85,
        _keyVisualizerBackdropStyle: 'cover',
        _keyVisualizerPlainBackdrop: false,
        _keyVisualizerCoverPalette: true,
        _keyLiquidVoiceOrbCoverPalette: true,
        'visualizer_background_bend': true,
        'visualizer_lyrics_v1': false,
        'visualizer_orb_bend': false,
        _playlistHeader: 'default',
        _keyPlayerDesignChosen: false,
        _keyPlayerDesign: switch (style) {
          AppUiStyle.amoledBlack => PlayerDesign.minimal.id,
          AppUiStyle.monochrome => PlayerDesign.lyricsFocus.id,
          AppUiStyle.retroAnalog => PlayerDesign.cassette.id,
          AppUiStyle.cyberpunk => PlayerDesign.visualizer.id,
          _ => PlayerDesign.current.id,
        },
        _keySeekbarStyle: switch (style) {
          AppUiStyle.amoledBlack => 'thin',
          AppUiStyle.monochrome => 'segmented',
          _ => 'normal',
        },
        _keySeekbarHeight: 3.5,
        _keyWavyAmplitude: 3.5,
        _keyPlayerArtRadius: 16.0,
        _keyPlayerArtShadow: true,
        _keyLyricsFontSize: LyricsDefaults.size,
        // Each identity opens with the lyric style that matches its composition.
        _keyLyricsTextStyle: LyricsTextStyle.forStorageId(style.storageId).id,
        // The two lyric layouts use different defaults for unset alignment.
        _keyLyricsCentered: null,
        _keyLyricsDimOpacity: LyricsDefaults.dim,
        _keyKaraokeLyrics: LyricsDefaults.karaoke,
      };

  /// Validate both legacy slots and inactive profiles before replacing any
  /// selected backup scope. Leave unrecognized fields for newer clients.
  void validateAppearanceBackup(Map values) {
    final defaults = _appearanceDefaults(AppUiStyle.beatboss);
    void check(Map profile) {
      for (final field in defaults.entries) {
        if (!profile.containsKey(field.key)) continue;
        final value = profile[field.key];
        final expected = field.value;
        final valid = switch (expected) {
          double _ => value is num && value.isFinite,
          int _ => value is int,
          bool _ => value is bool,
          String _ => value is String,
          null => value == null || value is bool,
          _ => false,
        };
        if (!valid) throw const FormatException('Invalid appearance field');
      }
    }

    check(values);
    for (final style in AppUiStyle.values) {
      final key = _profileKey(style);
      if (!values.containsKey(key)) continue;
      final profile = values[key];
      if (profile is! Map) {
        throw const FormatException('Invalid appearance profile');
      }
      check(profile);
    }
  }

  /// Read only. A gallery draft must never swap the active profile.
  ({double radius, MiniPlayerDesign? mini, bool vinyl}) galleryProfile(AppUiStyle style) {
    if (style == uiStyle) {
      return (radius: cardRadius, mini: miniDesign, vinyl: miniPlayerVinyl);
    }
    final saved = _box.get(_profileKey(style));
    final defaults = _appearanceDefaults(style);
    Object? read(String key) => saved is Map ? saved[key] : null;
    final radius = read(_keyCardRadius);
    return (
      radius: radius is num && radius.isFinite
          ? radius.toDouble() : (defaults[_keyCardRadius] as num).toDouble(),
      mini: MiniPlayerDesign.read(read(_keyMiniDesign)),
      vinyl: read(_keyMiniPlayerVinyl) != false,
    );
  }

  int accentForStyle(AppUiStyle style) {
    if (style == uiStyle) return accentColorValue;
    final saved = _box.get(_profileKey(style));
    final value = saved is Map ? saved[_keyAccentColor] : null;
    return value is int ? value : _appearanceDefaults(style)[_keyAccentColor] as int;
  }

  /// Reset known appearance slots only. Never delete global settings, unknown
  /// profile keys, media files, library records or another style's overrides.
  Future<bool> resetStyleSection(AppUiStyle expected, String section) async {
    if (!_initialized || expected != uiStyle) return false;
    final defaults = _appearanceDefaults(expected);
    final keys = switch (section) {
      'home' => {_navigation, _homeSections, _homeLayout, _startPage,
        _smallOfflineCards, _offlineLayout, _keyLiquidDockTint},
      'library' => {_hubLayout, _hubColumns, _hubSpacing, _hubOrder, _hubHidden,
        _playlistHeader, _searchLayout, _queueLayout, _downloadView},
      'motion' => {_tempo, _strength},
      'lyrics' => {_keyLyricsFontSize, _keyLyricsCentered, _keyLyricsDimOpacity,
        _keyKaraokeLyrics, _coverLyrics},
      'player' => {_transportOrder, _coverHold, _doubleTapCover, _extraControls,
        _trackSwipe, _keyMiniDesign, _keyMiniPlayerVinyl, _keyPlayerDesign,
        _keyPlayerDesignChosen,
        _keySeekbarStyle, _keySeekbarHeight, _keyWavyAmplitude, _keyPlayerArtRadius,
        _keyPlayerArtShadow, _keyPlayerShowBgArt, _keyPlayerBgBlur},
      'all' => defaults.keys.toSet(),
      _ => <String>{},
    };
    if (keys.isEmpty) return false;
    final next = <String, Object?>{
      for (final key in keys) if (defaults.containsKey(key)) key: defaults[key],
    };
    final profile = _profileKey(expected);
    final stored = _box.get(profile);
    await _box.putAll({
      ...next,
      profile: <dynamic, dynamic>{
        if (stored is Map) ...stored,
        for (final key in defaults.keys) key: _box.get(key) ?? defaults[key],
        ...next,
      },
    });
    AppTheme.accentColor = Color(accentColorValue);
    notifyListeners();
    return true;
  }

  Future<void> setUiStyle(AppUiStyle style) async {
    final previous = uiStyle;
    if (style == previous) return;
    final defaults = _appearanceDefaults(style);
    final saved = _box.get(_profileKey(style));
    final prior = _box.get(_profileKey(previous));
    final current = _appearanceDefaults(previous);
    current.updateAll((key, fallback) => _box.get(key) ?? fallback);
    // Preserve extension fields written by newer clients on round trips.
    final outgoing = <dynamic, dynamic>{
      if (prior is Map) ...prior,
      ...current,
    };
    if (saved is Map) {
      defaults.updateAll((key, fallback) {
        final value = saved[key];
        if (fallback is double && value is num && value.isFinite) {
          return value.toDouble();
        }
        if (fallback is int && value is int) return value;
        if (fallback is String && value is String) return value;
        if ((fallback == null || fallback is bool) && value is bool) {
          return value;
        }
        return fallback;
      });
    }
    await _box.putAll({
      _profileKey(previous): outgoing,
      _keyUiStyle: style.storageId,
      ...defaults,
    });
    AppTheme.uiStyle = uiStyle;
    AppTheme.accentColor = Color(accentColorValue);
    notifyListeners();
  }

  // ========== UI Settings ==========
  double get fullscreenLeftPaneProportion =>
      _box.get(_keyFullscreenLeftPaneProportion, defaultValue: 0.5);

  Future<void> setFullscreenLeftPaneProportion(double value) async {
    await _box.put(_keyFullscreenLeftPaneProportion, value.clamp(0.2, 0.8));
    notifyListeners();
  }

  // ========== Local Stream Cache ==========
  bool get localCacheEnabled =>
      _box.get(_keyLocalCacheEnabled, defaultValue: false) == true;

  Future<void> setLocalCacheEnabled(bool enabled) async {
    await _box.put(_keyLocalCacheEnabled, enabled);
    notifyListeners();
  }

  /// Maximum size of the stream cache in MB.
  int get localCacheMaxMb {
    final value =
        _box.get(_keyLocalCacheMaxMb, defaultValue: kDefaultCacheSizeMb);
    return value is int && value > 0 ? value : kDefaultCacheSizeMb;
  }

  Future<void> setLocalCacheMaxMb(int mb) async {
    await _box.put(_keyLocalCacheMaxMb, mb);
    notifyListeners();
  }

  /// Cache index: key -> [StreamCacheEntry] JSON.
  Map<String, dynamic> getStreamCacheIndex() {
    final data = _box.get(_keyStreamCacheIndex, defaultValue: '{}');
    try {
      return Map<String, dynamic>.from(jsonDecode(data));
    } catch (e) {
      return {};
    }
  }

  /// Persists the cache index without notifying settings listeners (it
  /// changes on every cache hit).
  Future<void> saveStreamCacheIndex(Map<String, dynamic> index) async {
    await _box.put(_keyStreamCacheIndex, jsonEncode(index));
  }

  // ========== Download Location ==========
  Future<String> getDownloadLocation() async {
    // On web, downloads go directly via browser download dialog
    if (kIsWeb) return 'browser';

    String? saved = _box.get(_keyDownloadLocation);
    if (saved != null && saved.isNotEmpty) {
      return saved;
    }
    return defaultDownloadLocation();
  }

  /// The folder a download should actually go to.
  ///
  /// A saved path can stop working under us: it may belong to the previous
  /// install's container, or to a folder the system handed us through a picker
  /// whose access has since lapsed. Failing every download with "could not
  /// write to the download folder" is worse than falling back to the app's own
  /// folder, so a saved path is checked with a real write first and repaired
  /// when it no longer works.
  Future<String> resolveWritableDownloadLocation() async {
    if (kIsWeb) return 'browser';
    final saved = (_box.get(_keyDownloadLocation) as String?)?.trim();
    if (saved == null || saved.isEmpty) return defaultDownloadLocation();
    if (await _canWriteTo(saved)) return saved;
    final fallback = await defaultDownloadLocation();
    debugPrint('[Download] Saved folder is not writable; using $fallback');
    await _box.put(_keyDownloadLocation, fallback);
    notifyListeners();
    return fallback;
  }

  Future<bool> _canWriteTo(String dir) async {
    try {
      await PlatformHelper.ensureDir(dir);
      final probe = '$dir${PlatformHelper.pathSeparator}.beatboss-write-probe';
      await PlatformHelper.writeTextFile(probe, 'ok');
      PlatformHelper.deleteFile(probe);
      return true;
    } catch (_) {
      return false;
    }
  }

  /// The platform's own folder, ignoring anything saved.
  Future<String> defaultDownloadLocation() async {
    // Default: platform-specific Music folder
    if (PlatformHelper.isAndroid) {
      return '/storage/emulated/0/Music/BeatBoss';
    } else if (PlatformHelper.isIOS) {
      final docs = await getApplicationDocumentsDirectory();
      return '${docs.path}/BeatBoss';
    } else if (PlatformHelper.isWindows) {
      return _getWindowsMusicPath();
    } else if (PlatformHelper.isLinux || PlatformHelper.isMacOS) {
      return _getUnixMusicPath();
    }
    return 'downloads';
  }

  String _getWindowsMusicPath() =>
      PlatformHelper.getEnv('USERPROFILE', fallback: '') + r'\Music\BeatBoss';

  String _getUnixMusicPath() =>
      PlatformHelper.getEnv('HOME', fallback: '') + '/Music/BeatBoss';

  bool get hasCustomDownloadLocation {
    final saved = _box.get(_keyDownloadLocation) as String?;
    return saved != null && saved.trim().isNotEmpty;
  }

  Future<void> setDownloadLocation(String path) async {
    await _box.put(_keyDownloadLocation, path);
    notifyListeners();
  }

  Future<void> resetDownloadLocation() async {
    await _box.delete(_keyDownloadLocation);
    notifyListeners();
  }

  // ========== Play History ==========
  List<Track> getPlayHistory() {
    final historyJson = _box.get(_keyPlayHistory, defaultValue: '[]');
    try {
      final List<dynamic> list = jsonDecode(historyJson);
      return list.map((t) => Track.fromJson(t)).toList();
    } catch (e) {
      return [];
    }
  }

  Future<void> setPlayHistory(List<Track> history) async {
    final jsonList = history.map((t) => t.toJson()).toList();
    await _box.put(_keyPlayHistory, jsonEncode(jsonList));
    notifyListeners();
  }

  Future<void> addToPlayHistory(Track track) async {
    if (privateListening) return;
    final history = getPlayHistory();
    // Remove if already exists
    history.removeWhere((t) => t.id == track.id);
    // Add to front
    history.insert(0, track);
    // Keep last 5
    final trimmed = history.take(5).toList();
    await setPlayHistory(trimmed);
  }

  // ========== User / Auth ==========
  User? getUser() {
    final userJson = _box.get(_keyUser);
    if (userJson != null && userJson.isNotEmpty) {
      try {
        return User.fromJson(jsonDecode(userJson));
      } catch (e) {
        return null;
      }
    }
    return null;
  }

  Future<void> saveUser(User user) async {
    await _box.put(_keyUser, jsonEncode(user.toJson()));
    notifyListeners();
  }

  Future<void> clearUser() async {
    await _box.delete(_keyUser);
    notifyListeners();
  }

  bool get isLoggedIn => getUser() != null;
  String? get authToken => getUser()?.token;

  // ========== Downloaded Tracks Registry ==========
  Map<String, String>? _downloadedTracksCache;
  final Map<String, bool> _downloadFileExistsCache = {};

  Map<String, String> getDownloadedTracks() {
    final cached = _downloadedTracksCache;
    if (cached != null) return Map<String, String>.from(cached);
    final data = _box.get(_keyDownloadedTracks, defaultValue: '{}');
    try {
      final parsed = Map<String, String>.from(jsonDecode(data));
      _downloadedTracksCache = parsed;
      return Map<String, String>.from(parsed);
    } catch (e) {
      return {};
    }
  }

  static const individualDownloadsKey = 'downloaded_singles_v1';

  // Never infer explicit individual intent from a legacy path or album tag.
  Set<String> get individualDownloadIds {
    final raw = _box.get(individualDownloadsKey);
    return raw is List ? raw.whereType<String>().toSet() : <String>{};
  }

  Future<void> markIndividualDownload(String id) async {
    if (!getDownloadedTracks().containsKey(id)) return;
    final ids = individualDownloadIds;
    if (!ids.add(id)) return;
    await _box.put(individualDownloadsKey, ids.toList());
    notifyListeners();
  }

  /// Detach only the selected owner when another owner keeps this file.
  /// False means the caller still needs to remove the last physical copy.
  Future<bool> detachSharedDownload(String id, {String? collectionId}) async {
    final records = _downloadedPlaylistRecords();
    final singles = individualDownloadIds;
    final groups = getDownloadedPlaylists().where((p) => p.trackIds.contains(id));
    if (collectionId == null) {
      if (groups.isEmpty) return false;
      if (singles.remove(id)) {
        await _box.put(individualDownloadsKey, singles.toList());
        notifyListeners();
      }
      return true;
    }
    if (!groups.any((group) => group.id == collectionId)) return true;
    if (!singles.contains(id) && !groups.any((p) => p.id != collectionId)) {
      return false;
    }
    final record = Map<String, dynamic>.from(records[collectionId] as Map);
    final remaining = (record['trackIds'] as List).where((v) => v != id).toList();
    if (remaining.isEmpty) {
      records.remove(collectionId);
    } else {
      record['trackIds'] = remaining;
      records[collectionId] = record;
    }
    await _box.put(_keyDownloadedPlaylists, jsonEncode(records));
    notifyListeners();
    return true;
  }

  Future<void> registerDownload(String trackId, String filePath,
      {Track? track}) async {
    final downloads = getDownloadedTracks();
    downloads[trackId] = filePath;
    _downloadedTracksCache = Map<String, String>.from(downloads);
    _downloadFileExistsCache[trackId] = true;
    await _box.put(_keyDownloadedTracks, jsonEncode(downloads));

    if (track != null) {
      final meta = getDownloadedTracksMeta();
      meta[trackId] = track.toJson();
      await _box.put(_keyDownloadedTracksMeta, jsonEncode(meta));
    }
    notifyListeners();
  }

  // Get metadata map
  Map<String, dynamic> getDownloadedTracksMeta() {
    final data = _box.get(_keyDownloadedTracksMeta, defaultValue: '{}');
    try {
      return Map<String, dynamic>.from(jsonDecode(data));
    } catch (e) {
      return {};
    }
  }

  // Get list of downloaded tracks
  List<Track> getDownloadedTracksList() {
    final meta = getDownloadedTracksMeta();
    final fileMap = getDownloadedTracks();

    // Filter out tracks that definitely don't have files (orphaned meta),
    // or keep them if you trust sync. Best to intersect.

    List<Track> tracks = [];
    meta.forEach((key, value) {
      if (fileMap.containsKey(key)) {
        try {
          tracks.add(Track.fromJson(value));
        } catch (e) {
          print("Error parsing track meta for $key: $e");
        }
      }
    });

    // Sort by name or date? Unordered for now.
    return tracks;
  }

  /// Downloads that still have their own on-device audio file. Streaming
  /// cache and separately attached music folders are not downloads.
  List<Track> getAvailableDownloadedTracks() {
    if (kIsWeb) return const [];
    final files = getDownloadedTracks();
    return getDownloadedTracksList().where((track) {
      final path = files[track.id];
      return path != null && PlatformHelper.fileExists(path);
    }).toList(growable: false);
  }

  Map<String, dynamic> _downloadedPlaylistRecords() {
    final raw = _box.get(_keyDownloadedPlaylists, defaultValue: '{}');
    try {
      return Map<String, dynamic>.from(jsonDecode(raw));
    } catch (_) {
      return {};
    }
  }

  List<DownloadedPlaylist> getDownloadedPlaylists() {
    final playlists = <DownloadedPlaylist>[];
    for (final raw in _downloadedPlaylistRecords().values) {
      try {
        playlists.add(DownloadedPlaylist.fromJson(raw));
      } catch (_) {
        // A malformed snapshot must not hide valid downloads.
      }
    }
    return playlists;
  }

  Future<bool> saveDownloadedPlaylist(DownloadedPlaylist playlist) async {
    final available =
        getAvailableDownloadedTracks().map((track) => track.id).toSet();
    if (!playlist.trackIds.any(available.contains)) return false;
    final records = _downloadedPlaylistRecords();
    records[playlist.id] = playlist.toJson();
    await _box.put(_keyDownloadedPlaylists, jsonEncode(records));
    notifyListeners();
    return true;
  }

  Future<void> unregisterDownload(String trackId) async {
    final downloads = getDownloadedTracks();
    final singles = individualDownloadIds;
    if (singles.remove(trackId)) {
      await _box.put(individualDownloadsKey, singles.toList());
    }
    downloads.remove(trackId);
    _downloadedTracksCache = Map<String, String>.from(downloads);
    _downloadFileExistsCache.remove(trackId);
    await _box.put(_keyDownloadedTracks, jsonEncode(downloads));

    // An explicit removal must not rejoin a still-saved collection when the
    // same song is later downloaded on its own. Preserve unrelated pending IDs.
    final records = _downloadedPlaylistRecords();
    var changed = false;
    for (final entry in records.entries.toList()) {
      final record = entry.value;
      if (record is! Map) continue;
      final ids = record['trackIds'];
      if (ids is! List || !ids.contains(trackId)) continue;
      final kept = ids.where((id) => id != trackId).toList();
      if (kept.any(downloads.containsKey)) {
        records[entry.key] = {...record, 'trackIds': kept};
      } else {
        records.remove(entry.key);
      }
      changed = true;
    }
    if (changed) await _box.put(_keyDownloadedPlaylists, jsonEncode(records));

    // Remove meta
    final meta = getDownloadedTracksMeta();
    meta.remove(trackId);
    await _box.put(_keyDownloadedTracksMeta, jsonEncode(meta));

    notifyListeners();
  }

  String? getLocalPath(String trackId) {
    final folderPath = LocalFolderService.instance.getLocalPath(trackId);
    if (folderPath != null) return folderPath;
    final cache = _downloadedTracksCache;
    if (cache != null) return cache[trackId];
    return getDownloadedTracks()[trackId];
  }

  bool isDownloaded(String trackId) {
    if (kIsWeb) return false; // No local files on web
    final path = getLocalPath(trackId);
    if (path == null) return false;
    return _downloadFileExistsCache.putIfAbsent(
      trackId,
      () => PlatformHelper.fileExists(path),
    );
  }

  int get downloadedCount => getDownloadedTracks().length;

  Future<int> getStorageSize() async {
    if (kIsWeb) return 0; // No local filesystem on web
    final downloads = getDownloadedTracks();
    int total = 0;
    for (final path in downloads.values.toSet()) {
      total += PlatformHelper.fileSize(path);
    }
    return total;
  }

  Future<void> clearCache() async {
    final downloads = getDownloadedTracks();
    if (!kIsWeb) {
      for (final path in downloads.values.toSet()) {
        try {
          PlatformHelper.deleteFile(path);
        } catch (e) {
          print('Error deleting $path: $e');
        }
      }
    }
    await _box.putAll({
      _keyDownloadedTracks: '{}',
      _keyDownloadedTracksMeta: '{}',
      _keyDownloadedPlaylists: '{}',
      individualDownloadsKey: <String>[],
    });
    _downloadedTracksCache = null;
    _downloadFileExistsCache.clear();
    notifyListeners();
  }

  // ========== Addon System ==========

  List<AddonManifest> loadAddons() {
    final dataString = _box.get(_keyAddonsList);
    if (dataString == null || dataString.isEmpty) return [];

    try {
      final List<dynamic> jsonList = jsonDecode(dataString);
      return jsonList.map((item) => AddonManifest.fromJson(item)).toList();
    } catch (e) {
      print('[SettingsService] Failed to load addons: $e');
      return [];
    }
  }

  Future<void> saveAddons(List<AddonManifest> addons) async {
    final jsonList = addons.map((a) => a.toJson()).toList();
    await _box.put(_keyAddonsList, jsonEncode(jsonList));
  }

  String? getActiveAddonId() {
    return _box.get(_keyActiveAddonId);
  }

  Future<void> setActiveAddonId(String id) async {
    await _box.put(_keyActiveAddonId, id);
  }

  Map<String, dynamic> getAddonSettings(String addonId) {
    final raw = _box.get('addon_settings_$addonId');
    if (raw is! String || raw.isEmpty) return {};
    try {
      return Map<String, dynamic>.from(jsonDecode(raw) as Map);
    } catch (_) {
      return {};
    }
  }

  Future<void> setAddonSetting(
      String addonId, String key, dynamic value) async {
    final map = getAddonSettings(addonId);
    map[key] = value;
    await _box.put('addon_settings_$addonId', jsonEncode(map));
    notifyListeners();
  }

  String? getAddonDisplayName(String addonId) {
    final v = _box.get('addon_name_$addonId');
    return (v is String && v.trim().isNotEmpty) ? v.trim() : null;
  }

  Future<void> setAddonDisplayName(String addonId, String? name) async {
    if (name == null || name.trim().isEmpty) {
      await _box.delete('addon_name_$addonId');
    } else {
      await _box.put('addon_name_$addonId', name.trim());
    }
    notifyListeners();
  }

  bool getAddonNotificationsEnabled(String addonId) =>
      _box.get('addon_notices_$addonId', defaultValue: true) == true;

  Future<void> setAddonNotificationsEnabled(
      String addonId, bool enabled) async {
    await _box.put('addon_notices_$addonId', enabled);
    notifyListeners();
  }

  /// Safe mode: the app runs on the local library only and no add-on server
  /// is contacted. Global, not per style, because it is a recovery state.
  bool get safeMode => (_box.get(_keySafeMode, defaultValue: false) as bool?) ?? false;

  Future<void> setSafeMode(bool enabled) async {
    await _box.put(_keySafeMode, enabled);
    notifyListeners();
  }

  bool isAddonEnabled(String addonId) =>
      _box.get('addon_enabled_$addonId', defaultValue: true) == true;

  Future<void> setAddonEnabled(String addonId, bool enabled) async {
    await _box.put('addon_enabled_$addonId', enabled);
    notifyListeners();
  }

  bool hasSeenAddonNoticeId(String addonId, String noticeId) {
    final list = _box.get('addon_seen_notices_$addonId');
    return list is List && list.contains(noticeId);
  }

  Future<void> markAddonNoticeIdSeen(String addonId, String noticeId) async {
    final list = List<String>.from(
        (_box.get('addon_seen_notices_$addonId') as List?) ?? const []);
    if (!list.contains(noticeId)) {
      list.add(noticeId);
      await _box.put('addon_seen_notices_$addonId', list);
    }
  }

  // ========== Removed Built-ins ==========

  List<String> getRemovedBuiltins() {
    final data = _box.get(_keyRemovedBuiltins, defaultValue: []);
    return List<String>.from(data);
  }

  bool isBuiltinRemoved(String id) {
    return getRemovedBuiltins().contains(id);
  }

  Future<void> markBuiltinRemoved(String id) async {
    final removed = getRemovedBuiltins();
    if (!removed.contains(id)) {
      removed.add(id);
      await _box.put(_keyRemovedBuiltins, removed);
      notifyListeners();
    }
  }

  Future<void> markBuiltinRestored(String id) async {
    final removed = getRemovedBuiltins();
    if (removed.contains(id)) {
      removed.remove(id);
      await _box.put(_keyRemovedBuiltins, removed);
      notifyListeners();
    }
  }

  // ========== New Playback & Last.fm Settings ==========

  bool get useLastFmRecommendations =>
      _box.get(_keyUseLastFmRecommendations, defaultValue: false);
  Future<void> setUseLastFmRecommendations(bool value) async {
    await _box.put(_keyUseLastFmRecommendations, value);
    notifyListeners();
  }

  /// Value of [recProviderId] that switches every recommendation source off:
  /// no personal recommendations, no autoplay, no radio.
  static const String recSourceOff = 'off';

  /// Which recommendation source is active (see `RecommendationProvider.id`),
  /// or [recSourceOff].
  String get recProviderId =>
      _box.get(_keyRecProvider, defaultValue: 'ytmusic');

  /// A recommendation source is switched on (not [recSourceOff]).
  // Global and explicitly user-selected. Never store provider artwork URLs.
  static const _artistFollows = 'artist_follows_v1';
  Map<String, String> get followedArtists {
    final raw = _initialized ? _box.get(_artistFollows) : null;
    if (raw is! Map) return const {};
    return {
      for (final entry in raw.entries)
        if (entry.key is String && entry.value is String)
          entry.key as String: entry.value as String,
    };
  }

  Future<void> setFollowedArtist(String key, String? name) async {
    final next = <String, String>{...followedArtists};
    if (name == null) {
      next.remove(key);
    } else {
      next[key] = name;
    }
    await _box.put(_artistFollows, next);
    notifyListeners();
  }


  // Rule IDs are global library preferences, independent of the current theme.
  // Store descriptions only. The view resolves current track membership.
  static const _smartRulesKey = 'smart_playlist_rules_v1';

  Map<String, List<String>> get smartPlaylistRules {
    final raw = _initialized ? _box.get(_smartRulesKey) : null;
    final result = <String, List<String>>{};
    if (raw is Map) {
      for (final entry in raw.entries) {
        final name = entry.key;
        final values = entry.value;
        if (name is String && name.trim().isNotEmpty && values is List &&
            values.every((v) => v is String)) {
          result[name] = List<String>.from(values);
        }
      }
    }
    return result;
  }

  Future<bool> changeSmartPlaylist({
    required String? original,
    required String? name,
    required List<String> rules,
  }) async {
    if (!_initialized || (original == null && name == null)) return false;
    final raw = _box.get(_smartRulesKey);
    if (raw != null && raw is! Map) return false;
    final next = <dynamic, dynamic>{if (raw is Map) ...raw};
    // Reject stale edits from an open sheet, including deletes.
    if (original != null) {
      final prior = next[original];
      if (prior is! List || !listEquals<dynamic>(prior, rules)) return false;
      next.remove(original);
    }
    if (name != null) {
      final key = name.trim();
      if (key.isEmpty || rules.isEmpty ||
          next.keys.whereType<String>().any((v) =>
              v.trim().toLowerCase() == key.toLowerCase())) return false;
      next[key] = List<String>.of(rules);
    }
    await _box.put(_smartRulesKey, next);
    notifyListeners();
    return true;
  }


  bool get privateListening =>
      _initialized && _box.get('private_listening_v1') == true;

  Future<void> setPrivateListening(bool enabled) async {
    await _box.put('private_listening_v1', enabled);
    notifyListeners();
  }

  bool get recSourceEnabled => !privateListening && recProviderId != recSourceOff;

  /// Autoplay is effectively on: its own switch, and a source to ask.
  bool get autoplayActive => autoplaySimilar && recSourceEnabled;
  Future<void> setRecProviderId(String value) async {
    await _box.put(_keyRecProvider, value);
    notifyListeners();
  }

  /// Autoplay / radio source: `'auto'` (follow home source / fallback) or a
  /// specific `RecommendationProvider.id`.
  static const String autoplayAuto = 'auto';

  String get autoplayProviderId =>
      (_box.get(_keyAutoplayProvider, defaultValue: autoplayAuto) as String?) ??
      autoplayAuto;

  Future<void> setAutoplayProviderId(String value) async {
    await _box.put(_keyAutoplayProvider, value);
    notifyListeners();
  }

  /// Primary method used when resolving tracks on an addon:
  /// `'isrc'` (prioritize `/resolve-isrc` when supported) or `'title_artist'`.
  static const String resolveMethodIsrc = 'isrc';
  static const String resolveMethodTitleArtist = 'title_artist';

  String get primaryResolveMethod =>
      (_box.get(_keyResolveMethod, defaultValue: resolveMethodIsrc)
          as String?) ??
      resolveMethodIsrc;

  bool get preferIsrcResolving => primaryResolveMethod == resolveMethodIsrc;

  Future<void> setPrimaryResolveMethod(String value) async {
    await _box.put(_keyResolveMethod, value);
    notifyListeners();
  }

  /// Show the active addon's own catalog (tracks, albums, playlists) on the
  /// home screen. Off means the addon isn't asked for a catalog at all.
  bool get useAddonCatalogRecommendations =>
      _box.get(_keyUseAddonCatalogRecs, defaultValue: true);
  Future<void> setUseAddonCatalogRecommendations(bool value) async {
    await _box.put(_keyUseAddonCatalogRecs, value);
    notifyListeners();
  }

  /// When the queue runs out, fill it with songs similar to the one playing.
  /// This sends the song's title and artist to Last.fm, so it has a toggle.
  bool get autoplaySimilar => _box.get(_keyAutoplaySimilar, defaultValue: true);
  Future<void> setAutoplaySimilar(bool value) async {
    await _box.put(_keyAutoplaySimilar, value);
    notifyListeners();
  }

  bool get enablePrefetch => _box.get(_keyEnablePrefetch, defaultValue: true);
  Future<void> setEnablePrefetch(bool value) async {
    await _box.put(_keyEnablePrefetch, value);
    notifyListeners();
  }

  int get prefetchDuration => _box.get(_keyPrefetchDuration, defaultValue: 30);
  Future<void> setPrefetchDuration(int seconds) async {
    await _box.put(_keyPrefetchDuration, seconds);
    notifyListeners();
  }

  int get crossfadeDuration => _box.get(_keyCrossfadeDuration, defaultValue: 0);
  Future<void> setCrossfadeDuration(int seconds) async {
    await _box.put(_keyCrossfadeDuration, seconds);
    notifyListeners();
  }

  bool get gaplessPlayback =>
      (_box.get(_keyGaplessPlayback, defaultValue: true) as bool?) ?? true;
  Future<void> setGaplessPlayback(bool value) async {
    await _box.put(_keyGaplessPlayback, value);
    notifyListeners();
  }

  bool get smartCrossfade =>
      (_box.get(_keySmartCrossfade, defaultValue: false) as bool?) ?? false;
  Future<void> setSmartCrossfade(bool value) async {
    await _box.put(_keySmartCrossfade, value);
    notifyListeners();
  }

  bool get lyricsDualScript =>
      (_box.get(_keyLyricsDualScript, defaultValue: false) as bool?) ?? false;
  Future<void> setLyricsDualScript(bool value) async {
    await _box.put(_keyLyricsDualScript, value);
    notifyListeners();
  }

  // --- Font Family, Custom Fonts & Relative Size ---

  static List<({String label, String? family})> get builtInFonts => [
        (label: 'System Default', family: null),
        (
          label: 'Sans Serif',
          family: PlatformHelper.isWindows ? 'Segoe UI' : 'sans-serif'
        ),
        (
          label: 'Serif',
          family: PlatformHelper.isWindows ? 'Georgia' : 'serif'
        ),
        (
          label: 'Monospace',
          family: PlatformHelper.isWindows ? 'Consolas' : 'monospace'
        ),
        (label: 'IBM Plex Sans Arabic · عربي', family: 'PlexArabic'),
        (label: 'Noto Naskh Arabic · نسخ', family: 'NotoNaskhArabic'),
        (label: 'Manrope', family: 'Manrope'),
        (label: 'Fraunces', family: 'Fraunces'),
      ];

  String? get fontFamily {
    final raw = _box.get(_keyFontFamily) as String?;
    if (raw == null || raw.trim().isEmpty) return null;
    return raw;
  }

  Future<void> setFontFamily(String? family) async {
    if (family == null || family.trim().isEmpty) {
      await _box.delete(_keyFontFamily);
    } else {
      await _box.put(_keyFontFamily, family.trim());
    }
    notifyListeners();
  }

  double get fontScale =>
      ((_box.get(_keyFontScale, defaultValue: 1.0) as num?)?.toDouble() ?? 1.0)
          .clamp(0.80, 1.40);

  Future<void> setFontScale(double scale) async {
    await _box.put(_keyFontScale, scale.clamp(0.80, 1.40));
    notifyListeners();
  }

  List<CustomFontEntry> get customFonts {
    final raw = _box.get(_keyCustomFonts);
    if (raw is! List) return const [];
    return raw
        .whereType<Map>()
        .map((m) => CustomFontEntry.fromJson(Map<String, dynamic>.from(m)))
        .where((e) => e.family.isNotEmpty)
        .toList(growable: false);
  }

  Future<void> _loadSavedCustomFonts() async {
    for (final font in customFonts) {
      if (font.path.isNotEmpty) {
        await loadCustomFontFromPath(font.family, font.path);
      }
    }
  }

  /// Persists and registers a custom `.ttf`/`.otf` font and activates it.
  /// Returns the created entry, or null if loading/persisting failed.
  Future<CustomFontEntry?> importCustomFont({
    required String fileName,
    String? sourcePath,
    Uint8List? bytes,
  }) async {
    final displayName = _prettyFontName(fileName);
    final family = 'CustomFont_${DateTime.now().millisecondsSinceEpoch}';
    final persistedPath = await persistAndLoadCustomFont(
      family: family,
      fileName: fileName,
      sourcePath: sourcePath,
      bytes: bytes,
    );
    if (persistedPath == null) return null;

    final entry = CustomFontEntry(
      name: displayName,
      family: family,
      path: persistedPath,
    );
    final updated = [...customFonts, entry];
    await _box.put(
      _keyCustomFonts,
      updated.map((e) => e.toJson()).toList(growable: false),
    );
    await _box.put(_keyFontFamily, family);
    notifyListeners();
    return entry;
  }

  Future<void> removeCustomFont(String family) async {
    final existing = customFonts;
    final target = existing.where((e) => e.family == family).toList();
    for (final entry in target) {
      await deleteCustomFontFile(entry.path);
    }
    final remaining = existing.where((e) => e.family != family).toList();
    await _box.put(
      _keyCustomFonts,
      remaining.map((e) => e.toJson()).toList(growable: false),
    );
    if (fontFamily == family) {
      await _box.delete(_keyFontFamily);
    }
    notifyListeners();
  }

  static String _prettyFontName(String fileName) {
    final stripped =
        fileName.replaceAll(RegExp(r'\.(ttf|otf)$', caseSensitive: false), '');
    final spaced = stripped.replaceAll(RegExp(r'[_-]+'), ' ').trim();
    return spaced.isEmpty ? 'Custom Font' : spaced;
  }

  // ========== AUDIO ENGINE: BIT-PERFECT & EQUALIZER ==========

  static const List<double> equalizerFrequencies = [
    31,
    62,
    125,
    250,
    500,
    1000,
    2000,
    4000,
    8000,
    16000,
  ];

  static const Map<String, List<double>> equalizerPresets = {
    'Flat': [0, 0, 0, 0, 0, 0, 0, 0, 0, 0],
    'Bass Boost': [6, 5, 4, 2, 0, 0, 0, 0, 0, 0],
    'Treble Boost': [0, 0, 0, 0, 0, 1, 2, 4, 5, 6],
    'Vocal': [-2, -1, 0, 2, 4, 4, 3, 1, 0, -1],
    'Rock': [4, 3, 1, -1, -2, 0, 2, 3, 4, 4],
    'Pop': [-1, 1, 3, 4, 3, 0, -1, -1, 1, 2],
    'Electronic': [5, 4, 2, 0, -2, 1, 0, 2, 4, 5],
    'Jazz': [3, 2, 1, 2, -1, -1, 0, 1, 2, 3],
    'Classical': [4, 3, 2, 1, -1, -1, 0, 2, 3, 4],
  };

  bool get bitPerfectMode =>
      (_box.get(_keyBitPerfectMode, defaultValue: false) as bool?) ?? false;

  Future<void> setBitPerfectMode(bool value) async {
    await _box.put(_keyBitPerfectMode, value);
    notifyListeners();
  }

  bool get hrirEnabled =>
      (_box.get(_keyHrirEnabled, defaultValue: false) as bool?) ?? false;

  Future<void> setHrirEnabled(bool value) async {
    await _box.put(_keyHrirEnabled, value);
    notifyListeners();
  }

  bool get hrirSpatialOnly =>
      (_box.get(_keyHrirSpatialOnly, defaultValue: false) as bool?) ?? false;

  Future<void> setHrirSpatialOnly(bool value) async {
    await _box.put(_keyHrirSpatialOnly, value);
    notifyListeners();
  }

  String? get hrirPath => _box.get(_keyHrirPath) as String?;
  String? get hrirName => _box.get(_keyHrirName) as String?;
  int get hrirChannels =>
      (_box.get(_keyHrirChannels, defaultValue: 14) as int?) ?? 14;
  int get hrirSampleRate =>
      (_box.get(_keyHrirSampleRate, defaultValue: 48000) as int?) ?? 48000;
  double get hrirGainDb =>
      (_box.get(_keyHrirGainDb, defaultValue: 5.0) as num?)?.toDouble() ?? 5.0;

  Future<void> setHrirGainDb(double value) async {
    await _box.put(_keyHrirGainDb, value.clamp(0.0, 15.0));
    notifyListeners();
  }

  bool get hrirSpatialAutoLoudnorm =>
      (_box.get(_keyHrirSpatialAutoLoudnorm, defaultValue: true) as bool?) ??
      true;

  Future<void> setHrirSpatialAutoLoudnorm(bool value) async {
    await _box.put(_keyHrirSpatialAutoLoudnorm, value);
    notifyListeners();
  }

  double get hrirSpatialBoostDb =>
      (_box.get(_keyHrirSpatialBoostDb, defaultValue: 4.0) as num?)
          ?.toDouble() ??
      4.0;

  Future<void> setHrirSpatialBoostDb(double value) async {
    await _box.put(_keyHrirSpatialBoostDb, value.clamp(0.0, 12.0));
    notifyListeners();
  }

  double get hrirWidth =>
      (_box.get(_keyHrirWidth, defaultValue: 1.25) as num?)?.toDouble() ?? 1.25;

  Future<void> setHrirWidth(double value) async {
    await _box.put(_keyHrirWidth, value.clamp(1.0, 2.0));
    notifyListeners();
  }

  double get hrirCrossfeed =>
      (_box.get(_keyHrirCrossfeed, defaultValue: 0.0) as num?)?.toDouble() ??
      0.0;

  Future<void> setHrirCrossfeed(double value) async {
    await _box.put(_keyHrirCrossfeed, value.clamp(0.0, 0.7));
    notifyListeners();
  }

  Future<void> setHrirProfile({
    required String path,
    required String name,
    required int channels,
    required int sampleRate,
  }) async {
    await _box.put(_keyHrirPath, path);
    await _box.put(_keyHrirName, name);
    await _box.put(_keyHrirChannels, channels);
    await _box.put(_keyHrirSampleRate, sampleRate);
    notifyListeners();
  }

  Future<void> clearHrirProfile() async {
    await _box.put(_keyHrirEnabled, false);
    await _box.delete(_keyHrirPath);
    await _box.delete(_keyHrirName);
    await _box.delete(_keyHrirChannels);
    await _box.delete(_keyHrirSampleRate);
    notifyListeners();
  }

  String get audioDriver =>
      (_box.get(_keyAudioDriver, defaultValue: 'auto') as String?) ?? 'auto';

  Future<void> setAudioDriver(String driver) async {
    await _box.put(_keyAudioDriver, driver);
    notifyListeners();
  }

  bool get equalizerEnabled =>
      (_box.get(_keyEqualizerEnabled, defaultValue: false) as bool?) ?? false;

  Future<void> setEqualizerEnabled(bool value) async {
    await _box.put(_keyEqualizerEnabled, value);
    notifyListeners();
  }

  String get equalizerPreset =>
      (_box.get(_keyEqualizerPreset, defaultValue: 'Flat') as String?) ??
      'Flat';

  List<double> get equalizerBands {
    final raw = _box.get(_keyEqualizerBands);
    if (raw is List && raw.length == equalizerFrequencies.length) {
      return raw.map((e) => (e as num).toDouble().clamp(-12.0, 12.0)).toList();
    }
    return List<double>.filled(equalizerFrequencies.length, 0.0);
  }

  Future<void> setEqualizerBands(List<double> bands,
      {String preset = 'Custom'}) async {
    final clamped = bands
        .take(equalizerFrequencies.length)
        .map((e) => e.clamp(-12.0, 12.0))
        .toList();
    while (clamped.length < equalizerFrequencies.length) {
      clamped.add(0.0);
    }
    await _box.put(_keyEqualizerBands, clamped);
    await _box.put(_keyEqualizerPreset, preset);
    notifyListeners();
  }

  Future<void> applyEqualizerPreset(String presetName) async {
    final values = equalizerPresets[presetName];
    if (values == null) return;
    await setEqualizerBands(values, preset: presetName);
  }

  // ========== PODCAST SKIP INTERVALS ==========

  int get podcastForwardSeconds =>
      (_box.get(_keyPodcastForwardSeconds, defaultValue: 30) as num?)
          ?.toInt()
          .clamp(5, 120) ??
      30;

  Future<void> setPodcastForwardSeconds(int seconds) async {
    await _box.put(_keyPodcastForwardSeconds, seconds.clamp(5, 120));
    notifyListeners();
  }

  int get podcastBackwardSeconds =>
      (_box.get(_keyPodcastBackwardSeconds, defaultValue: 10) as num?)
          ?.toInt()
          .clamp(5, 120) ??
      10;

  Future<void> setPodcastBackwardSeconds(int seconds) async {
    await _box.put(_keyPodcastBackwardSeconds, seconds.clamp(5, 120));
    notifyListeners();
  }

  String? get skippedUpdateVersion =>
      _box.get(_keySkippedUpdateVersion) as String?;

  Future<void> setSkippedUpdateVersion(String? version) async {
    if (version == null || version.isEmpty) {
      await _box.delete(_keySkippedUpdateVersion);
    } else {
      await _box.put(_keySkippedUpdateVersion, version);
    }
    notifyListeners();
  }

  bool get enableDiagnosticLogging =>
      (_box.get(_keyDiagnosticLogging, defaultValue: false) as bool?) ?? false;

  Future<void> setEnableDiagnosticLogging(bool value) async {
    await _box.put(_keyDiagnosticLogging, value);
    notifyListeners();
  }

  bool get discordRpcEnabled =>
      (_box.get(_keyDiscordRpcEnabled, defaultValue: true) as bool?) ?? true;

  Future<void> setDiscordRpcEnabled(bool value) async {
    await _box.put(_keyDiscordRpcEnabled, value);
    notifyListeners();
  }

  bool get discordShowAddonName =>
      (_box.get(_keyDiscordShowAddonName, defaultValue: true) as bool?) ?? true;

  Future<void> setDiscordShowAddonName(bool value) async {
    await _box.put(_keyDiscordShowAddonName, value);
    notifyListeners();
  }

  /// 'bar' (start + end), 'elapsed' (basic start timer), or 'off'.
  String get discordTimerMode =>
      (_box.get(_keyDiscordTimerMode, defaultValue: 'bar') as String?) ?? 'bar';

  Future<void> setDiscordTimerMode(String value) async {
    await _box.put(_keyDiscordTimerMode, value);
    notifyListeners();
  }

  bool get discordShowAlbum =>
      (_box.get(_keyDiscordShowAlbum, defaultValue: true) as bool?) ?? true;

  Future<void> setDiscordShowAlbum(bool value) async {
    await _box.put(_keyDiscordShowAlbum, value);
    notifyListeners();
  }

  bool get discordShowCoverArt =>
      (_box.get(_keyDiscordShowCoverArt, defaultValue: true) as bool?) ?? true;

  Future<void> setDiscordShowCoverArt(bool value) async {
    await _box.put(_keyDiscordShowCoverArt, value);
    notifyListeners();
  }

  bool get discordShowPauseState =>
      (_box.get(_keyDiscordShowPauseState, defaultValue: true) as bool?) ??
      true;

  Future<void> setDiscordShowPauseState(bool value) async {
    await _box.put(_keyDiscordShowPauseState, value);
    notifyListeners();
  }

  bool get discordClearOnPause =>
      (_box.get(_keyDiscordClearOnPause, defaultValue: false) as bool?) ??
      false;

  Future<void> setDiscordClearOnPause(bool value) async {
    await _box.put(_keyDiscordClearOnPause, value);
    notifyListeners();
  }

  bool get discordShowButtons =>
      (_box.get(_keyDiscordShowButtons, defaultValue: true) as bool?) ?? true;

  Future<void> setDiscordShowButtons(bool value) async {
    await _box.put(_keyDiscordShowButtons, value);
    notifyListeners();
  }

  bool get discordTitleArtistOnly =>
      !discordShowAlbum &&
      !discordShowCoverArt &&
      discordTimerMode == 'off' &&
      !discordShowPauseState &&
      !discordShowButtons;

  // ========== Addon Catalog Shelves (Order & Visibility) ==========

  static const List<String> defaultAddonCatalogShelfOrder = [
    'tracks',
    'albums',
    'playlists',
  ];

  List<String> get addonCatalogShelfOrder {
    final raw = _box.get('addon_catalog_shelf_order');
    if (raw is List) {
      final list = raw
          .map((e) => e.toString())
          .where((e) => defaultAddonCatalogShelfOrder.contains(e))
          .toList();
      for (final d in defaultAddonCatalogShelfOrder) {
        if (!list.contains(d)) list.add(d);
      }
      if (list.isNotEmpty) return list;
    }
    return List<String>.from(defaultAddonCatalogShelfOrder);
  }

  Future<void> setAddonCatalogShelfOrder(List<String> order) async {
    await _box.put('addon_catalog_shelf_order', order);
    notifyListeners();
  }

  List<String> get disabledAddonCatalogShelves {
    final raw = _box.get('disabled_addon_catalog_shelves');
    if (raw is List) {
      return raw.map((e) => e.toString()).toList();
    }
    return const [];
  }

  bool isAddonCatalogShelfEnabled(String key) =>
      !disabledAddonCatalogShelves.contains(key);

  Future<void> setAddonCatalogShelfEnabled(String key, bool enabled) async {
    final list = List<String>.from(disabledAddonCatalogShelves);
    if (enabled) {
      list.remove(key);
    } else if (!list.contains(key)) {
      list.add(key);
    }
    await _box.put('disabled_addon_catalog_shelves', list);
    notifyListeners();
  }

  Future<void> setDiscordTitleArtistOnly(bool onlyTitleArtist) async {
    await _box.put(_keyDiscordShowAlbum, !onlyTitleArtist);
    await _box.put(_keyDiscordShowCoverArt, !onlyTitleArtist);
    await _box.put(_keyDiscordTimerMode, onlyTitleArtist ? 'off' : 'bar');
    await _box.put(_keyDiscordShowPauseState, !onlyTitleArtist);
    await _box.put(_keyDiscordShowButtons, !onlyTitleArtist);
    notifyListeners();
  }

  bool get closeToTray =>
      (_box.get(_keyCloseToTray, defaultValue: false) as bool?) ?? false;

  Future<void> setCloseToTray(bool value) async {
    await _box.put(_keyCloseToTray, value);
    notifyListeners();
  }

  String get localeCode =>
      (_box.get(_keyLocaleCode, defaultValue: 'en') as String?) ?? 'en';

  Future<void> setLocaleCode(String code) async {
    await _box.put(_keyLocaleCode, code);
    notifyListeners();
  }

  static const String _keyLibrarySectionOrder = 'librarySectionOrder';
  static const List<String> defaultLibrarySectionOrder = [
    'favourites',
    'playlists',
    'albums',
    'downloads',
    'local_folders',
    'cloud',
    'cache',
  ];

  List<String> get librarySectionOrder {
    final raw = _box.get(_keyLibrarySectionOrder);
    if (raw is List) {
      return raw.map((e) => e.toString()).toList();
    }
    return List<String>.from(defaultLibrarySectionOrder);
  }

  Future<void> setLibrarySectionOrder(List<String> order) async {
    await _box.put(_keyLibrarySectionOrder, order);
    notifyListeners();
  }

  double get playerVolume {
    final raw = _box.get(_keyPlayerVolume);
    if (raw is num) return raw.toDouble().clamp(0.0, 1.0);
    return (PlatformHelper.isAndroid || PlatformHelper.isIOS) ? 1.0 : 0.8;
  }

  Future<void> setPlayerVolume(double volume) async {
    await _box.put(_keyPlayerVolume, volume.clamp(0.0, 1.0));
  }
}

class CustomFontEntry {
  final String name;
  final String family;
  final String path;

  const CustomFontEntry({
    required this.name,
    required this.family,
    required this.path,
  });

  Map<String, dynamic> toJson() => {
        'name': name,
        'family': family,
        'path': path,
      };

  factory CustomFontEntry.fromJson(Map<String, dynamic> json) =>
      CustomFontEntry(
        name: (json['name'] as String?) ?? 'Custom Font',
        family: (json['family'] as String?) ?? '',
        path: (json['path'] as String?) ?? '',
      );
}
