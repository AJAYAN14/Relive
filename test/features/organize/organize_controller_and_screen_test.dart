import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:relive/app/app_router.dart';
import 'package:relive/core/media/file_operation_service.dart';
import 'package:relive/core/media/media_analysis_service.dart';
import 'package:relive/core/media/media_repository.dart';
import 'package:relive/core/model/media_item.dart';
import 'package:relive/core/model/relive_result.dart';
import 'package:relive/core/model/swipe_direction.dart';
import 'package:relive/core/platform/media_analysis_channel.dart';
import 'package:relive/core/platform/media_library_channel.dart';
import 'package:relive/core/platform/sound_effect_channel.dart';
import 'package:relive/core/preferences/preferences_service.dart';
import 'package:relive/core/theme/app_theme.dart';
import 'package:relive/core/ui/relive_thumbnail.dart';
import 'package:relive/features/organize/model/organize_models.dart';
import 'package:relive/features/organize/organize_controller.dart';
import 'package:relive/features/organize/organize_screen.dart';
import 'package:relive/features/settings/settings_controller.dart';
import 'package:relive/l10n/app_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeMediaLibrary implements MediaLibraryPlatformService {
  _FakeMediaLibrary(this.items);

  List<MediaItem> items;
  final List<Uri> deletedUris = <Uri>[];
  String? movedToFolder;
  bool nextMoveResult = true;

  @override
  Future<ReliveResult<bool>> deleteMedia({
    required List<Uri> uris,
    bool moveToTrash = true,
  }) async {
    deletedUris.addAll(uris);
    items = items.where((e) => !uris.contains(e.uri)).toList(growable: false);
    return const ReliveSuccess<bool>(true);
  }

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
  }) async {
    movedToFolder = destinationFolder;
    if (!nextMoveResult) {
      return const ReliveSuccess<bool>(false);
    }
    final movedIds = items.map((e) => e.id).toSet();
    this.items = this
        .items
        .map(
          (entry) => movedIds.contains(entry.id)
              ? entry.copyWith(bucketName: destinationFolder)
              : entry,
        )
        .toList(growable: false);
    return const ReliveSuccess<bool>(true);
  }

  @override
  Future<ReliveResult<String?>> resolvePlayableVideoUri(Uri uri) async =>
      const ReliveSuccess<String?>(null);

  @override
  Future<ReliveResult<void>> shareMedia(MediaItem item) async =>
      const ReliveSuccess<void>(null);
}

class _FakeMediaAnalysis implements MediaAnalysisPlatformService {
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
      const ReliveSuccess<Map<int, MediaAnalysisResult>>(
        <int, MediaAnalysisResult>{},
      );

  @override
  Future<ReliveResult<MediaAnalysisResult?>> getAnalysis(int mediaId) async =>
      const ReliveSuccess<MediaAnalysisResult?>(null);

  @override
  Stream<MediaAnalysisProgressEvent> get progressStream => _controller.stream;

  @override
  Future<ReliveResult<void>> startScan(List<MediaItem> items) async =>
      const ReliveSuccess<void>(null);

  @override
  Future<ReliveResult<void>> stopScan() async => const ReliveSuccess<void>(null);
}

class _FakeSoundEffectPlatform implements SoundEffectPlatformService {
  final List<ReliveSoundEffect> played = <ReliveSoundEffect>[];

  @override
  Future<void> play(ReliveSoundEffect effect) async {
    played.add(effect);
  }

  @override
  Future<void> release() async {}
}

MediaItem _item(int id, {String bucket = 'Camera', int size = 2048}) {
  return MediaItem(
    id: id,
    uri: Uri.parse('content://media/$id'),
    type: 'photo',
    dateAdded: 1710000000 + id * 100,
    size: size,
    width: 1080,
    height: 1920,
    mimeType: 'image/jpeg',
    displayName: 'IMG_$id.jpg',
    bucketName: bucket,
  );
}

