import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:relive/core/media/file_operation_service.dart';
import 'package:relive/core/media/media_analysis_service.dart';
import 'package:relive/core/media/media_repository.dart';
import 'package:relive/core/model/media_item.dart';
import 'package:relive/core/model/relive_result.dart';
import 'package:relive/core/platform/media_analysis_channel.dart';
import 'package:relive/core/platform/media_library_channel.dart';

class _FakeMediaLibraryPlatform implements MediaLibraryPlatformService {
  bool nextDeleteResult = true;
  List<MediaItem> remoteItems = <MediaItem>[];
  List<Uri> lastDeletedUris = <Uri>[];
  int fetchCallCount = 0;
  int extractCallCount = 0;
  Completer<List<MediaItem>>? pendingFetch;
  Completer<String?>? pendingExtract;

  @override
  Future<ReliveResult<bool>> deleteMedia({
    required List<Uri> uris,
    bool moveToTrash = true,
  }) async {
    lastDeletedUris = List<Uri>.of(uris);
    return ReliveSuccess<bool>(nextDeleteResult);
  }

  @override
  Future<ReliveResult<String?>> extractMotionPhotoVideo(MediaItem item) async {
    extractCallCount++;
    final pending = pendingExtract;
    if (pending != null) {
      return ReliveSuccess<String?>(await pending.future);
    }
    return const ReliveSuccess<String?>(null);
  }

  @override
  Future<ReliveResult<List<MediaItem>>> fetchAllMedia() async {
    fetchCallCount++;
    final pending = pendingFetch;
    if (pending != null) {
      final items = await pending.future;
      return ReliveSuccess<List<MediaItem>>(items);
    }
    return ReliveSuccess<List<MediaItem>>(remoteItems);
  }

  @override
  Future<ReliveResult<MediaItem>> loadExif(MediaItem item) async =>
      ReliveSuccess<MediaItem>(item.copyWith(camera: 'Sony A7M4', iso: '400'));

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
  final StreamController<MediaAnalysisProgressEvent> controller =
      StreamController<MediaAnalysisProgressEvent>.broadcast();
  Map<int, MediaAnalysisResult> cached = <int, MediaAnalysisResult>{};

  @override
  Future<ReliveResult<List<String>>> analyzeImageLabels({
    required Uri uri,
    String languageCode = 'en',
  }) async =>
      const ReliveSuccess<List<String>>(<String>['Landscape']);

  @override
  Future<ReliveResult<Map<int, MediaAnalysisResult>>> getAllAnalysis() async =>
      ReliveSuccess<Map<int, MediaAnalysisResult>>(cached);

  @override
  Future<ReliveResult<MediaAnalysisResult?>> getAnalysis(int mediaId) async =>
      ReliveSuccess<MediaAnalysisResult?>(cached[mediaId]);

  @override
  Stream<MediaAnalysisProgressEvent> get progressStream => controller.stream;

  @override
  Future<ReliveResult<void>> startScan(List<MediaItem> items) async =>
      const ReliveSuccess<void>(null);

  @override
  Future<ReliveResult<void>> stopScan() async => const ReliveSuccess<void>(null);
}

MediaItem _sampleItem(int id, int dateAdded, {bool isLive = false}) {
  return MediaItem(
    id: id,
    uri: Uri.parse('content://media/$id'),
    type: 'photo',
    dateAdded: dateAdded,
    size: 2048,
    width: 1000,
    height: 1000,
    mimeType: 'image/jpeg',
    isLivePhoto: isLive,
    path: null,
  );
}

