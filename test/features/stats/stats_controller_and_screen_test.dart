import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:relive/core/media/media_repository.dart';
import 'package:relive/core/model/media_item.dart';
import 'package:relive/core/model/relive_result.dart';
import 'package:relive/core/platform/media_library_channel.dart';
import 'package:relive/core/preferences/preferences_service.dart';
import 'package:relive/core/theme/app_theme.dart';
import 'package:relive/features/stats/model/stats_models.dart';
import 'package:relive/features/stats/stats_controller.dart';
import 'package:relive/features/stats/stats_screen.dart';
import 'package:relive/l10n/app_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeMediaLibraryPlatform implements MediaLibraryPlatformService {
  _FakeMediaLibraryPlatform(this.items);

  final List<MediaItem> items;

  @override
  Future<ReliveResult<bool>> deleteMedia({
    required List<Uri> uris,
    bool moveToTrash = true,
  }) async =>
      const ReliveSuccess<bool>(true);

  @override
  Future<ReliveResult<String?>> extractMotionPhotoVideo(MediaItem item) async =>
      const ReliveSuccess<String?>(null);

  @override
  Future<ReliveResult<List<MediaItem>>> fetchAllMedia() async =>
      ReliveSuccess<List<MediaItem>>(items);

  @override
  Future<ReliveResult<MediaItem>> loadExif(MediaItem item) async =>
      ReliveSuccess<MediaItem>(item);

  @override
  Future<ReliveResult<Uint8List?>> loadThumbnail({
    required int mediaId,
    required Uri uri,
    required int width,
    required int height,
    bool isVideo = false,
  }) async =>
      const ReliveSuccess<Uint8List?>(null);

  @override
  Future<ReliveResult<int?>> loadVideoDurationMs(Uri uri) async =>
      const ReliveSuccess<int?>(null);

  @override
  Future<ReliveResult<bool>> moveMedia({
    required List<MediaItem> items,
    required String destinationFolder,
  }) async =>
      const ReliveSuccess<bool>(true);

  @override
  Future<ReliveResult<void>> shareMedia(MediaItem item) async =>
      const ReliveSuccess<void>(null);

  @override
  Future<ReliveResult<String?>> resolvePlayableVideoUri(Uri uri) async =>
      ReliveSuccess<String?>(uri.toString());
}

MediaItem _item({
  required int id,
  required DateTime date,
  String type = 'photo',
  String bucket = 'Camera',
  int durationMs = 0,
}) {
  return MediaItem(
    id: id,
    uri: Uri.parse('content://media/$id'),
    type: type,
    dateAdded: date.millisecondsSinceEpoch ~/ 1000,
    size: 1024,
    width: 1080,
    height: 1920,
    mimeType: type == 'video' ? 'video/mp4' : 'image/jpeg',
    path: null,
    bucketName: bucket,
    duration: durationMs,
  );
}

void main() {
  test('computeShootingStats aggregates counts, screenshots, locations and heatmap',
      () {
    final items = <MediaItem>[
      _item(id: 1, date: DateTime(2026, 3, 15, 10)),
      _item(id: 2, date: DateTime(2026, 3, 15, 12), bucket: 'Screenshots'),
      _item(
        id: 3,
        date: DateTime(2026, 3, 16, 8),
        type: 'video',
        bucket: 'Trips',
        durationMs: 90 * 60000,
      ),
      _item(id: 4, date: DateTime(2025, 12, 1, 9)),
    ];

    final stats = computeShootingStats(
      items: items,
      likedIds: <int>{1, 3},
      period: StatsPeriod.year,
      targetYear: 2026,
      targetMonth: 3,
    );

    expect(stats.photoCount, equals(2));
    expect(stats.cameraPhotoCount, equals(1));
    expect(stats.screenshotCount, equals(1));
    expect(stats.videoCount, equals(1));
    expect(stats.totalCount, equals(3));
    expect(stats.totalDurationMins, equals(90));
    expect(stats.likedCount, equals(2));
    expect(stats.locationCount, equals(3));
    expect(stats.mostActiveDate, equals('03-15'));
    expect(stats.mostActiveCount, equals(2));
    expect(stats.heatmapData['2026-03-15'], equals(2));
    expect(stats.movieComparison?.type, equals(MovieComparisonType.tvSeries));
    expect(stats.movieComparison?.ratioText, equals('2.0'));
  });

  test('StatsController switches period and navigates across months safely',
      () async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final prefs = await SharedPreferences.getInstance();
    final preferences = PreferencesService(
      prefs,
      platformLocale: const Locale('en'),
    );
    final repo = MediaRepository(
      _FakeMediaLibraryPlatform(<MediaItem>[
        _item(id: 1, date: DateTime(2026, 1, 20)),
        _item(id: 2, date: DateTime(2025, 12, 25)),
      ]),
    );

    final controller = StatsController(
      mediaRepository: repo,
      preferences: preferences,
      nowProvider: () => DateTime(2026, 1, 25),
    );
    await Future<void>.delayed(const Duration(milliseconds: 50));

    expect(controller.state.targetYear, equals(2026));
    expect(controller.state.targetMonth, equals(1));
    expect(controller.state.canGoNext, isFalse);
    expect(controller.state.stats.totalCount, equals(1));

    await controller.selectPeriod(StatsPeriod.month);
    await controller.navigatePrevious();
    await Future<void>.delayed(const Duration(milliseconds: 50));

    expect(controller.state.targetYear, equals(2025));
    expect(controller.state.targetMonth, equals(12));
    expect(controller.state.canGoNext, isTrue);
    expect(controller.state.stats.totalCount, equals(1));

    await controller.navigateNext();
    await Future<void>.delayed(const Duration(milliseconds: 50));
    expect(controller.state.targetYear, equals(2026));
    expect(controller.state.targetMonth, equals(1));
    expect(controller.state.canGoNext, isFalse);

    controller.dispose();
  });

  testWidgets('StatsScreen renders summary banner, 2x2 grid and heatmap',
      (tester) async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final prefs = await SharedPreferences.getInstance();
    final preferences = PreferencesService(
      prefs,
      platformLocale: const Locale('en'),
    );
    final repo = MediaRepository(
      _FakeMediaLibraryPlatform(<MediaItem>[
        _item(id: 1, date: DateTime(2026, 5, 10)),
        _item(
          id: 2,
          date: DateTime(2026, 5, 10),
          type: 'video',
          durationMs: 30000,
        ),
      ]),
    );
    final controller = StatsController(
      mediaRepository: repo,
      preferences: preferences,
      nowProvider: () => DateTime(2026, 5, 15),
    );
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 80)));

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        locale: const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: StatsScreen(controller: controller),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Shooting Stats'), findsOneWidget);
    expect(find.text('2026: 2 items'), findsOneWidget);
    expect(find.text('< 1 min'), findsOneWidget);
    expect(find.text('Activity Heatmap'), findsOneWidget);

    await tester.tap(find.text('Month'));
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 80)));
    await tester.pumpAndSettle();
    expect(find.text('May 2026: 2 items'), findsOneWidget);

    controller.dispose();
  });
}