void main() {
  setUp(() {
    ReliveThumbnail.clearMemoryCache();
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  test('handles swipe trash/like/keep, folder move, release kept and delete',
      (
    ) async {
    final prefs = await PreferencesService.create();
    await prefs.setQueueOrder('time');
    final items = <MediaItem>[
      _item(1, bucket: 'Camera', size: 1000),
      _item(2, bucket: 'Travel', size: 2000),
      _item(3, bucket: 'Camera', size: 3000),
      _item(4, bucket: 'Camera', size: 4000),
    ];
    final fakeLibrary = _FakeMediaLibrary(items);
    final repo = MediaRepository(fakeLibrary);
    await repo.refresh();

    final controller = OrganizeController(
      mediaRepository: repo,
      fileOperationService: FileOperationService(
        libraryService: fakeLibrary,
        repository: repo,
      ),
      analysisService: MediaAnalysisService(_FakeMediaAnalysis()),
      preferences: prefs,
      soundEffectPlayer: SoundEffectPlayer(
        platformService: _FakeSoundEffectPlatform(),
        preferences: prefs,
      ),
    );
    addTearDown(controller.dispose);

    expect(controller.state.queue.length, equals(4));

    await controller.handleSwipe(controller.state.queue.first, SwipeDirection.left);
    expect(controller.state.pendingTrashIds, contains(4));
    expect(prefs.stats.trashed, equals(1));
    expect(prefs.stats.savedSize, equals(4000));

    await controller.handleUndo();
    expect(controller.state.pendingTrashIds, isNot(contains(4)));
    expect(prefs.stats.trashed, equals(0));
    expect(controller.state.queue.first.id, equals(4));

    await controller.handleSwipe(controller.state.queue.first, SwipeDirection.left);
    await controller.handleSwipe(controller.state.queue.first, SwipeDirection.right);
    await controller.handleSwipe(controller.state.queue.first, SwipeDirection.up);
    expect(controller.state.likedIds, contains(3));
    expect(prefs.stats.skipped, equals(1));

    final movedOk = await controller.moveToFolder(
      controller.state.queue.first,
      'Family',
      isNewFolder: true,
    );
    expect(movedOk, isTrue);
    expect(fakeLibrary.movedToFolder, equals('Family'));
    expect(prefs.userCreatedFolders, contains('Family'));
    expect(controller.state.queue, isEmpty);
    expect(controller.state.isFullAlbumDone, isTrue);

    await controller.releaseKeptMedia();
    expect(controller.state.queue.map((e) => e.id).toList(), <int>[2]);
    expect(controller.state.likedIds, contains(3));

    final deletedOk = await controller.deleteSelectedPendingTrash(
      controller.state.pendingTrashItems,
    );
    expect(deletedOk, isTrue);
    expect(fakeLibrary.deletedUris, contains(Uri.parse('content://media/4')));
    expect(controller.state.pendingTrashIds, isEmpty);
  });

  testWidgets('OrganizeScreen navigates filter/monthly/deep organize overlays',
      (tester) async {
    final prefs = await PreferencesService.create();
    final fakeLibrary = _FakeMediaLibrary(<MediaItem>[
      _item(1, bucket: 'Camera'),
      _item(2, bucket: 'Travel'),
    ]);
    final repo = MediaRepository(fakeLibrary);
    await repo.refresh();

    final controller = OrganizeController(
      mediaRepository: repo,
      fileOperationService: FileOperationService(
        libraryService: fakeLibrary,
        repository: repo,
      ),
      analysisService: MediaAnalysisService(_FakeMediaAnalysis()),
      preferences: prefs,
      soundEffectPlayer: SoundEffectPlayer(
        platformService: _FakeSoundEffectPlatform(),
        preferences: prefs,
      ),
    );
    addTearDown(controller.dispose);

    int? cleanTabOpened;
    int? compressTabOpened;
    bool likesOpened = false;

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        locale: const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: OrganizeScreen(
          controller: controller,
          onOpenLikes: () => likesOpened = true,
          onOpenClean: (tab) => cleanTabOpened = tab,
          onOpenCompress: (tab) => compressTabOpened = tab,
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.text('1'), findsWidgets);

    await tester.tap(find.byIcon(Icons.tune_rounded));
    await tester.pumpAndSettle();
    expect(find.text('Filter Media'), findsOneWidget);

    await tester.tap(find.text('Apply'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(controller.state.activeOverlay, equals(OrganizeOverlay.none));

    await tester.tap(find.byIcon(Icons.favorite_rounded).first);
    await tester.pump();
    expect(likesOpened, isTrue);

    controller.openOverlay(OrganizeOverlay.deepOrganize);
    await tester.pumpAndSettle();
    expect(find.text('Deep Organize'), findsOneWidget);

    await tester.tap(find.text('Low Quality'));
    await tester.pumpAndSettle();
    expect(cleanTabOpened, equals(1));

    controller.openOverlay(OrganizeOverlay.deepOrganize);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Video Compression'));
    await tester.pumpAndSettle();
    expect(compressTabOpened, equals(1));
  });

  test('OrganizeController syncs external trash, deletions, and Settings release',
      () async {
    final prefs = await PreferencesService.create();
    await prefs.setQueueOrder('time');
    final items = <MediaItem>[
      _item(1, bucket: 'Camera'),
      _item(2, bucket: 'Camera'),
      _item(3, bucket: 'Camera'),
    ];
    final fakeLibrary = _FakeMediaLibrary(items);
    final repo = MediaRepository(fakeLibrary);
    await repo.refresh();

    final controller = OrganizeController(
      mediaRepository: repo,
      fileOperationService: FileOperationService(
        libraryService: fakeLibrary,
        repository: repo,
      ),
      analysisService: MediaAnalysisService(_FakeMediaAnalysis()),
      preferences: prefs,
      soundEffectPlayer: SoundEffectPlayer(
        platformService: _FakeSoundEffectPlatform(),
        preferences: prefs,
      ),
    );
    final settingsController = SettingsController(prefs, mediaRepository: repo);
    addTearDown(() {
      controller.dispose();
      settingsController.dispose();
    });

    expect(controller.state.queue.map((e) => e.id).toList(), <int>[3, 2, 1]);

    await prefs.setPendingTrashIds(<int>{3});
    expect(controller.state.queue.map((e) => e.id).toList(), <int>[2, 1]);

    repo.removeMediaItems(<int>{2});
    expect(controller.state.queue.map((e) => e.id).toList(), <int>[1]);

    await controller.handleSwipe(controller.state.queue.first, SwipeDirection.up);
    expect(controller.state.queue, isEmpty);
    expect(controller.state.isFullAlbumDone, isTrue);

    await settingsController.releaseKeptPhotos();
    expect(controller.state.isFullAlbumDone, isFalse);
    expect(controller.state.remainingCount, equals(1));
  });

  test('UndoMove physically moves media back and aborts undo if move fails',
      () async {
    final prefs = await PreferencesService.create();
    await prefs.setQueueOrder('time');
    final items = <MediaItem>[
      _item(1, bucket: 'Camera', size: 1000),
      _item(2, bucket: 'Travel', size: 2000),
    ];
    final fakeLibrary = _FakeMediaLibrary(items);
    final repo = MediaRepository(fakeLibrary);
    await repo.refresh();

    final controller = OrganizeController(
      mediaRepository: repo,
      fileOperationService: FileOperationService(
        libraryService: fakeLibrary,
        repository: repo,
      ),
      analysisService: MediaAnalysisService(_FakeMediaAnalysis()),
      preferences: prefs,
      soundEffectPlayer: SoundEffectPlayer(
        platformService: _FakeSoundEffectPlatform(),
        preferences: prefs,
      ),
    );
    addTearDown(controller.dispose);

    final targetItem = controller.state.queue.first;
    final movedOk = await controller.moveToFolder(
      targetItem,
      'TripAlbum',
      isNewFolder: true,
    );
    expect(movedOk, isTrue);
    expect(repo.findMediaItem(targetItem.id)?.bucketName, equals('TripAlbum'));
    expect(prefs.movedIds, contains(targetItem.id));
    expect(prefs.userCreatedFolders, contains('TripAlbum'));
    expect(prefs.folderUsage['TripAlbum'], equals(1));

    await Future<void>.delayed(const Duration(milliseconds: 320));
    fakeLibrary.nextMoveResult = false;
    await controller.handleUndo();
    expect(controller.state.undoStack, hasLength(1));
    expect(repo.findMediaItem(targetItem.id)?.bucketName, equals('TripAlbum'));
    expect(prefs.movedIds, contains(targetItem.id));

    await Future<void>.delayed(const Duration(milliseconds: 320));
    fakeLibrary.nextMoveResult = true;
    await controller.handleUndo();
    expect(controller.state.undoStack, isEmpty);
    expect(repo.findMediaItem(targetItem.id)?.bucketName, equals('Travel'));
    expect(controller.state.queue.first.bucketName, equals('Travel'));
    expect(prefs.movedIds, isNot(contains(targetItem.id)));
    expect(prefs.userCreatedFolders, isNot(contains('TripAlbum')));
    expect(prefs.folderUsage.containsKey('TripAlbum'), isFalse);
  });

  testWidgets('OrganizeScreen pops nested overlays step-by-step on system back',
      (tester) async {
    final prefs = await PreferencesService.create();
    final fakeLibrary = _FakeMediaLibrary(<MediaItem>[
      _item(1, bucket: 'Camera'),
      _item(2, bucket: 'Travel'),
    ]);
    final repo = MediaRepository(fakeLibrary);
    await repo.refresh();

    final controller = OrganizeController(
      mediaRepository: repo,
      fileOperationService: FileOperationService(
        libraryService: fakeLibrary,
        repository: repo,
      ),
      analysisService: MediaAnalysisService(_FakeMediaAnalysis()),
      preferences: prefs,
      soundEffectPlayer: SoundEffectPlayer(
        platformService: _FakeSoundEffectPlatform(),
        preferences: prefs,
      ),
    );
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        locale: const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: OrganizeScreen(
          controller: controller,
          onOpenLikes: () {},
          onOpenClean: (_) {},
          onOpenCompress: (_) {},
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 400));

    controller.openMonthlyReview('2024-03', <MediaItem>[_item(1)]);
    await tester.pumpAndSettle();
    expect(controller.state.activeOverlay, equals(OrganizeOverlay.monthlyReview));

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(controller.state.activeOverlay, equals(OrganizeOverlay.monthlyList));

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(controller.state.activeOverlay, equals(OrganizeOverlay.none));
  });

  test('removeSelectedPendingTrash removes items from trash and updates stats',
      () async {
    final prefs = await PreferencesService.create();
    await prefs.setQueueOrder('time');
    final items = <MediaItem>[
      _item(1, bucket: 'Camera', size: 1000),
      _item(2, bucket: 'Camera', size: 2000),
    ];
    final fakeLibrary = _FakeMediaLibrary(items);
    final repo = MediaRepository(fakeLibrary);
    await repo.refresh();

    final controller = OrganizeController(
      mediaRepository: repo,
      fileOperationService: FileOperationService(
        libraryService: fakeLibrary,
        repository: repo,
      ),
      analysisService: MediaAnalysisService(_FakeMediaAnalysis()),
      preferences: prefs,
      soundEffectPlayer: SoundEffectPlayer(
        platformService: _FakeSoundEffectPlatform(),
        preferences: prefs,
      ),
    );
    addTearDown(controller.dispose);

    await controller.handleSwipe(controller.state.queue.first, SwipeDirection.left);
    await controller.handleSwipe(controller.state.queue.first, SwipeDirection.left);
    expect(controller.state.pendingTrashIds, equals(<int>{2, 1}));
    expect(prefs.stats.trashed, equals(2));
    expect(prefs.stats.savedSize, equals(3000));
    expect(prefs.stats.skipped, equals(0));

    controller.openOverlay(OrganizeOverlay.deleteReview);
    final removedFirst = await controller.removeSelectedPendingTrash(
      <MediaItem>[items.first],
    );
    expect(removedFirst, equals(1));
    expect(controller.state.pendingTrashIds, equals(<int>{2}));
    expect(controller.state.processedIds, contains(1));
    expect(prefs.stats.trashed, equals(1));
    expect(prefs.stats.savedSize, equals(2000));
    expect(prefs.stats.skipped, equals(1));
    expect(controller.state.activeOverlay, equals(OrganizeOverlay.deleteReview));

    final removedSecond = await controller.removeSelectedPendingTrash(
      <MediaItem>[items.last],
    );
    expect(removedSecond, equals(1));
    expect(controller.state.pendingTrashIds, isEmpty);
    expect(prefs.stats.trashed, equals(0));
    expect(prefs.stats.savedSize, equals(0));
    expect(prefs.stats.skipped, equals(2));
    expect(controller.state.activeOverlay, equals(OrganizeOverlay.none));
  });

  testWidgets(
      'DeleteReviewModal shows Remove/Delete buttons and hides shell bottom bar',
      (tester) async {
    final prefs = await PreferencesService.create();
    await prefs.setQueueOrder('time');
    final items = <MediaItem>[
      _item(1, bucket: 'Camera', size: 1000),
      _item(2, bucket: 'Travel', size: 2000),
    ];
    final fakeLibrary = _FakeMediaLibrary(items);
    final repo = MediaRepository(fakeLibrary);
    await repo.refresh();

    final controller = OrganizeController(
      mediaRepository: repo,
      fileOperationService: FileOperationService(
        libraryService: fakeLibrary,
        repository: repo,
      ),
      analysisService: MediaAnalysisService(_FakeMediaAnalysis()),
      preferences: prefs,
      soundEffectPlayer: SoundEffectPlayer(
        platformService: _FakeSoundEffectPlatform(),
        preferences: prefs,
      ),
    );
    addTearDown(controller.dispose);

    await controller.handleSwipe(controller.state.queue.first, SwipeDirection.left);
    await controller.handleSwipe(controller.state.queue.first, SwipeDirection.left);

    final router = createAppRouter(
      organizeController: controller,
      initialLocation: AppRoutes.organize,
    );
    addTearDown(router.dispose);

    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(
      MaterialApp.router(
        theme: AppTheme.light,
        locale: const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        routerConfig: router,
      ),
    );
    await tester.pumpAndSettle();

    final navBarFinder = find.text('Live Feed');
    expect(navBarFinder, findsOneWidget);
    final navOpacityBefore = tester.widget<AnimatedOpacity>(
      find.ancestor(of: navBarFinder, matching: find.byType(AnimatedOpacity)),
    );
    expect(navOpacityBefore.opacity, equals(1.0));

    controller.openOverlay(OrganizeOverlay.deleteReview);
    await tester.pumpAndSettle();

    final navOpacityDuring = tester.widget<AnimatedOpacity>(
      find.ancestor(of: navBarFinder, matching: find.byType(AnimatedOpacity)),
    );
    final navIgnoreDuring = tester.widget<IgnorePointer>(
      find
          .ancestor(
            of: navBarFinder,
            matching: find.byType(IgnorePointer),
          )
          .first,
    );
    expect(navOpacityDuring.opacity, equals(0.0));
    expect(navIgnoreDuring.ignoring, isTrue);
    expect(find.text('Remove (2)'), findsOneWidget);
    expect(find.textContaining('Delete 2 ('), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey<int>(2)));
    await tester.pump();
    expect(find.text('Remove (1)'), findsOneWidget);
    expect(find.textContaining('Delete 1 ('), findsOneWidget);

    await tester.tap(find.text('Remove (1)'));
    await tester.pumpAndSettle();
    expect(controller.state.pendingTrashIds, equals(<int>{2}));
    expect(find.byKey(const ValueKey<int>(1)), findsNothing);
    expect(find.byKey(const ValueKey<int>(2)), findsOneWidget);
    expect(find.text('Remove (0)'), findsOneWidget);
    expect(find.text('Delete (0)'), findsOneWidget);

    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    final navOpacityAfter = tester.widget<AnimatedOpacity>(
      find.ancestor(of: navBarFinder, matching: find.byType(AnimatedOpacity)),
    );
    expect(navOpacityAfter.opacity, equals(1.0));
  });

  test('applyFilters Image includes static and live photos while excluding video',
      () async {
    final prefs = await PreferencesService.create();
    await prefs.setQueueOrder('time');
    final staticPhoto = _item(1, bucket: 'Camera');
    final livePhoto = MediaItem(
      id: 2,
      uri: Uri.parse('content://media/2'),
      type: 'photo',
      dateAdded: 1710000200,
      size: 2048,
      width: 1080,
      height: 1920,
      mimeType: 'image/jpeg',
      displayName: 'LIVE_2.jpg',
      isLivePhoto: true,
      bucketName: 'Camera',
    );
    final videoItem = MediaItem(
      id: 3,
      uri: Uri.parse('content://media/3'),
      type: 'video',
      dateAdded: 1710000300,
      size: 4096,
      width: 1080,
      height: 1920,
      mimeType: 'video/mp4',
      displayName: 'VID_3.mp4',
      bucketName: 'Camera',
    );
    final fakeLibrary = _FakeMediaLibrary(
      <MediaItem>[staticPhoto, livePhoto, videoItem],
    );
    final repo = MediaRepository(fakeLibrary);
    await repo.refresh();

    final controller = OrganizeController(
      mediaRepository: repo,
      fileOperationService: FileOperationService(
        libraryService: fakeLibrary,
        repository: repo,
      ),
      analysisService: MediaAnalysisService(_FakeMediaAnalysis()),
      preferences: prefs,
      soundEffectPlayer: SoundEffectPlayer(
        platformService: _FakeSoundEffectPlatform(),
        preferences: prefs,
      ),
    );
    addTearDown(controller.dispose);

    await controller.applyFilters(folder: 'All', type: 'Image', month: 'All');
    expect(controller.state.queue.map((e) => e.id).toList(), <int>[2, 1]);

    await controller.applyFilters(folder: 'All', type: 'Video', month: 'All');
    expect(controller.state.queue.map((e) => e.id).toList(), <int>[3]);

    await controller.applyFilters(folder: 'All', type: 'Live', month: 'All');
    expect(controller.state.queue.map((e) => e.id).toList(), <int>[2]);
  });
}
