import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:relive/core/media/file_operation_service.dart';
import 'package:relive/core/media/media_analysis_service.dart';
import 'package:relive/core/media/media_repository.dart';
import 'package:relive/core/model/media_item.dart';
import 'package:relive/core/model/relive_result.dart';
import 'package:relive/core/platform/media_analysis_channel.dart';
import 'package:relive/core/platform/media_library_channel.dart';
import 'package:relive/core/preferences/preferences_service.dart';
import 'package:relive/core/theme/app_theme.dart';
import 'package:relive/core/ui/relive_thumbnail.dart';
import 'package:relive/features/clean/clean_controller.dart';
import 'package:relive/features/clean/clean_screen.dart';
import 'package:relive/features/clean/model/clean_models.dart';
import 'package:relive/l10n/app_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeMediaLibraryPlatform implements MediaLibraryPlatformService {
  _FakeMediaLibraryPlatform(this.items, {this.fetchDelay = Duration.zero});

  final List<MediaItem> items;
  final Duration fetchDelay;
  final List<Uri> deletedUris = <Uri>[];

  @override
  Future<ReliveResult<bool>> deleteMedia({
    required List<Uri> uris,
    bool moveToTrash = true,
  }) async {
    deletedUris.addAll(uris);
    return const ReliveSuccess<bool>(true);
  }

  @override
  Future<ReliveResult<String?>> extractMotionPhotoVideo(MediaItem item) async =>
      const ReliveSuccess<String?>(null);

  @override
  Future<ReliveResult<List<MediaItem>>> fetchAllMedia() async {
    if (fetchDelay > Duration.zero) {
      await Future<void>.delayed(fetchDelay);
    }
    return ReliveSuccess<List<MediaItem>>(items);
  }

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

class _FakeMediaAnalysisPlatform implements MediaAnalysisPlatformService {
  _FakeMediaAnalysisPlatform(this.cache);

  final Map<int, MediaAnalysisResult> cache;
  final StreamController<MediaAnalysisProgressEvent> _controller =
      StreamController<MediaAnalysisProgressEvent>.broadcast();

  @override
  Future<ReliveResult<List<String>>> analyzeImageLabels({
    required Uri uri,
    String languageCode = 'en',
  }) async =>
      const ReliveSuccess<List<String>>(<String>[]);

  @override
  Future<ReliveResult<Map<int, MediaAnalysisResult>>> getAllAnalysis() async =>
      ReliveSuccess<Map<int, MediaAnalysisResult>>(cache);

  @override
  Future<ReliveResult<MediaAnalysisResult?>> getAnalysis(int mediaId) async =>
      ReliveSuccess<MediaAnalysisResult?>(cache[mediaId]);

  @override
  Stream<MediaAnalysisProgressEvent> get progressStream => _controller.stream;

  @override
  Future<ReliveResult<void>> startScan(List<MediaItem> items) async {
    _controller.add(
      const MediaAnalysisProgressEvent(
        isScanning: false,
        progress: 1.0,
        scanRatePerMinute: 0,
      ),
    );
    return const ReliveSuccess<void>(null);
  }

  @override
  Future<ReliveResult<void>> stopScan() async {
    _controller.add(
      const MediaAnalysisProgressEvent(
        isScanning: false,
        progress: 1.0,
        scanRatePerMinute: 0,
      ),
    );
    return const ReliveSuccess<void>(null);
  }

  Future<void> dispose() => _controller.close();
}

MediaItem _photo({
  required int id,
  required int dateAdded,
  int size = 1024 * 1024,
  int width = 1080,
  int height = 1920,
  String displayName = 'IMG.jpg',
  String bucketName = 'Camera',
  bool isLivePhoto = false,
}) {
  return MediaItem(
    id: id,
    uri: Uri.parse('content://media/$id'),
    type: 'photo',
    dateAdded: dateAdded,
    size: size,
    width: width,
    height: height,
    mimeType: 'image/jpeg',
    path: null,
    displayName: displayName,
    bucketName: bucketName,
    isLivePhoto: isLivePhoto,
  );
}

