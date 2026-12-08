import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:relive/app/app_dependencies.dart';
import 'package:relive/app/relive_app.dart';
import 'package:relive/core/l10n/app_language.dart';
import 'package:relive/core/model/media_item.dart';
import 'package:relive/core/model/relive_result.dart';
import 'package:relive/core/platform/media_analysis_channel.dart';
import 'package:relive/core/platform/media_library_channel.dart';
import 'package:relive/core/platform/media_processing_channel.dart';
import 'package:relive/core/platform/permissions_channel.dart';
import 'package:relive/core/preferences/preferences_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _StubPermissions implements PermissionsPlatformService {
  @override
  Future<ReliveResult<PermissionSnapshot>> checkPermissions() async =>
      const ReliveSuccess<PermissionSnapshot>(PermissionSnapshot());

  @override
  Future<ReliveResult<void>> presentLimitedLibraryPicker() async =>
      const ReliveSuccess<void>(null);

  @override
  Future<ReliveResult<bool>> requestManageStorage() async =>
      const ReliveSuccess<bool>(false);

  @override
  Future<ReliveResult<PermissionSnapshot>> requestMediaPermissions() async =>
      const ReliveSuccess<PermissionSnapshot>(PermissionSnapshot());

  @override
  Future<ReliveResult<bool>> openUrl(String url) async =>
      const ReliveSuccess<bool>(true);
}

class _StubMediaLibrary implements MediaLibraryPlatformService {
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
      const ReliveSuccess<List<MediaItem>>(<MediaItem>[]);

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

class _StubMediaAnalysis implements MediaAnalysisPlatformService {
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

class _StubMediaProcessing implements MediaProcessingPlatformService {
  final StreamController<CompressionProgressEvent> _controller =
      StreamController<CompressionProgressEvent>.broadcast();

  @override
  Future<ReliveResult<CompressedMediaOutput>> compressImage({
    required MediaItem item,
    required int maxSizePx,
    required int quality,
  }) async =>
      ReliveSuccess<CompressedMediaOutput>(
        CompressedMediaOutput(uri: item.uri, outputSizeBytes: item.size),
      );

  @override
  Future<ReliveResult<CompressedMediaOutput>> compressVideo({
    required MediaItem item,
    required int targetVideoBitrate,
  }) async =>
      ReliveSuccess<CompressedMediaOutput>(
        CompressedMediaOutput(uri: item.uri, outputSizeBytes: item.size),
      );

  @override
  Stream<CompressionProgressEvent> get progressStream => _controller.stream;
}

void main() {
  testWidgets('renders localized app name and slogan in English', (
    tester,
  ) async {
    await tester.pumpWidget(const ReliveApp(locale: Locale('en')));
    await tester.pumpAndSettle();

    expect(find.text('Relive'), findsOneWidget);
    expect(find.text('Privacy-first Photo Organizer'), findsOneWidget);
  });

  testWidgets('renders localized app name and slogan in Simplified Chinese', (
    tester,
  ) async {
    await tester.pumpWidget(const ReliveApp(locale: Locale('zh')));
    await tester.pumpAndSettle();

    expect(find.text('Relive'), findsOneWidget);
    expect(find.text('隐私至上的本地相册整理'), findsOneWidget);
  });

  testWidgets('updates locale and theme dynamically from PreferencesService', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final prefs = await SharedPreferences.getInstance();
    final preferencesService = PreferencesService(
      prefs,
      platformLocale: const Locale('en'),
    );
    final dependencies = await AppDependencies.create(
      preferences: preferencesService,
      permissions: _StubPermissions(),
      mediaLibraryPlatform: _StubMediaLibrary(),
      mediaAnalysisPlatform: _StubMediaAnalysis(),
      mediaProcessingPlatform: _StubMediaProcessing(),
    );

    await tester.pumpWidget(
      ReliveApp(
        dependencies: dependencies,
        splashDuration: Duration.zero,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Welcome to Relive'), findsOneWidget);
    var materialApp = tester.widget<MaterialApp>(find.byType(MaterialApp));
    expect(materialApp.themeMode, equals(ThemeMode.light));

    await preferencesService.setLanguage(AppLanguage.simplifiedChinese);
    await preferencesService.setDarkThemeEnabled(true);
    await tester.pumpAndSettle();

    expect(find.text('欢迎使用 Relive'), findsOneWidget);
    materialApp = tester.widget<MaterialApp>(find.byType(MaterialApp));
    expect(materialApp.themeMode, equals(ThemeMode.dark));
  });

  testWidgets('navigates from splash to shell tabs when onboarding completed',
      (tester) async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final prefs = await SharedPreferences.getInstance();
    final preferencesService = PreferencesService(
      prefs,
      platformLocale: const Locale('en'),
    );
    await preferencesService.setOnboardingCompleted(true);
    final dependencies = await AppDependencies.create(
      preferences: preferencesService,
      permissions: _StubPermissions(),
      mediaLibraryPlatform: _StubMediaLibrary(),
      mediaAnalysisPlatform: _StubMediaAnalysis(),
      mediaProcessingPlatform: _StubMediaProcessing(),
    );

    await tester.pumpWidget(
      ReliveApp(
        dependencies: dependencies,
        splashDuration: const Duration(milliseconds: 50),
      ),
    );
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pumpAndSettle();

    expect(find.text('Organize'), findsWidgets);

    await tester.tap(find.text('Stats'));
    await tester.pumpAndSettle();
    expect(find.text('Shooting Stats'), findsOneWidget);

    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    expect(find.text('Language'), findsOneWidget);
  });
}