void main() {
  group('MediaRepository & FileOperationService', () {
    test('refreshes, enriches exif, and removes deleted items only on confirm',
        () async {
      final platform = _FakeMediaLibraryPlatform()
        ..remoteItems = <MediaItem>[
          _sampleItem(1, 1000),
          _sampleItem(2, 1010),
        ];
      final repo = MediaRepository(platform);
      final fileOps = FileOperationService(
        libraryService: platform,
        repository: repo,
      );

      await repo.refresh();
      expect(repo.isInitialLoaded, isTrue);
      expect(repo.items.length, equals(2));

      await repo.loadExif(repo.items.first);
      expect(repo.findMediaItem(1)?.camera, equals('Sony A7M4'));

      platform.nextDeleteResult = false;
      await fileOps.deleteMedia(items: <MediaItem>[repo.items.first]);
      expect(repo.items.length, equals(2));

      platform.nextDeleteResult = true;
      await fileOps.deleteMedia(items: <MediaItem>[repo.items.first]);
      expect(repo.items.length, equals(1));
      expect(repo.findMediaItem(1), isNull);
    });

    test('applies background motion photo discoveries from update stream',
        () async {
      final platform = _FakeMediaLibraryPlatform()
        ..remoteItems = <MediaItem>[
          _sampleItem(1, 1000, isLive: false),
          _sampleItem(2, 1010, isLive: false),
        ];
      final updatesController = StreamController<List<int>>.broadcast();
      final repo = MediaRepository(
        platform,
        motionPhotoUpdates: updatesController.stream,
      );
      addTearDown(() async {
        repo.dispose();
        await updatesController.close();
      });

      await repo.refresh();
      expect(repo.findMediaItem(2)?.isLivePhoto, isFalse);

      var notifyCount = 0;
      repo.addListener(() => notifyCount++);

      updatesController.add(<int>[2]);
      await Future<void>.delayed(Duration.zero);

      expect(repo.findMediaItem(2)?.isLivePhoto, isTrue);
      expect(repo.findMediaItem(1)?.isLivePhoto, isFalse);
      expect(notifyCount, equals(1));
    });

    test('concurrent refresh calls share in-flight future and wait for results',
        () async {
      final completer = Completer<List<MediaItem>>();
      final platform = _FakeMediaLibraryPlatform()..pendingFetch = completer;
      final repo = MediaRepository(platform);
      addTearDown(repo.dispose);

      final f1 = repo.refresh();
      final f2 = repo.refresh();
      expect(platform.fetchCallCount, equals(1));

      completer.complete(<MediaItem>[_sampleItem(7, 1000)]);
      final r1 = await f1;
      final r2 = await f2;

      expect(platform.fetchCallCount, equals(1));
      expect((r1 as ReliveSuccess<List<MediaItem>>).value.single.id, equals(7));
      expect((r2 as ReliveSuccess<List<MediaItem>>).value.single.id, equals(7));
    });

    test('deletes paired live photo video uri and deduplicates extraction calls',
        () async {
      final livePhoto = MediaItem(
        id: 10,
        uri: Uri.parse('content://media/10'),
        type: 'photo',
        dateAdded: 2000,
        size: 4096,
        width: 1080,
        height: 1920,
        mimeType: 'image/jpeg',
        isLivePhoto: true,
        livePhotoVideoId: 11,
        livePhotoVideoUri: Uri.parse('content://media/11'),
      );
      final pairedVideo = MediaItem(
        id: 11,
        uri: Uri.parse('content://media/11'),
        type: 'video',
        dateAdded: 2000,
        size: 8192,
        width: 1080,
        height: 1920,
        mimeType: 'video/mp4',
      );
      final extractCompleter = Completer<String?>();
      final platform = _FakeMediaLibraryPlatform()
        ..remoteItems = <MediaItem>[livePhoto, pairedVideo]
        ..pendingExtract = extractCompleter;
      final repo = MediaRepository(platform);
      final fileOps = FileOperationService(
        libraryService: platform,
        repository: repo,
      );
      addTearDown(repo.dispose);

      await repo.refresh();
      final e1 = fileOps.extractMotionPhotoVideo(livePhoto);
      final e2 = fileOps.extractMotionPhotoVideo(livePhoto);
      expect(platform.extractCallCount, equals(1));
      extractCompleter.complete('/tmp/live_10.mp4');
      expect((await e1 as ReliveSuccess<String?>).value, equals('/tmp/live_10.mp4'));
      expect((await e2 as ReliveSuccess<String?>).value, equals('/tmp/live_10.mp4'));

      final delResult = await fileOps.deleteMedia(items: <MediaItem>[livePhoto]);
      expect((delResult as ReliveSuccess<bool>).value, isTrue);
      expect(
        platform.lastDeletedUris,
        equals(<Uri>[
          Uri.parse('content://media/10'),
          Uri.parse('content://media/11'),
        ]),
      );
      expect(repo.items, isEmpty);
    });
  });

  group('MediaAnalysisService', () {
    test('computes hamming distance, low quality count, and similar pairs',
        () async {
      final platform = _FakeMediaAnalysisPlatform();
      final service = MediaAnalysisService(platform);
      addTearDown(() {
        service.dispose();
        platform.controller.close();
      });

      expect(MediaAnalysisService.hammingDistance(0xF0, 0x0F), equals(8));

      service.putAnalysisResults(const <MediaAnalysisResult>[
        MediaAnalysisResult(id: 1, dHash: 0x1000, blurVariance: 200),
        MediaAnalysisResult(id: 2, dHash: 0x1001, blurVariance: 200),
        MediaAnalysisResult(id: 3, dHash: 0x1000, blurVariance: 20),
        MediaAnalysisResult(id: 4, dHash: 0xFFFF, blurVariance: 200),
        MediaAnalysisResult(id: 5, dHash: 0xFFFE, blurVariance: 200),
      ]);

      expect(service.getLowQualityCount(), equals(1));

      final items = <MediaItem>[
        _sampleItem(1, 1000),
        _sampleItem(2, 1010),
        // 时间与 1/2 同一秒且一个为实况照片一个为静态照片时应忽略不计入相似
        _sampleItem(3, 1000, isLive: true),
        // 超过 120 秒间隔，4 与 5 不应再配对
        _sampleItem(4, 2000),
        _sampleItem(5, 2200),
      ];

      expect(service.countSimilarPhotos(items), equals(2));

      final screenshotLowResBlur = MediaItem(
        id: 6,
        uri: Uri.parse('content://media/6'),
        type: 'photo',
        dateAdded: 3000,
        size: 100 * 1024,
        width: 1080,
        height: 1920,
        mimeType: 'image/png',
        displayName: 'Screenshot_2026.png',
        bucketName: 'Screenshots',
      );
      service.putAnalysisResults(const <MediaAnalysisResult>[
        MediaAnalysisResult(
          id: 6,
          dHash: 0x3333,
          blurVariance: 20,
          exposureAvg: 10,
        ),
      ]);
      expect(
        service.countLowQualityPhotos(<MediaItem>[items[2], screenshotLowResBlur]),
        equals(1),
      );
    });
  });
}
