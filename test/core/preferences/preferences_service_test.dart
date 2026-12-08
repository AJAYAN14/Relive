import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:relive/core/l10n/app_language.dart';
import 'package:relive/core/model/app_stats.dart';
import 'package:relive/core/model/compression_resume_state.dart';
import 'package:relive/core/model/smart_album_definition.dart';
import 'package:relive/core/preferences/preferences_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('PreferencesService', () {
    test('returns expected defaults and reads platform locale', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final prefs = await SharedPreferences.getInstance();
      final service = PreferencesService(
        prefs,
        platformLocale: const Locale('zh', 'CN'),
      );

      expect(service.stats, equals(const AppStats()));
      expect(service.language, equals(AppLanguage.simplifiedChinese));
      expect(service.batchSize, equals(16));
      expect(service.muteVideos, isTrue);
      expect(service.isSoundEffectsEnabled, isTrue);
      expect(service.isHapticsEnabled, isTrue);
      expect(service.isDarkThemeEnabled, isFalse);
      expect(service.queueOrder, equals('random'));
      expect(service.filterFolder, equals('All'));
      expect(service.imageCompressThresholdMb, equals(3));
    });

    test('persists values and notifies on theme/language/stats updates',
        () async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final prefs = await SharedPreferences.getInstance();
      final service = PreferencesService(
        prefs,
        platformLocale: const Locale('en'),
      );

      var notifications = 0;
      service.addListener(() => notifications++);

      await service.setLanguage(AppLanguage.simplifiedChinese);
      await service.setDarkThemeEnabled(true);
      await service.setStats(
        const AppStats(processed: 5, trashed: 2, skipped: 3, savedSize: 4096),
      );
      await service.setProcessedIds(<int>{10, 20});
      await service.setSmartAlbums(const <SmartAlbumDefinition>[
        SmartAlbumDefinition(
          id: 'a1',
          name: 'Nature',
          rules: AlbumRules(keywords: <String>['Tree']),
        ),
      ]);
      await service.setVideoCompressResume(
        const CompressionResumeState(queueIds: <int>[1, 2], doneIds: <int>[1]),
      );
      await service.setComments(<int, List<String>>{
        10: <String>['Nice shot'],
      });

      expect(notifications, equals(5));

      await service.batchUpdate(() async {
        await service.setMuteVideos(false);
        await service.setLikedIds(<int>{1, 2});
        await service.setHapticsEnabled(false);
      });
      expect(notifications, equals(6));

      await service.setMuteVideos(false);
      expect(notifications, equals(6));

      final reloaded = PreferencesService(
        prefs,
        platformLocale: const Locale('en'),
      );
      expect(reloaded.language, equals(AppLanguage.simplifiedChinese));
      expect(reloaded.isDarkThemeEnabled, isTrue);
      expect(reloaded.stats.savedSize, equals(4096));
      expect(reloaded.processedIds, equals(<int>{10, 20}));
      expect(reloaded.smartAlbums.single.name, equals('Nature'));
      expect(reloaded.videoCompressResume.doneIds, equals(<int>[1]));
      expect(reloaded.comments[10], equals(<String>['Nice shot']));
    });

    test('falls back safely when stored JSON is corrupted', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        'stats': '{corrupted',
        'processed_ids': 'not-a-list',
        'folder_usage': '[invalid]',
      });
      final prefs = await SharedPreferences.getInstance();
      final service = PreferencesService(
        prefs,
        platformLocale: const Locale('en'),
      );

      expect(service.stats, equals(const AppStats()));
      expect(service.processedIds, isEmpty);
      expect(service.folderUsage, isEmpty);
    });
  });
}
