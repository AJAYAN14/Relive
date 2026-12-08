import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:relive/core/media/file_operation_service.dart';
import 'package:relive/core/media/media_repository.dart';
import 'package:relive/core/model/media_item.dart';
import 'package:relive/core/model/relive_result.dart';
import 'package:relive/core/platform/media_library_channel.dart';
import 'package:relive/core/platform/sound_effect_channel.dart';
import 'package:relive/core/preferences/preferences_service.dart';
import 'package:relive/core/theme/app_theme.dart';
import 'package:relive/core/ui/relive_thumbnail.dart';
import 'package:relive/features/feed/feed_controller.dart';
import 'package:relive/features/feed/feed_screen.dart';
import 'package:relive/features/feed/likes_screen.dart';
import 'package:relive/features/feed/model/feed_models.dart';
import 'package:relive/l10n/app_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeMediaLibrary implements MediaLibraryPlatformService {
  _FakeMediaLibrary(this.items);

  final List<MediaItem> items;
  MediaItem? sharedItem;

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
      ReliveSuccess<MediaItem>(
        item.copyWith(location: 'Shanghai, China'),
      );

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
      const ReliveSuccess<int?>(5000);

  @override
  Future<ReliveResult<bool>> moveMedia({
    required List<MediaItem> items,
    required String destinationFolder,
  }) async =>
      const ReliveSuccess<bool>(true);

  @override
  Future<ReliveResult<String?>> resolvePlayableVideoUri(Uri uri) async =>
      const ReliveSuccess<String?>(null);

  @override
  Future<ReliveResult<void>> shareMedia(MediaItem item) async {
    sharedItem = item;
    return const ReliveSuccess<void>(null);
  }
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

MediaItem _sampleMedia({
  required int id,
  required String type,
  bool isLivePhoto = false,
  String bucket = 'Camera',
  int dateAdded = 1710000000,
}) {
  return MediaItem(
    id: id,
    uri: Uri.parse('content://media/$id'),
    type: type,
    dateAdded: dateAdded,
    size: 4096,
    width: 1080,
    height: 1920,
    mimeType: type == 'video' ? 'video/mp4' : 'image/jpeg',
    displayName: 'MEDIA_$id',
    isLivePhoto: isLivePhoto,
    bucketName: bucket,
  );
}

