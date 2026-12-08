import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:relive/core/media/file_operation_service.dart';
import 'package:relive/core/media/media_processing_service.dart';
import 'package:relive/core/media/media_repository.dart';
import 'package:relive/core/model/compression_resume_state.dart';
import 'package:relive/core/model/media_item.dart';
import 'package:relive/core/model/relive_result.dart';
import 'package:relive/core/platform/media_library_channel.dart';
import 'package:relive/core/platform/media_processing_channel.dart';
import 'package:relive/core/preferences/preferences_service.dart';
import 'package:relive/core/theme/app_theme.dart';
import 'package:relive/core/ui/relive_thumbnail.dart';
import 'package:relive/features/compress/compress_controller.dart';
import 'package:relive/features/compress/compress_screen.dart';
import 'package:relive/l10n/app_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeMediaLibraryPlatform implements MediaLibraryPlatformService {
  _FakeMediaLibraryPlatform(this.items);

  final List<MediaItem> items;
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
      const ReliveSuccess<int?>(10000);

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

class _FakeMediaProcessingPlatform implements MediaProcessingPlatformService {
  final StreamController<CompressionProgressEvent> _controller =
      StreamController<CompressionProgressEvent>.broadcast();
  final List<int> compressedImageIds = <int>[];
  final List<int> compressedVideoIds = <int>[];
  final Set<int> failImageIds = <int>{};

  @override
  Future<ReliveResult<CompressedMediaOutput>> compressImage({
    required MediaItem item,
    required int maxSizePx,
    required int quality,
  }) async {
    compressedImageIds.add(item.id);
    if (failImageIds.contains(item.id)) {
      return const ReliveFailure<CompressedMediaOutput>(
        ReliveException(code: 'encode_failed', message: 'failed'),
      );
    }
    _controller.add(
      CompressionProgressEvent(mediaId: item.id, kind: 'image', progress: 0.5),
    );
    return ReliveSuccess<CompressedMediaOutput>(
      CompressedMediaOutput(
        uri: Uri.parse('content://media/compressed_${item.id}'),
        outputSizeBytes: item.size ~/ 2,
      ),
    );
  }

  @override
  Future<ReliveResult<CompressedMediaOutput>> compressVideo({
    required MediaItem item,
    required int targetVideoBitrate,
  }) async {
    compressedVideoIds.add(item.id);
    _controller.add(
      CompressionProgressEvent(mediaId: item.id, kind: 'video', progress: 0.5),
    );
    return ReliveSuccess<CompressedMediaOutput>(
      CompressedMediaOutput(
        uri: Uri.parse('content://media/compressed_vid_${item.id}'),
        outputSizeBytes: item.size ~/ 2,
      ),
    );
  }

  @override
  Stream<CompressionProgressEvent> get progressStream => _controller.stream;

  Future<void> dispose() => _controller.close();
}

MediaItem _media({
  required int id,
  required String type,
  required int size,
  required DateTime date,
  int durationMs = 0,
}) {
  return MediaItem(
    id: id,
    uri: Uri.parse('content://media/$id'),
    type: type,
    dateAdded: date.millisecondsSinceEpoch ~/ 1000,
    size: size,
    width: 1920,
    height: 1080,
    mimeType: type == 'video' ? 'video/mp4' : 'image/jpeg',
    path: null,
    displayName: type == 'video' ? 'VID_$id.mp4' : 'IMG_$id.jpg',
    duration: durationMs,
  );
}

