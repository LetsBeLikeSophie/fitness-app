import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fitness_app/main.dart';
import 'package:fitness_app/state/demo_state.dart';

import 'finders.dart';

void main() {
  for (final role in ['guest', 'user', 'trainer']) {
    for (final scale in [1.0, 2.0]) {
      testWidgets('의견 남기기는 도움·약관에 있고 맨 위 줄은 없다 ($role, 글씨 $scale배)', (tester) async {
        tester.view.physicalSize = const Size(390, 860);
        tester.view.devicePixelRatio = 1;
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        // 홈의 움직이는 운동 그림을 기다리지 않게
        tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(disableAnimations: true);
        addTearDown(tester.view.reset);
        addTearDown(tester.platformDispatcher.clearAllTestValues);
        demo.logout();
        demo.switchRole(role);
        demo.entered = true;
        demo.tab = 0;
        await tester.pumpWidget(const FitnessApp());
        await tester.pumpAndSettle();
        expect(findTextContaining('의견 남기기'), findsNothing);

        demo.update(() => demo.tab = 4);
        await tester.pumpAndSettle();
        final row = findText('테스트 버전 의견 남기기');
        await tester.scrollUntilVisible(row, 200, scrollable: find.byType(Scrollable).first);
        await tester.ensureVisible(row);
        await tester.pumpAndSettle();
        await tester.tap(row);
        await tester.pumpAndSettle();
        await tester.tap(findText('보내기'));
        await tester.pumpAndSettle();
        expect(findText('의견을 적어 주세요.'), findsOneWidget);
        // 창을 닫아도 오류가 없다
        demoNavigatorKey.currentState!.pop();
        await tester.pumpAndSettle();
        expect(findText('보내기'), findsNothing);
      });
    }
  }
}
