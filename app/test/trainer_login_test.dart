import 'package:fitness_app/main.dart';
import 'package:fitness_app/services/auth_service.dart';
import 'package:fitness_app/state/demo_state.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show AuthChangeEvent, Session, User;

import 'finders.dart';

Session _session({bool trainer = false, Map<String, dynamic> meta = const {}}) => Session(
      accessToken: 'test',
      tokenType: 'bearer',
      user: User(
        id: trainer ? 'trainer-id' : 'member-id',
        appMetadata: {'provider': 'kakao', if (trainer) 'role': 'trainer'},
        userMetadata: {'name': '현철', 'consented_at': '2026-12-11T02:56:00Z', ...meta},
        aud: 'authenticated',
        createdAt: '2026-11-11',
      ),
    );

/// 상사 의견 12/21: 임시 화면 전환을 없애고, 서버에 표시한 계정만 선생님으로 알아본다
void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    demo.switchRole('guest');
    demo.entered = true;
    demo.consented = false;
    demo.consentedAccounts.clear();
    demo.continueToGenerate = demo.continueToPtCode = false;
    AuthService.resetForTest();
  });
  tearDown(AuthService.resetForTest);

  Future<void> open(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1200, 2400);
    tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await tester.pumpWidget(const FitnessApp());
    await tester.pumpAndSettle();
  }

  void noSwitch() {
    expect(findText('임시 화면 전환'), findsNothing);
    expect(findText('선생님 화면'), findsNothing);
  }

  testWidgets('선생님으로 표시한 계정은 로그인하면 선생님 홈', (tester) async {
    await open(tester);
    noSwitch();
    // 루틴을 만들려다 로그인했어도 회원용 화면으로 가지 않는다
    demo.continueToGenerate = true;
    AuthService.onAuthChange(AuthChangeEvent.signedIn, _session(trainer: true));
    await tester.pumpAndSettle();
    expect(demo.role, 'trainer');
    expect(findText('안녕하세요, 선생님'), findsOneWidget);
    expect(demo.continueToGenerate, isFalse);
    noSwitch();
  });

  testWidgets('다른 계정은 회원 홈. 본인이 고칠 수 있는 칸에 선생님이라 적어도 회원', (tester) async {
    await open(tester);
    AuthService.onAuthChange(AuthChangeEvent.signedIn, _session(meta: {'role': 'trainer'}));
    await tester.pumpAndSettle();
    expect(demo.role, 'user');
    expect(findText('안녕하세요, 현철님'), findsOneWidget);
    noSwitch();
  });

  testWidgets('전에 전환으로 선생님 화면을 보던 폰: 회원 계정이면 회원으로, 로그인이 없으면 둘러보기로', (tester) async {
    demo.switchRole('trainer');
    await open(tester);
    AuthService.onAuthChange(AuthChangeEvent.initialSession, _session());
    AuthService.onServerUser(_session().user);
    await tester.pumpAndSettle();
    expect(demo.role, 'user');

    AuthService.resetForTest();
    demo.switchRole('trainer');
    await tester.pumpAndSettle();
    AuthService.onAuthChange(AuthChangeEvent.initialSession, null);
    await tester.pumpAndSettle();
    expect(demo.isGuest, isTrue);
    expect(findText('안녕하세요'), findsOneWidget);
    noSwitch();
  });

  testWidgets('로그인해 둔 회원 계정이 선생님으로 바뀌면 화면도 바뀌고, PT 회원은 그대로', (tester) async {
    demo.switchRole('member');
    await open(tester);
    AuthService.onAuthChange(AuthChangeEvent.initialSession, _session());
    await tester.pumpAndSettle();
    expect(demo.role, 'member');
    AuthService.onAuthChange(AuthChangeEvent.tokenRefreshed, _session(trainer: true));
    await tester.pumpAndSettle();
    expect(findText('안녕하세요, 선생님'), findsOneWidget);
  });

  for (final scale in [1.0, 2.0]) {
    testWidgets('선생님 계정은 내 정보에서 회원 화면으로 바꿔 보고 돌아온다 (글씨 $scale배)', (tester) async {
      await open(tester);
      tester.view.physicalSize = const Size(390, 860);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      AuthService.onAuthChange(AuthChangeEvent.signedIn, _session(trainer: true));
      await tester.pumpAndSettle();

      Future<void> pick(String name) async {
        demo.update(() => demo.tab = 4);
        await tester.pumpAndSettle();
        await tester.ensureVisible(findText(name).last);
        await tester.tap(findText(name).last);
        await tester.pumpAndSettle();
      }

      await pick('일반 회원');
      expect(demo.role, 'user');
      expect(demo.tab, 0);
      expect(findText('안녕하세요, 현철님'), findsOneWidget);

      // 새로고침하거나 로그인이 갱신돼도 보던 화면 그대로
      await demo.save();
      demo.trainerSeesMember = false;
      await demo.load();
      expect(demo.trainerSeesMember, isTrue);
      // 폰에 저장된 옛 계정 정보에는 선생님 표시가 없을 수 있다
      AuthService.onAuthChange(AuthChangeEvent.initialSession, _session());
      expect(demo.trainerSeesMember, isTrue);
      AuthService.onServerUser(_session(trainer: true).user);
      AuthService.onAuthChange(AuthChangeEvent.tokenRefreshed, _session(trainer: true));
      await tester.pumpAndSettle();
      expect(demo.role, 'user');

      await pick('PT 회원');
      expect(demo.role, 'member');
      await pick('선생님');
      expect(demo.role, 'trainer');
      expect(demo.trainerSeesMember, isFalse);
      expect(findText('안녕하세요, 선생님'), findsOneWidget);
    });
  }

  testWidgets('다른 회원의 내 정보에는 화면 바꿔 보기가 없고, 선생님 표시를 빼면 회원으로 남는다', (tester) async {
    await open(tester);
    AuthService.onAuthChange(AuthChangeEvent.signedIn, _session());
    demo.update(() => demo.tab = 4);
    await tester.pumpAndSettle();
    expect(findText('내 정보'), findsWidgets);
    expect(findText('화면 바꿔 보기'), findsNothing);
    demo.trainerSeesMember = true;
    AuthService.onAuthChange(AuthChangeEvent.tokenRefreshed, _session());
    await tester.pumpAndSettle();
    expect(demo.trainerSeesMember, isFalse);
    expect(demo.role, 'user');
  });
}
