import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:relive/core/l10n/app_language.dart';
import 'package:relive/core/model/app_stats.dart';
import 'package:relive/core/model/relive_result.dart';
import 'package:relive/core/platform/permissions_channel.dart';
import 'package:relive/core/preferences/preferences_service.dart';
import 'package:relive/core/theme/app_theme.dart';
import 'package:relive/features/settings/language_screen.dart';
import 'package:relive/features/settings/settings_controller.dart';
import 'package:relive/features/settings/settings_screen.dart';
import 'package:relive/features/settings/welcome_screen.dart';
import 'package:relive/l10n/app_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakePermissionsService implements PermissionsPlatformService {
  PermissionSnapshot snapshot = const PermissionSnapshot();
  final List<String> openedUrls = <String>[];

  @override
  Future<ReliveResult<PermissionSnapshot>> checkPermissions() async =>
      ReliveSuccess<PermissionSnapshot>(snapshot);

  @override
  Future<ReliveResult<bool>> openUrl(String url) async {
    openedUrls.add(url);
    return const ReliveSuccess<bool>(true);
  }

  @override
  Future<ReliveResult<void>> presentLimitedLibraryPicker() async =>
      const ReliveSuccess<void>(null);

  @override
  Future<ReliveResult<bool>> requestManageStorage() async {
    snapshot = PermissionSnapshot(
      hasFullAccess: snapshot.hasFullAccess,
      hasLimitedAccess: snapshot.hasLimitedAccess,
      hasManageStorage: true,
    );
    return const ReliveSuccess<bool>(true);
  }

  @override
  Future<ReliveResult<PermissionSnapshot>> requestMediaPermissions() async {
    snapshot = PermissionSnapshot(
      hasFullAccess: true,
      hasLimitedAccess: false,
      hasManageStorage: snapshot.hasManageStorage,
    );
    return ReliveSuccess<PermissionSnapshot>(snapshot);
  }
}

void main() {
  test('SettingsController clamps batchSize and releases only kept photos',
      () async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final prefs = await SharedPreferences.getInstance();
    final preferences = PreferencesService(
      prefs,
      platformLocale: const Locale('en'),
    );

    await preferences.setProcessedIds(<int>{1, 2, 3, 4, 5});
    await preferences.setLikedIds(<int>{2});
    await preferences.setPendingTrashIds(<int>{3});
    await preferences.setMovedIds(<int>{4});
    await preferences.setStats(
      const AppStats(processed: 5, trashed: 1, skipped: 2),
    );

    final controller = SettingsController(preferences);
    await controller.setBatchSize(99);
    expect(controller.state.batchSize, equals(30));
    await controller.setBatchSize(3);
    expect(controller.state.batchSize, equals(10));

    await controller.releaseKeptPhotos();
    expect(preferences.processedIds, equals(<int>{2, 3, 4}));
    expect(preferences.stats.processed, equals(3));
    expect(preferences.stats.skipped, equals(0));
    controller.dispose();
  });

  testWidgets('SettingsScreen hides avatar selector for Arabic and updates toggles',
      (tester) async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final prefs = await SharedPreferences.getInstance();
    final preferences = PreferencesService(
      prefs,
      platformLocale: const Locale('en'),
    );
    final controller = SettingsController(preferences);

    var languageTapped = false;
    await tester.pumpWidget(
      ListenableBuilder(
        listenable: preferences,
        builder: (context, _) {
          return MaterialApp(
            theme: AppTheme.light,
            locale: preferences.language.toSupportedLocale(
              AppLocalizations.supportedLocales,
            ),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: SettingsScreen(
              controller: controller,
              onLanguageTap: () => languageTapped = true,
            ),
          );
        },
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Assistant Avatar'), findsOneWidget);

    await tester.tap(find.text('English'));
    await tester.pump();
    expect(languageTapped, isTrue);

    await controller.setLanguage(AppLanguage.arabic);
    await tester.pumpAndSettle();

    expect(find.text('Assistant Avatar'), findsNothing);
    expect(controller.state.avatarType, equals('boy'));
    controller.dispose();
  });

  testWidgets('LanguageScreen selects language and invokes onBack',
      (tester) async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final prefs = await SharedPreferences.getInstance();
    final preferences = PreferencesService(
      prefs,
      platformLocale: const Locale('en'),
    );
    final controller = SettingsController(preferences);
    var backed = false;

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        locale: const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: LanguageScreen(
          controller: controller,
          onBack: () => backed = true,
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('简体中文'));
    await tester.pumpAndSettle();

    expect(controller.state.language, equals(AppLanguage.simplifiedChinese));
    expect(backed, isTrue);
    controller.dispose();
  });

  testWidgets('WelcomeScreen completes 5-step onboarding with gates',
      (tester) async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final prefs = await SharedPreferences.getInstance();
    final preferences = PreferencesService(
      prefs,
      platformLocale: const Locale('en'),
    );
    final controller = SettingsController(preferences);
    final permissions = _FakePermissionsService();
    var finished = false;

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        locale: const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: WelcomeScreen(
          controller: controller,
          permissionsService: permissions,
          onFinish: () => finished = true,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Welcome to Relive'), findsOneWidget);
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();

    expect(find.text('Choose Language'), findsOneWidget);
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();

    expect(find.text('Terms & Privacy'), findsOneWidget);
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    expect(find.text('Terms & Privacy'), findsOneWidget);

    await tester.tap(find.byType(Checkbox));
    await tester.pump();
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();

    expect(find.text('Photo Access'), findsOneWidget);
    await tester.tap(find.text('Grant Permission'));
    await tester.pumpAndSettle();

    expect(find.text('Manage Files Permission'), findsAtLeastNWidgets(1));
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();

    expect(find.text('Ready to Relive'), findsOneWidget);
    await tester.tap(find.text('Get Started'));
    await tester.pumpAndSettle();

    expect(finished, isTrue);
    expect(preferences.isOnboardingCompleted, isTrue);
    controller.dispose();
  });
}
