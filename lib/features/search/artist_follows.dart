import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/models/addon_models.dart';
import '../../core/services/addon_service.dart';
import '../../core/services/settings_service.dart';
import '../shared/addon_detail_screen.dart';
import '../shared/continuity/player_surface.dart';

String _artistKey(AddonArtist artist) => jsonEncode([artist.addonId, artist.id]);

List<AddonArtist> _read(Map<String, String> values) {
  final artists = <AddonArtist>[];
  for (final entry in values.entries) {
    try {
      final parts = jsonDecode(entry.key);
      if (parts is! List || parts.length != 2 ||
          parts.any((v) => v is! String || v.trim().isEmpty)) continue;
      artists.add(AddonArtist(
        id: parts[1] as String,
        addonId: parts[0] as String,
        name: entry.value,
      ));
    } on FormatException {
      // Keep unfamiliar backup entries intact.
      continue;
    }
  }
  return artists.reversed.toList();
}

class ArtistFollowButton extends StatelessWidget {
  const ArtistFollowButton({super.key, required this.artist});
  final AddonArtist artist;

  @override
  Widget build(BuildContext context) {
    if (artist.id.trim().isEmpty || artist.addonId.trim().isEmpty ||
        artist.name.trim().isEmpty) return const SizedBox.shrink();
    final key = _artistKey(artist);
    final saved = context.select<SettingsService, bool>(
        (s) => s.followedArtists.containsKey(key));
    final ar = Localizations.localeOf(context).languageCode == 'ar';
    final colors = Theme.of(context).colorScheme;
    final label = saved
        ? (ar ? 'إلغاء متابعة' : 'Unfollow')
        : (ar ? 'متابعة على الجهاز' : 'Follow on this device');
    return Semantics(
      toggled: saved,
      child: IconButton(
        tooltip: '$label ${artist.name}',
        icon: CircleAvatar(
          radius: 16,
          backgroundColor: saved ? colors.primary : colors.surface,
          foregroundColor: saved ? colors.onPrimary : colors.onSurface,
          child: Icon(saved ? Icons.check_rounded : Icons.person_add_alt_1, size: 18),
        ),
        onPressed: () async {
          final messenger = ScaffoldMessenger.of(context);
          try {
            await context.read<SettingsService>()
                .setFollowedArtist(key, saved ? null : artist.name);
          } catch (_) {
            if (messenger.mounted) {
              messenger.showSnackBar(SnackBar(content: Text(
                  ar ? 'تعذّر حفظ التغيير' : 'Could not save the change')));
            }
          }
        },
      ),
    );
  }
}

class FollowedArtistsPage extends StatelessWidget {
  const FollowedArtistsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final ar = Localizations.localeOf(context).languageCode == 'ar';
    final artists = _read(context.watch<SettingsService>().followedArtists);
    final providers = context.watch<AddonService>();
    final enabled = {
      for (final source in providers.installedAddons)
        if (providers.isAddonEnabled(source.id)) source.id: source.name,
    };
    return Scaffold(
      appBar: AppBar(title: Text(ar ? 'الفنانون المتابَعون' : 'Followed artists')),
      bottomNavigationBar: persistentPlayerBar,
      body: SafeArea(
        child: artists.isEmpty
            ? Center(child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(ar
                    ? 'اضغط على زر المتابعة في نتائج الفنانين لحفظهم على هذا الجهاز.'
                    : 'Use the follow button on an artist in search results to save them on this device.',
                    textAlign: TextAlign.center),
              ))
            : ListView.builder(
                itemCount: artists.length,
                itemBuilder: (context, i) {
                  final artist = artists[i];
                  final source = enabled[artist.addonId];
                  return ListTile(
                    key: ValueKey(_artistKey(artist)),
                    leading: const CircleAvatar(child: Icon(Icons.person_outline)),
                    title: Text(artist.name),
                    subtitle: Text(source ?? (ar ? 'المصدر غير متاح' : 'Source unavailable')),
                    trailing: ArtistFollowButton(artist: artist),
                    onTap: source == null ? null : () {
                      if (!providers.isAddonEnabled(artist.addonId)) return;
                      Navigator.of(context).push(MaterialPageRoute(
                        builder: (_) => AddonDetailScreen(
                          id: artist.id,
                          type: AddonDetailType.artist,
                          addonId: artist.addonId,
                          initialTitle: artist.name,
                        ),
                      ));
                    },
                  );
                },
              ),
      ),
    );
  }
}
