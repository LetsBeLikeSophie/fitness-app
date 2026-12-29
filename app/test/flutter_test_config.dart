import 'dart:async';
import 'dart:convert';

import 'package:fitness_app/data/mock_data.dart';
import 'package:fitness_app/services/photo_picker.dart';
import 'package:fitness_app/state/demo_state.dart';

/// 모든 시험 파일 앞에서 한 번 돈다. '오늘'을 월요일 칸으로 고정해 시험 결과가 요일에 따라 바뀌지 않게 (리뷰 12/05 #2)
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  // 같은 월요일 날짜로. 내 기록 요일·달력이 이 날짜를 쓴다 (리뷰 12/10 #1)
  // 예시 일지 날짜가 이 날에서 거꾸로 정해지니 demo를 처음 쓰기 전에 둔다 (리뷰 12/29 #3)
  dateOverride = DateTime(2026, 12, 7);
  demo.todayOverride = 0;
  // 사진첩은 시험에서 열 수 없으니 1칸짜리 그림을 고른 것으로 한다
  pickMealPhoto = () async => testPhoto;
  await testMain();
}

final testPhoto = base64Decode('iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==');
