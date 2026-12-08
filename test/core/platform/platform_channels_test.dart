import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:relive/core/model/media_item.dart';
import 'package:relive/core/model/relive_result.dart';
import 'package:relive/core/platform/media_analysis_channel.dart';
import 'package:relive/core/platform/media_library_channel.dart';
import 'package:relive/core/platform/media_processing_channel.dart';
import 'package:relive/core/platform/permissions_channel.dart';
import 'package:relive/core/platform/platform_channels.dart';
import 'package:relive/core/platform/sound_effect_channel.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  tearDown(() {
    messenger.setMockMethodCallHandler(
      const MethodChannel(PlatformChannels.permissions),
      null,
    );
    messenger.setMockMethodCallHandler(
      const MethodChannel(PlatformChannels.mediaLibrary),
      null,
    );
    messenger.setMockMethodCallHandler(
      const MethodChannel(PlatformChannels.mediaAnalysis),
      null,
    );
    messenger.setMockMethodCallHandler(
      const MethodChannel(PlatformChannels.mediaProcessing),
      null,
    );
  });

  test('Permissions channel decodes snapshot and wraps PlatformException',
      () async {
    messenger.setMockMethodCallHandler(
      const MethodChannel(PlatformChannels.permissions),
      (call) async {
        if (call.method == 'checkPermissions') {
          return <String, Object>{
            'hasFullAccess': false,
            'hasLimitedAccess': true,
            'hasManageStorage': false,
          };
        }
        if (call.method == 'openUrl') {
          return true;
        }
        throw PlatformException(code: 'denied', message: 'Denied by user');
      },
    );

    final service = MethodChannelPermissionsService();
    final ok = await service.checkPermissions();
    expect(ok, isA<ReliveSuccess<PermissionSnapshot>>());
    final snapshot = (ok as ReliveSuccess<PermissionSnapshot>).value;
    expect(snapshot.hasLimitedAccess, isTrue);
    expect(snapshot.canReadMedia, isTrue);

    final opened = await service.openUrl('https://github.com/xigua222/photoo');
    expect((opened as ReliveSuccess<bool>).value, isTrue);

    final err = await service.requestManageStorage();
    expect(err, isA<ReliveFailure<bool>>());
    expect((err as ReliveFailure<bool>).exception.code, equals('denied'));
  });

  test('MediaLibrary channel fetches media items and deletes with confirmation',
      () async {
    messenger.setMockMethodCallHandler(
      const MethodChannel(PlatformChannels.mediaLibrary),
      (call) async {
        if (call.method == 'fetchAllMedia') {
          return <Map<String, Object?>>[
            <String, Object?>{
              'id': 101,
              'uri': 'content://media/101',
              'type': 'photo',
              'dateAdded': 1700000100,
              'size': 4096,
              'width': 1080,
              'height': 1920,
              'mimeType': 'image/jpeg',
              'displayName': 'IMG_101.jpg',
              'bucketName': 'Camera',
            },
          ];
        }
        if (call.method == 'deleteMedia') {
          return true;
        }
        return null;
      },
    );

    final service = MethodChannelMediaLibraryService();
    final fetched = await service.fetchAllMedia();
    expect(fetched, isA<ReliveSuccess<List<MediaItem>>>());
    final items = (fetched as ReliveSuccess<List<MediaItem>>).value;
    expect(items.length, equals(1));
    expect(items.first.id, equals(101));

    final deleted = await service.deleteMedia(
      uris: <Uri>[Uri.parse('content://media/101')],
    );
    expect((deleted as ReliveSuccess<bool>).value, isTrue);
  });

  test('MediaAnalysis and MediaProcessing channels decode typed payloads',
      () async {
    messenger.setMockMethodCallHandler(
      const MethodChannel(PlatformChannels.mediaAnalysis),
      (call) async {
        if (call.method == 'getAllAnalysis') {
          return <String, Object>{
            '7': <String, Object>{
              'id': 7,
              'dHash': 255,
              'blurVariance': 45.0,
              'exposureAvg': 110,
              'solidColorStdDev': 25.0,
              'faceCount': 1,
              'maxFaceSize': 0.2,
              'hasClosedEyes': false,
              'timestamp': 12345,
            },
          };
        }
        return null;
      },
    );

    messenger.setMockMethodCallHandler(
      const MethodChannel(PlatformChannels.mediaProcessing),
      (call) async {
        if (call.method == 'compressImage') {
          return <String, Object>{
            'uri': 'content://media/200',
            'outputSizeBytes': 102400,
          };
        }
        return null;
      },
    );

    final analysis = MethodChannelMediaAnalysisService();
    final all = await analysis.getAllAnalysis();
    final map = (all as ReliveSuccess<Map<int, MediaAnalysisResult>>).value;
    expect(map[7]?.isLowQuality, isTrue);

    final processing = MethodChannelMediaProcessingService();
    final item = MediaItem(
      id: 7,
      uri: Uri.parse('content://media/7'),
      type: 'photo',
      dateAdded: 1,
      size: 500000,
      width: 3000,
      height: 2000,
      mimeType: 'image/jpeg',
      path: null,
    );
    final out = await processing.compressImage(
      item: item,
      maxSizePx: 1920,
      quality: 80,
    );
    expect(
      (out as ReliveSuccess<CompressedMediaOutput>).value.outputSizeBytes,
      equals(102400),
    );
  });

  test('MediaLibrary resolvePlayableVideoUri and SoundEffect channel invoke native methods',
      () async {
    String? playedEffect;
    messenger.setMockMethodCallHandler(
      const MethodChannel(PlatformChannels.mediaLibrary),
      (call) async {
        if (call.method == 'resolvePlayableVideoUri') {
          return 'file:///tmp/demo.mp4';
        }
        return null;
      },
    );
    messenger.setMockMethodCallHandler(
      const MethodChannel(PlatformChannels.soundEffects),
      (call) async {
        if (call.method == 'play') {
          playedEffect = (call.arguments as Map<Object?, Object?>)['effect'] as String?;
        }
        return null;
      },
    );

    final library = MethodChannelMediaLibraryService();
    final resolved = await library.resolvePlayableVideoUri(
      Uri.parse('ph://asset-1'),
    );
    expect((resolved as ReliveSuccess<String?>).value, equals('file:///tmp/demo.mp4'));

    final sound = MethodChannelSoundEffectService();
    await sound.play(ReliveSoundEffect.cardSwipe);
    expect(playedEffect, equals('card_swipe'));
  });
}
