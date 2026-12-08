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

  @override
  Future<ReliveResult<bool>> deleteMedia({
    required List<Uri> uris,
    bool moveToTrash = true,
  }) async =>
      ReliveSuccess<bool>(nextDeleteResult);

  @override
  Future<ReliveResult<String?>> extractMotionPhotoVideo(MediaItem item) async =>
      const ReliveSuccess<String?>(null);

  @override
  Future<ReliveResult<List<MediaItem>>> fetchAllMedia() async =>
      ReliveSuccess<List<MediaItem>>(remoteItems);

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
    });
  });
}