void main() {
  setUp(ReliveThumbnail.clearMemoryCache);

  test('CompressController resumes unfinished image queue and updates savedSize',
      () async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final prefs = await SharedPreferences.getInstance();
    final preferences = PreferencesService(
      prefs,
      platformLocale: const Locale('en'),
    );
    await preferences.setImageCompressResume(
      const CompressionResumeState(
        queueIds: <int>[1, 2],
        doneIds: <int>[1],
      ),
    );

    final items = <MediaItem>[
      _media(
        id: 1,
        type: 'photo',
        size: 6 * 1024 * 1024,
        date: DateTime(2026, 4, 1),
      ),
      _media(
        id: 2,
        type: 'photo',
        size: 8 * 1024 * 1024,
        date: DateTime(2026, 4, 2),
      ),
    ];
    final library = _FakeMediaLibraryPlatform(items);
    final repo = MediaRepository(library);
    final processingPlatform = _FakeMediaProcessingPlatform();
    final processingService = MediaProcessingService(processingPlatform);
    final fileOps = FileOperationService(
      libraryService: library,
      repository: repo,
    );

    final controller = CompressController(
      mediaRepository: repo,
      fileOperationService: fileOps,
      processingService: processingService,
      preferences: preferences,
    );
    await Future<void>.delayed(const Duration(milliseconds: 50));

    expect(controller.state.imageMonthGroups.length, equals(1));
    await controller.startImageCompression();

    expect(processingPlatform.compressedImageIds, equals(<int>[2]));
    expect(preferences.imageCompressResume.queueIds, isEmpty);
    expect(preferences.stats.savedSize, equals(4 * 1024 * 1024));
    expect(controller.state.imageResultSummary?.items.length, equals(1));

    await controller.deleteOriginalImages(
      controller.state.imageResultSummary!.items,
    );
    expect(library.deletedUris, equals(<Uri>[Uri.parse('content://media/2')]));
    expect(controller.state.imageResultSummary, isNull);

    controller.dispose();
    await processingPlatform.dispose();
  });

  test('CompressController estimates video bitrate and filters ineligible videos',
      () async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final prefs = await SharedPreferences.getInstance();
    final preferences = PreferencesService(
      prefs,
      platformLocale: const Locale('en'),
    );
    final highBitrateVideo = _media(
      id: 20,
      type: 'video',
      size: 60 * 1024 * 1024,
      date: DateTime(2026, 5, 1),
      durationMs: 10000,
    );
    final lowBitrateVideo = _media(
      id: 21,
      type: 'video',
      size: 55 * 1024 * 1024,
      date: DateTime(2026, 5, 2),
      durationMs: 200000,
    );

    final library = _FakeMediaLibraryPlatform(<MediaItem>[
      highBitrateVideo,
      lowBitrateVideo,
    ]);
    final repo = MediaRepository(library);
    final processingPlatform = _FakeMediaProcessingPlatform();
    final processingService = MediaProcessingService(processingPlatform);
    final fileOps = FileOperationService(
      libraryService: library,
      repository: repo,
    );

    final controller = CompressController(
      mediaRepository: repo,
      fileOperationService: fileOps,
      processingService: processingService,
      preferences: preferences,
    );
    await Future<void>.delayed(const Duration(milliseconds: 50));

    expect(controller.state.visibleVideos.length, equals(1));
    expect(controller.state.visibleVideos.first.item.id, equals(20));
    expect(controller.state.visibleVideos.first.estimatedSize, isNotNull);

    controller.dispose();
    await processingPlatform.dispose();
  });

  testWidgets('CompressScreen renders Image and Video tabs and handles selection',
      (tester) async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final prefs = await SharedPreferences.getInstance();
    final preferences = PreferencesService(
      prefs,
      platformLocale: const Locale('en'),
    );
    final items = <MediaItem>[
      _media(
        id: 1,
        type: 'photo',
        size: 5 * 1024 * 1024,
        date: DateTime(2026, 6, 10),
      ),
      _media(
        id: 2,
        type: 'video',
        size: 80 * 1024 * 1024,
        date: DateTime(2026, 6, 11),
        durationMs: 15000,
      ),
    ];
    final library = _FakeMediaLibraryPlatform(items);
    final repo = MediaRepository(library);
    final processingPlatform = _FakeMediaProcessingPlatform();
    final processingService = MediaProcessingService(processingPlatform);
    final fileOps = FileOperationService(
      libraryService: library,
      repository: repo,
    );

    final controller = CompressController(
      mediaRepository: repo,
      fileOperationService: fileOps,
      processingService: processingService,
      preferences: preferences,
    );
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        locale: const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: CompressScreen(
          controller: controller,
          onBack: () {},
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Media Compression'), findsOneWidget);
    expect(find.text('2026-06'), findsOneWidget);

    await tester.tap(find.text('Select Month'));
    await tester.pump();
    expect(controller.state.imageSelectedIds, equals(<int>{1}));

    await tester.tap(find.text('Video'));
    await tester.pumpAndSettle();
    expect(find.text('VID_2.mp4'), findsOneWidget);

    controller.dispose();
    await processingPlatform.dispose();
  });

  test(
      'CompressController restores only remaining resume ids and respects reselection',
      () async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final prefs = await SharedPreferences.getInstance();
    final preferences = PreferencesService(
      prefs,
      platformLocale: const Locale('en'),
    );
    await preferences.setImageCompressResume(
      const CompressionResumeState(
        queueIds: <int>[1, 2],
        doneIds: <int>[1],
      ),
    );

    final items = <MediaItem>[
      _media(id: 1, type: 'photo', size: 6 * 1024 * 1024, date: DateTime(2026, 4, 1)),
      _media(id: 2, type: 'photo', size: 6 * 1024 * 1024, date: DateTime(2026, 4, 2)),
      _media(id: 3, type: 'photo', size: 6 * 1024 * 1024, date: DateTime(2026, 4, 3)),
    ];
    final library = _FakeMediaLibraryPlatform(items);
    final repo = MediaRepository(library);
    final processingPlatform = _FakeMediaProcessingPlatform()..failImageIds.add(2);
    final processingService = MediaProcessingService(processingPlatform);
    final fileOps = FileOperationService(
      libraryService: library,
      repository: repo,
    );

    final controller = CompressController(
      mediaRepository: repo,
      fileOperationService: fileOps,
      processingService: processingService,
      preferences: preferences,
    );
    await Future<void>.delayed(const Duration(milliseconds: 50));

    expect(controller.state.imageSelectedIds, equals(<int>{2}));

    controller.setImageSelection(<int>{2, 3});
    await controller.startImageCompression();

    expect(processingPlatform.compressedImageIds, equals(<int>[2, 3]));
    expect(controller.state.hasImageError, isTrue);
    expect(controller.state.imageSelectedIds, equals(<int>{2}));
    expect(preferences.imageCompressResume.queueIds, equals(<int>[2, 3]));
    expect(preferences.imageCompressResume.doneIds, equals(<int>[3]));

    processingPlatform.failImageIds.remove(2);
    await controller.startImageCompression();
    expect(processingPlatform.compressedImageIds, equals(<int>[2, 3, 2]));
    expect(preferences.imageCompressResume.queueIds, isEmpty);
    expect(controller.state.imageSelectedIds, isEmpty);

    controller.dispose();
    await processingPlatform.dispose();
  });
}
