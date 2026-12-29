import 'package:fitness_app/main.dart';
import 'package:fitness_app/routes.dart';
import 'package:fitness_app/services/photo_picker.dart';
import 'package:fitness_app/state/demo_state.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'finders.dart';
import 'flutter_test_config.dart';

/// 식단 올리기에서 진짜 사진첩으로 사진 고르기 (사용자 요청 2026-12-27)
void main() {
  final savedPicker = pickMealPhoto;
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    demo.logout();
    demo.switchRole('user');
  });
  tearDown(() {
    pickMealPhoto = savedPicker;
    demo.logout();
  });

  Future<void> open(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1200, 6000);
    addTearDown(tester.view.reset);
    // 창 뒤에 보이는 홈의 운동 그림을 멈춰 둔다
    tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await tester.pumpWidget(const FitnessApp());
    demoNavigatorKey.currentState!.pushNamed(Routes.mealPost);
    await tester.pumpAndSettle();
  }

  Future<void> tapText(WidgetTester tester, String text) async {
    await tester.tap(findText(text));
    await tester.pumpAndSettle();
  }

  testWidgets('사진첩을 고르지 않고 닫으면 선택되지 않는다', (tester) async {
    var opened = 0;
    pickMealPhoto = () async {
      opened++;
      return null;
    };
    await open(tester);
    await tapText(tester, '눌러서 사진 선택');
    expect(opened, 1);
    expect(findText('눌러서 사진 선택'), findsOneWidget);
    expect(findTextContaining('사진이 선택됐어요'), findsNothing);
    expect(findText('사진 빼기'), findsNothing);
  });

  testWidgets('고른 사진이 보이고, 바꾸다 닫으면 전 사진이 남는다', (tester) async {
    await open(tester);
    await tapText(tester, '눌러서 사진 선택');
    expect(find.byType(Image), findsOneWidget);
    pickMealPhoto = () async => null;
    await tapText(tester, '사진이 선택됐어요 · 눌러서 바꾸기');
    expect(find.byType(Image), findsOneWidget);
    expect(findText('사진을 바꿨어요'), findsNothing);
    await tapText(tester, '사진 빼기');
    expect(find.byType(Image), findsNothing);
  });

  testWidgets('사진첩을 열지 못하면 까닭을 알린다', (tester) async {
    pickMealPhoto = () async => throw const PhotoPickError('사진을 불러오지 못했어요. 다시 골라 주세요');
    await open(tester);
    await tapText(tester, '눌러서 사진 선택');
    expect(findText('사진을 불러오지 못했어요. 다시 골라 주세요'), findsOneWidget);
    expect(findText('눌러서 사진 선택'), findsOneWidget);
  });

  testWidgets('올린 사진이 답변 화면에도 보이고, 폰 저장값에는 들어가지 않는다', (tester) async {
    await open(tester);
    await tapText(tester, '눌러서 사진 선택');
    await tester.tap(findText('올리기'));
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    expect(findText('AI 답변'), findsWidgets);
    expect(find.byType(Image), findsOneWidget);
    expect(demo.mealPosts.first.photo, testPhoto, reason: '답변을 받은 뒤에도 남는다');
    expect(demo.mealPosts.first.toJson().containsKey('photo'), isFalse);
  });
}