void main() {
  setUp(() {
    ReliveThumbnail.clearMemoryCache();
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  test('computeCleanFindings clusters similar pairs and low quality reasons accurately',
      () {
    final photos = <MediaItem>[
      _photo(id: 1, dateAdded: 1000, isLivePhoto: false),
      _photo(id: 2, dateAdded: 1009, isLivePhoto: true),
      _photo(id: 3, dateAdded: 1010, isLivePhoto: false),
      _photo(id: 4, dateAdded: 2000, size: 10 * 1024),
      _photo(
        id: 5,
        dateAdded: 2010,
        displayName: 'Screenshot_1.png',
        bucketName: 'Screenshots',
      ),
      _photo(id: 6, dateAdded: 2020),
    ];

    final analysisMap = <int, MediaAnalysisResult>{
      1: const MediaAnalysisResult(id: 1, dHash: 0x00FF, blurVariance: 250),
      2: const MediaAnalysisResult(id: 2, dHash: 0x00FF, blurVariance: 250),
      3: const MediaAnalysisResult(id: 3, dHash: 0x00FE, blurVariance: 250),
      5: const MediaAnalysisResult(
        id: 5,
        dHash: 0xFFFF,
        exposureAvg: 10,
        blurVariance: 20,
      ),
      6: const MediaAnalysisResult(
        id: 6,
        dHash: 0x1234,
        solidColorStdDev: 2.0,
      ),
    };

    final findings = computeCleanFindings(
      photos: photos,
      analysisMap: analysisMap,
      ignoredIds: const <int>{},
    );

    expect(findings.similarGroups.length, equals(1));
    expect(
      findings.similarGroups.first.photos.map((p) => p.id).toList(),
      equals(<int>[3, 1]),
    );

    expect(findings.lowQualityItems.length, equals(2));
    expect(findings.lowQualityItems[0].item.id, equals(4));
    expect(
      findings.lowQualityItems[0].reason,
      equals(LowQualityReason.smallFile),
    );
    expect(findings.lowQualityItems[1].item.id, equals(6));
    expect(
      findings.lowQualityItems[1].reason,
      equals(LowQualityReason.solidColor),
    );
  });

  test('CleanController manages decisions, single-step undo, and trash confirmation',
      () async {
    final items = <MediaItem>[
      _photo(id: 10, dateAdded: 1000),
      _photo(id: 11, dateAdded: 1010),
      _photo(id: 12, dateAdded: 2000, size: 2048),
    ];
    final library = _FakeMediaLibraryPlatform(items);
    final repo = MediaRepository(library);
    final analysisPlatform = _FakeMediaAnalysisPlatform(<int, MediaAnalysisResult>{
      10: const MediaAnalysisResult(id: 10, dHash: 0xAA, blurVariance: 200),
      11: const MediaAnalysisResult(id: 11, dHash: 0xAA, blurVariance: 200),
    });
    final analysisService = MediaAnalysisService(analysisPlatform);
    final fileOps = FileOperationService(
      libraryService: library,
      repository: repo,
    );

    final controller = CleanController(
      mediaRepository: repo,
      analysisService: analysisService,
      fileOperationService: fileOps,
    );
    await Future<void>.delayed(const Duration(milliseconds: 80));

    expect(controller.state.similarGroups.length, equals(1));
    expect(controller.state.lowQualityItems.length, equals(1));

    final group = controller.state.similarGroups.first;
    controller.onSimilarDecision(<int>{10}, group);
    expect(controller.state.similarGroups, isEmpty);
    expect(controller.state.pendingTrashIds, equals(<int>{10}));
    expect(controller.state.canUndo, isTrue);

    controller.undoLastAction();
    expect(controller.state.similarGroups.length, equals(1));
    expect(controller.state.pendingTrashIds, isEmpty);
    expect(controller.state.canUndo, isFalse);

    controller.onLowQualitySwipe(
      controller.state.lowQualityItems.first,
      wasDeleted: true,
    );
    expect(controller.state.pendingTrashIds, equals(<int>{12}));
    await controller.executeTrashPending();

    expect(library.deletedUris, equals(<Uri>[Uri.parse('content://media/12')]));
    expect(controller.state.pendingTrashIds, isEmpty);
    expect(repo.findMediaItem(12), isNull);

    controller.dispose();
    analysisService.dispose();
    await analysisPlatform.dispose();
  });

  testWidgets('CleanScreen switches tabs and shows trash confirm dialog',
      (tester) async {
    final items = <MediaItem>[
      _photo(id: 1, dateAdded: 1000),
      _photo(id: 2, dateAdded: 1010),
      _photo(id: 3, dateAdded: 2000, size: 1024),
    ];
    final library = _FakeMediaLibraryPlatform(items);
    final repo = MediaRepository(library);
    final analysisPlatform = _FakeMediaAnalysisPlatform(<int, MediaAnalysisResult>{
      1: const MediaAnalysisResult(id: 1, dHash: 0x0F0F, blurVariance: 200),
      2: const MediaAnalysisResult(id: 2, dHash: 0x0F0F, blurVariance: 200),
    });
    final analysisService = MediaAnalysisService(analysisPlatform);
    final fileOps = FileOperationService(
      libraryService: library,
      repository: repo,
    );

    final controller = CleanController(
      mediaRepository: repo,
      analysisService: analysisService,
      fileOperationService: fileOps,
    );
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 80)),
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        locale: const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: CleanScreen(
          controller: controller,
          onBack: () {},
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Clean'), findsOneWidget);
    expect(find.text('Similar (1)'), findsOneWidget);

    await tester.tap(find.text('Low Quality'));
    await tester.pumpAndSettle();

    expect(find.text('Small File'), findsOneWidget);
    expect(find.text('1 items'), findsOneWidget);

    controller.dispose();
    analysisService.dispose();
    await analysisPlatform.dispose();
  });

  test('CleanController waits for in-flight refresh and syncs pendingTrash with preferences',
      () async {
    final prefs = await PreferencesService.create();
    final items = <MediaItem>[
      _photo(id: 21, dateAdded: 1000, size: 1024),
      _photo(id: 22, dateAdded: 2000, size: 2048),
    ];
    final library = _FakeMediaLibraryPlatform(
      items,
      fetchDelay: const Duration(milliseconds: 40),
    );
    final repo = MediaRepository(library);
    final analysisPlatform = _FakeMediaAnalysisPlatform(<int, MediaAnalysisResult>{});
    final analysisService = MediaAnalysisService(analysisPlatform);
    final fileOps = FileOperationService(
      libraryService: library,
      repository: repo,
    );

    final refreshFuture = repo.refresh();
    final controller = CleanController(
      mediaRepository: repo,
      analysisService: analysisService,
      fileOperationService: fileOps,
      preferences: prefs,
    );
    await refreshFuture;
    await Future<void>.delayed(const Duration(milliseconds: 80));

    expect(controller.state.lowQualityItems.length, equals(2));

    controller.onLowQualitySwipe(
      controller.state.lowQualityItems.first,
      wasDeleted: true,
    );
    await Future<void>.delayed(const Duration(milliseconds: 40));
    expect(prefs.pendingTrashIds, contains(21));
    expect(prefs.stats.trashed, equals(1));

    controller.undoLastAction();
    await Future<void>.delayed(const Duration(milliseconds: 40));
    expect(prefs.pendingTrashIds, isNot(contains(21)));
    expect(prefs.stats.trashed, equals(0));

    await prefs.setPendingTrashIds(<int>{22});
    await Future<void>.delayed(const Duration(milliseconds: 80));
    expect(
      controller.state.lowQualityItems.map((e) => e.item.id).toList(),
      equals(<int>[21]),
    );

    controller.dispose();
    analysisService.dispose();
    await analysisPlatform.dispose();
  });
}
