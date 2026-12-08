import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:relive/core/theme/app_theme.dart';
import 'package:relive/core/ui/full_screen_image_viewer.dart';
import 'package:relive/core/ui/relive_button.dart';
import 'package:relive/core/ui/relive_confetti.dart';
import 'package:relive/core/ui/relive_rolling_text.dart';
import 'package:relive/core/ui/relive_slider.dart';
import 'package:relive/core/ui/relive_toggle.dart';

void main() {
  testWidgets('ReliveToggle toggles value when tapped', (tester) async {
    var toggledValue = false;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(
          body: StatefulBuilder(
            builder: (context, setState) {
              return ReliveToggle(
                value: toggledValue,
                semanticsLabel: 'Dark Theme',
                onChanged: (next) {
                  setState(() => toggledValue = next);
                },
              );
            },
          ),
        ),
      ),
    );

    await tester.tap(find.byType(ReliveToggle));
    await tester.pumpAndSettle();
    expect(toggledValue, isTrue);

    await tester.tap(find.byType(ReliveToggle));
    await tester.pumpAndSettle();
    expect(toggledValue, isFalse);
  });

  testWidgets('ReliveSlider snaps to discrete steps on tap', (tester) async {
    var sliderValue = 10.0;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 300,
              child: ReliveSlider(
                value: sliderValue,
                min: 10,
                max: 30,
                steps: 19,
                onChanged: (next) => sliderValue = next,
              ),
            ),
          ),
        ),
      ),
    );

    final box = tester.getRect(find.byType(ReliveSlider));
    await tester.tapAt(Offset(box.right - 2, box.center.dy));
    await tester.pump();
    expect(sliderValue.round(), equals(30));
  });

  testWidgets('ReliveButton, ReliveRollingText, Confetti, and Viewer render',
      (tester) async {
    var pressed = false;
    var dismissed = false;

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(
          body: Stack(
            children: <Widget>[
              Column(
                children: <Widget>[
                  ReliveButton(
                    onTap: () => pressed = true,
                    child: const Text('Action'),
                  ),
                  ReliveRollingText(
                    targetValue: 42,
                    shouldAnimate: false,
                    format: (v) => v.round().toString(),
                  ),
                ],
              ),
              const Positioned.fill(
                child: ReliveConfetti(intensity: 20, hapticsEnabled: false),
              ),
              Positioned.fill(
                child: FullScreenImageViewer(
                  onDismiss: () => dismissed = true,
                  child: const SizedBox(width: 100, height: 100),
                ),
              ),
            ],
          ),
        ),
      ),
    );

    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text('42'), findsOneWidget);

    await tester.tap(find.byType(FullScreenImageViewer));
    expect(dismissed, isTrue);
    expect(pressed, isFalse);
  });
}
