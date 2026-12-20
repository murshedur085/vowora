import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vowora/main.dart';
import 'package:vowora/screens/auth/login_screen.dart';
import 'package:vowora/screens/intro_screen.dart';
import 'package:vowora/screens/splash/splash_screen.dart';
import 'package:vowora/widgets/vowora_access_layout.dart';

void main() {
  for (final size in [
    const Size(320, 568),
    const Size(390, 844),
    const Size(844, 390),
    const Size(1280, 800),
  ]) {
    testWidgets(
      'startup at $size shows the brand immediately and opens login',
      (tester) async {
        SharedPreferences.setMockInitialValues({});
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = size;
        addTearDown(tester.view.resetDevicePixelRatio);
        addTearDown(tester.view.resetPhysicalSize);
        await tester.pumpWidget(const VoworaApp());
        final intro = find.byType(IntroScreen);
        final artwork = find.descendant(
          of: intro,
          matching: find.byType(Image),
        );
        final brand = find.descendant(of: intro, matching: find.text('VOWORA'));
        final fade = find
            .ancestor(of: brand, matching: find.byType(FadeTransition))
            .first;
        expect(find.byType(VoworaStartupLayout), findsOneWidget);
        expect(find.byType(SplashScreen, skipOffstage: false), findsNothing);
        expect(brand, findsOneWidget);
        expect(
          tester.widget<FadeTransition>(fade).opacity.value,
          greaterThan(0),
        );
        final photoRect = tester.getRect(artwork);
        final brandRect = tester.getRect(brand);
        if (size.width > size.height * 1.2) {
          expect(brandRect.left, greaterThanOrEqualTo(photoRect.right));
        } else {
          expect(brandRect.top, greaterThanOrEqualTo(photoRect.bottom));
        }
        await tester.pump(const Duration(milliseconds: 650));
        await tester.pump(const Duration(seconds: 4));
        await tester.pumpAndSettle();
        expect(find.byType(LoginScreen), findsOneWidget);
      },
    );
  }
}
