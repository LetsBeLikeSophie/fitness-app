import 'dart:io';
import 'dart:ui' as ui;

import 'package:fitness_app/config.dart';
import 'package:fitness_app/data/exercise_pictures.dart';
import 'package:fitness_app/data/exercises.dart';
import 'package:fitness_app/theme/app_theme.dart';
import 'package:fitness_app/widgets/exercise_figure.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// 움직이는 운동 그림 (사용자 요청 2026-12-30)
void main() {
  test('목록과 그림 파일이 서로 빠짐없이 맞는다', () {
    final files = Directory('assets/figures').listSync().map((f) => f.uri.pathSegments.last).where((n) => n.endsWith('.webp')).toSet();
    expect(files, {for (final id in exercisePictures) '$id.webp'});
    for (final id in exercisePictures) {
      expect(exerciseById(id), isNotNull, reason: id);
    }
    expect(exercisePictures, {for (final e in exercises) e.id}); // 71개 모두
  });

  test('모든 그림이 300px이고 움직인다', () async {
    for (final id in exercisePictures) {
      final codec = await ui.instantiateImageCodec(File('assets/figures/$id.webp').readAsBytesSync());
      final frame = (await codec.getNextFrame()).image;
      expect((frame.width, frame.height), (300, 300), reason: id);
      expect(codec.frameCount, greaterThan(10), reason: id);
      codec.dispose();
    }
  });

  testWidgets('그림이 있으면 정한 배경색 위에, 없으면 앱에서 그린 그림이 나온다', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: Row(children: [ExerciseFigureView('bench'), ExerciseFigureView('nopicture')])));
    final picture = find.byWidgetPredicate((w) => w is ExerciseFigureView && w.id == 'bench');
    final drawn = find.byWidgetPredicate((w) => w is ExerciseFigureView && w.id == 'nopicture');
    expect(find.descendant(of: picture, matching: find.byType(Image)), findsOneWidget);
    expect(find.descendant(of: drawn, matching: find.byType(Image)), findsNothing);
    final box = tester.widget<Container>(find.descendant(of: picture, matching: find.byType(Container)));
    expect((box.decoration! as BoxDecoration).color, AppColors.figureBackground);
  });

  test('출처 문구에 라이선스와 고친 내용이 들어 있다', () {
    expect(AppConfig.figureCredit, startsWith('Exercise animations by OpenReps (CC BY 4.0), resized and edited'));
    expect(AppConfig.figureCreditUrl, 'https://github.com/murillowelsi/openreps');
  });
}
