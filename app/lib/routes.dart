// 화면마다 새 인스턴스를 만들어야 데모 상태가 바뀔 때 다시 그려진다.
// ignore_for_file: prefer_const_constructors

import 'package:flutter/material.dart';

import 'screens/exercise.dart';
import 'screens/logbook.dart';
import 'screens/main_shell.dart';
import 'screens/meal.dart';
import 'screens/meal_entry.dart';
import 'screens/onboarding.dart';
import 'screens/profile.dart';
import 'screens/pt_booking.dart';
import 'screens/records.dart';
import 'screens/session.dart';
import 'theme/app_theme.dart';
import 'widgets/common.dart';

/// 화면 주소. 주석의 S번호는 기획서 3번 화면 목록과 같다.
class Routes {
  static const start = '/'; // S01
  static const body = '/body'; // S02
  static const condition = '/condition'; // S03
  static const condition2 = '/condition/food-body'; // S03-2
  static const result = '/result'; // S04
  static const login = '/login'; // S05
  static const consent = '/consent'; // S05-1
  static const generate = '/generate'; // S06
  static const main = '/main'; // S07, S08, S11, S12/S13/S18, S15 (하단 탭)
  static const mealPost = '/meal/post'; // S09
  static const mealEntry = '/meal/entry'; // S08 '먹었어요' 직접 입력
  static const mealReply = '/meal/reply'; // S10
  static const logDetail = '/log/detail'; // S14
  static const ptCode = '/pt-code'; // S16
  static const subscribe = '/subscribe'; // S17
  static const logWrite = '/log/write'; // S19
  static const records = '/records'; // S20
  static const exercisePick = '/exercise/pick'; // S21
  static const exerciseDetail = '/exercise/detail'; // S22
  static const session = '/workout/session'; // S23
  static const ptBooking = '/pt/booking'; // S24 수업 예약 (연습용)
  static const ptSchedule = '/pt/schedule'; // S25 수업 일정 (연습용)
  static const routineWrite = '/routine/write'; // S26 개인운동 루틴 짜기 (선생님)
  static const classWrite = '/class/write'; // S27 수업루틴 짜기 (선생님)

  /// 보던 화면을 떠나지 않고 아래에서 올라오는 창으로 여는 화면과 창 높이(화면 대비).
  /// 잠깐 보거나 한 가지만 하고 돌아오는 화면이 여기에 든다. 부르는 쪽은 그대로 pushNamed를 쓴다
  static const _sheets = <String, double>{
    login: .8,
    generate: .8,
    mealPost: .92,
    mealEntry: .94,
    mealReply: .92,
    ptCode: .7,
    subscribe: .85,
    exerciseDetail: .92,
    exercisePick: .94,
  };

  /// 처음 입력할 때는 단계 화면, 내 정보에서 하나만 고칠 때(arguments: 'edit')는 창
  static const _editSheets = {body, condition, condition2};

  static Route<dynamic>? onGenerate(RouteSettings settings) {
    final builder = _screens[settings.name];
    if (builder == null) return null;
    final height = _editSheets.contains(settings.name) && settings.arguments == 'edit' ? .92 : _sheets[settings.name];
    if (height == null) return MaterialPageRoute<dynamic>(settings: settings, builder: builder);
    return ModalBottomSheetRoute<dynamic>(
      settings: settings,
      isScrollControlled: true,
      useSafeArea: true,
      // 끌어서 닫으면 '쓰던 내용을 지울까요?'를 건너뛰어서, 닫기 버튼과 창 밖 누르기로만 닫는다
      enableDrag: false,
      clipBehavior: Clip.antiAlias,
      backgroundColor: AppColors.background,
      builder: (context) => FractionallySizedBox(
        // 큰 글씨에서는 높이를 다 쓴다
        heightFactor: isLargeText(context) ? .94 : height,
        child: ScaffoldMessenger(child: SheetScope(child: Builder(builder: builder))),
      ),
    );
  }

  static final _screens = <String, WidgetBuilder>{
    start: (_) => watch(() => StartScreen()),
    body: (_) => watch(() => BodyInfoScreen()),
    condition: (_) => watch(() => ConditionScreen()),
    condition2: (_) => watch(() => FoodBodyScreen()),
    result: (_) => watch(() => ResultScreen()),
    login: (_) => watch(() => LoginScreen()),
    consent: (_) => watch(() => ConsentScreen()),
    generate: (_) => watch(() => GenerateScreen()),
    main: (_) => watch(() => MainShell()),
    mealEntry: (_) => watch(() => MealEntryScreen()),
    mealPost: (_) => watch(() => MealPostScreen()),
    mealReply: (_) => watch(() => MealReplyScreen()),
    logDetail: (_) => watch(() => LogDetailScreen()),
    ptCode: (_) => watch(() => PtCodeScreen()),
    subscribe: (_) => watch(() => SubscribeScreen()),
    logWrite: (_) => watch(() => LogWriteScreen()),
    records: (_) => watch(() => RecordsScreen()),
    exercisePick: (_) => watch(() => ExercisePickerScreen()),
    exerciseDetail: (_) => watch(() => ExerciseDetailScreen()),
    session: (_) => watch(() => WorkoutSessionScreen()),
    ptBooking: (_) => watch(() => PtBookingScreen()),
    ptSchedule: (_) => watch(() => PtScheduleScreen()),
    routineWrite: (_) => watch(() => RoutineWriteScreen()),
    classWrite: (_) => watch(() => ClassWriteScreen()),
  };
}
