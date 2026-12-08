import 'package:flutter_test/flutter_test.dart';
import 'package:relive/core/model/app_stats.dart';
import 'package:relive/core/model/compression_resume_state.dart';
import 'package:relive/core/model/media_item.dart';
import 'package:relive/core/model/relive_result.dart';
import 'package:relive/core/model/smart_album_definition.dart';
import 'package:relive/core/model/swipe_direction.dart';
import 'package:relive/core/model/undo_action.dart';
import 'package:relive/core/model/undo_animation_target.dart';

void main() {
  group('MediaItem', () {
    test('serializes and deserializes via map with defaults', () {
      final item = MediaItem(
        id: 42,
        uri: Uri.parse('content://media/external/images/media/42'),
        type: 'photo',
        dateAdded: 1700000000,
        size: 204800,
        width: 4000,
        height: 3000,
        mimeType: 'image/jpeg',
        displayName: 'IMG_0042.jpg',
        isLivePhoto: true,
        livePhotoVideoUri: Uri.parse('content://media/external/video/media/43'),
        livePhotoVideoId: 43,
        path: '/storage/emulated/0/DCIM/IMG_0042.jpg',
        bucketName: 'Camera',
      );

      final decoded = MediaItem.fromMap(item.toMap());
      expect(decoded, equals(item));
      expect(decoded.isPhoto, isTrue);
      expect(decoded.isVideo, isFalse);
      expect(decoded.camera, equals('--'));
    });
  });

  group('AppStats & CompressionResumeState', () {
    test('round-trips AppStats json', () {
      const stats = AppStats(
        processed: 120,
        trashed: 30,
        skipped: 90,
        savedSize: 104857600,
      );
      expect(AppStats.fromJson(stats.toJson()), equals(stats));
    });

    test('round-trips CompressionResumeState json', () {
      const resume = CompressionResumeState(
        queueIds: <int>[1, 2, 3],
        doneIds: <int>[1],
      );
      expect(CompressionResumeState.fromJson(resume.toJson()), equals(resume));
    });
  });

  group('SmartAlbumDefinition & UndoAction', () {
    test('round-trips SmartAlbumDefinition json', () {
      const album = SmartAlbumDefinition(
        id: 'trip-2026',
        name: 'Travel',
        rules: AlbumRules(
          dateRange: DateRange(start: 1000, end: 2000),
          location: 'Tokyo',
          keywords: <String>['Beach', 'Sunset'],
        ),
      );
      expect(SmartAlbumDefinition.fromJson(album.toJson()), equals(album));
    });

    test('supports sealed UndoAction pattern matching', () {
      final item = MediaItem(
        id: 9,
        uri: Uri.parse('file:///tmp/a.jpg'),
        type: 'photo',
        dateAdded: 1,
        size: 100,
        width: 10,
        height: 10,
        mimeType: 'image/jpeg',
        path: '/tmp/a.jpg',
      );

      const target = UndoAnimationTarget(
        itemId: 9,
        direction: SwipeDirection.down,
        token: 999,
      );
      expect(target.direction, equals(SwipeDirection.down));

      final UndoAction action = UndoMove(
        item: item,
        sourceParentPath: '/DCIM/Camera',
        targetFolder: 'Favorites',
        isNewFolder: true,
      );

      final summary = switch (action) {
        UndoTrash() => 'trash',
        UndoLike() => 'like',
        UndoKeep() => 'keep',
        UndoMove(:final targetFolder, :final isNewFolder) =>
          'move:$targetFolder:$isNewFolder',
      };
      expect(summary, equals('move:Favorites:true'));
    });

    test('wraps success and failure in ReliveResult', () {
      const ReliveResult<int> ok = ReliveSuccess<int>(7);
      const ReliveResult<int> err = ReliveFailure<int>(
        ReliveException(code: 'perm_denied', message: 'No access'),
      );

      expect(ok, isA<ReliveSuccess<int>>());
      expect(err, isA<ReliveFailure<int>>());
    });
  });
}