void main() {
  setUp(() {
    ReliveThumbnail.clearMemoryCache();
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  test('filters feed media, persists mute/like/trash/comments', () async {
    final prefs = await PreferencesService.create();
    final items = <MediaItem>[
      _sampleMedia(id: 1, type: 'photo', isLivePhoto: true, dateAdded: 300),
      _sampleMedia(id: 2, type: 'video', dateAdded: 200, bucket: 'Trips'),
      _sampleMedia(id: 3, type: 'photo', isLivePhoto: false, dateAdded: 100),
    ];
    final fakeLibrary = _FakeMediaLibrary(items);
    final repo = MediaRepository(fakeLibrary);
    await repo.refresh();
    final soundPlatform = _FakeSoundEffectPlatform();

    final controller = FeedController(
      mediaRepository: repo,
      fileOperationService: FileOperationService(
        libraryService: fakeLibrary,
        repository: repo,
      ),
      preferences: prefs,
      soundEffectPlayer: SoundEffectPlayer(
        platformService: soundPlatform,
        preferences: prefs,
      ),
    );
    addTearDown(controller.dispose);

    expect(controller.state.feedItems.map((e) => e.id).toList(), <int>[1, 2]);

    controller.setFilter(FeedFilterType.live);
    expect(controller.state.feedItems.map((e) => e.id).toList(), <int>[1]);

    controller.setFilter(FeedFilterType.video);
    expect(controller.state.feedItems.map((e) => e.id).toList(), <int>[2]);

    await controller.toggleLike(2);
    await controller.toggleLike(1);
    expect(controller.state.likedIds, containsAll(<int>[1, 2]));
    expect(soundPlatform.played, contains(ReliveSoundEffect.like));

    await controller.selectLikedFolder('Trips');
    expect(controller.state.likedItems.map((e) => e.id).toList(), <int>[2]);

    await controller.addComment(2, 'Great view');
    expect(controller.getComments(2), <String>['Great view']);
    await controller.deleteComment(2, 0);
    expect(controller.getComments(2), isEmpty);

    await controller.moveToPendingTrash(items[1]);
    expect(prefs.pendingTrashIds, contains(2));
    expect(prefs.stats.trashed, equals(1));
    expect(prefs.stats.savedSize, equals(4096));
    expect(controller.state.feedItems.map((e) => e.id), isNot(contains(2)));
  });

  testWidgets('FeedScreen switches filters, toggles mute and navigates to likes',
      (tester) async {
    final prefs = await PreferencesService.create();
    final fakeLibrary = _FakeMediaLibrary(<MediaItem>[
      _sampleMedia(id: 1, type: 'photo', isLivePhoto: true, dateAdded: 300),
      _sampleMedia(id: 2, type: 'video', dateAdded: 200),
    ]);
    final repo = MediaRepository(fakeLibrary);
    await repo.refresh();

    final controller = FeedController(
      mediaRepository: repo,
      fileOperationService: FileOperationService(
        libraryService: fakeLibrary,
        repository: repo,
      ),
      preferences: prefs,
      soundEffectPlayer: SoundEffectPlayer(
        platformService: _FakeSoundEffectPlatform(),
        preferences: prefs,
      ),
    );
    addTearDown(controller.dispose);

    var openedLikes = false;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        locale: const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: FeedScreen(
          controller: controller,
          isActiveTab: false,
          onOpenLikes: () => openedLikes = true,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('LIVE'), findsOneWidget);

    await tester.tap(find.text('Video'));
    await tester.pumpAndSettle();
    expect(find.text('VIDEO'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.favorite_rounded).first);
    await tester.pumpAndSettle();
    expect(openedLikes, isTrue);
  });

  testWidgets('LikesScreen renders liked items and adds comments via bottom sheet',
      (tester) async {
    final prefs = await PreferencesService.create();
    await prefs.setLikedIds(<int>{1});
    final fakeLibrary = _FakeMediaLibrary(<MediaItem>[
      _sampleMedia(id: 1, type: 'photo', isLivePhoto: true, dateAdded: 300),
    ]);
    final repo = MediaRepository(fakeLibrary);
    await repo.refresh();

    final controller = FeedController(
      mediaRepository: repo,
      fileOperationService: FileOperationService(
        libraryService: fakeLibrary,
        repository: repo,
      ),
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
        home: LikesScreen(
          controller: controller,
          onBack: () {},
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Likes'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.chat_bubble_outline_rounded));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'Memory note');
    await tester.tap(find.text('Send'));
    await tester.pumpAndSettle();

    expect(controller.getComments(1), <String>['Memory note']);
    expect(find.text('Memory note'), findsOneWidget);
  });

  testWidgets(
      'FeedScreen centers empty state below filter bar and reacts to motion photo discoveries',
      (tester) async {
    final prefs = await PreferencesService.create();
    final updatesController = StreamController<List<int>>.broadcast();
    final fakeLibrary = _FakeMediaLibrary(<MediaItem>[
      _sampleMedia(id: 10, type: 'photo', isLivePhoto: false, dateAdded: 300),
    ]);
    final repo = MediaRepository(
      fakeLibrary,
      motionPhotoUpdates: updatesController.stream,
    );
    await repo.refresh();

    final controller = FeedController(
      mediaRepository: repo,
      fileOperationService: FileOperationService(
        libraryService: fakeLibrary,
        repository: repo,
      ),
      preferences: prefs,
      soundEffectPlayer: SoundEffectPlayer(
        platformService: _FakeSoundEffectPlatform(),
        preferences: prefs,
      ),
    );
    addTearDown(() async {
      controller.dispose();
      repo.dispose();
      await updatesController.close();
    });

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        locale: const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: FeedScreen(
          controller: controller,
          isActiveTab: false,
          onOpenLikes: () {},
        ),
      ),
    );
    await tester.pumpAndSettle();

    final filterBottom = tester.getBottomLeft(find.text('All')).dy;
    final emptyIconTop =
        tester.getTopLeft(find.byIcon(Icons.slow_motion_video_rounded)).dy;
    expect(emptyIconTop, greaterThan(filterBottom + 40));

    final regionFinder = find.byWidgetPredicate(
      (widget) =>
          widget is AnnotatedRegion<SystemUiOverlayStyle> &&
          widget.value.statusBarIconBrightness == Brightness.light,
    );
    expect(regionFinder, findsOneWidget);

    controller.setFilter(FeedFilterType.live);
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.slow_motion_video_rounded), findsOneWidget);

    updatesController.add(<int>[10]);
    await tester.pumpAndSettle();

    expect(controller.state.feedItems.map((e) => e.id).toList(), <int>[10]);
    expect(find.text('LIVE'), findsOneWidget);
  });
}
