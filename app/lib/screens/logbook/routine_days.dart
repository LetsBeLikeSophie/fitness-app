import 'package:flutter/material.dart';

import '../../data/exercise_match.dart';
import '../../logic/log_memo.dart';
import '../../data/mock_data.dart';
import '../../logic/pt_routine.dart';
import '../../routes.dart';
import '../../state/demo_state.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common.dart';

/// 실제 선생님 계정에서 일지·루틴을 보낸 뒤의 알림 (리뷰 12/30 #5)
const savedHereNote = '앱에 저장했어요. 아직 회원 폰으로는 가지 않아요. 카톡용으로 복사해 보내 주세요';

/// 개인운동 하루: '월요일 (12/28) 등 + 어깨'와 운동 줄. 선생님과 회원 화면이 같이 쓴다
class RoutineDayView extends StatelessWidget {
  const RoutineDayView(this.day, {super.key, this.onTap});
  final RoutineDay day;

  /// 선생님이 고칠 때. 없으면 운동 설명을 연다
  final ValueChanged<int>? onTap;

  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Padding(padding: const EdgeInsets.only(top: AppSpace.m), child: WordText(day.title, style: AppText.bodyStrong)),
        if (day.items.isEmpty) const Muted('넣은 운동이 없어요', bottom: 0),
        for (final (at, size) in groupsOf(day.items.length, (i) => day.items[i].linked))
          if (size > 1)
            SuperSetGroup('${superSetLabel(size)} · 쉬지 않고 이어서', inCard: true, children: [for (var i = at; i < at + size; i++) _row(context, i)])
          else
            _row(context, at),
      ]);

  Widget _row(BuildContext context, int i) {
    final x = day.items[i];
    final known = matchExercise(x.name);
    final open = onTap != null ? () => onTap!(i) : (known == null ? null : () => Navigator.pushNamed(context, Routes.exerciseDetail, arguments: known.name));
    return LineRow(
      onTap: open,
      showArrow: open != null,
      left: Row(children: [
        ExerciseThumb(x.name),
        const SizedBox(width: AppSpace.sPlus),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            WordText(x.name),
            Muted(doseLines(x.records, kakao: true).join(', '), bottom: 0),
          ]),
        ),
      ]),
    );
  }
}

/// 선생님 홈과 회원·일지에서 루틴 짜기로 가는 카드
class RoutineEntryCard extends StatelessWidget {
  const RoutineEntryCard({super.key});

  @override
  Widget build(BuildContext context) => AppCard(
        showArrow: true,
        onTap: () => Navigator.pushNamed(context, Routes.routineWrite),
        child: const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          WordText('개인운동 루틴 짜기', style: AppText.bodyStrong),
          Muted('배운 운동으로 회원님의 일주일 루틴을 짜요', bottom: 0),
        ]),
      );
}

/// 회원 PT 탭의 '개인운동' 칸: 선생님이 보낸 루틴. 오늘이 든 주를 먼저 펼친다 (리뷰 12/30 #3)
class MemberRoutineView extends StatelessWidget {
  /// 값이 바뀌면 다시 그려지게 일부러 const가 아니다
  // ignore: prefer_const_constructors_in_immutables
  MemberRoutineView({super.key});

  @override
  Widget build(BuildContext context) {
    final sent = [...?demo.sentRoutines[demo.memberName]?.values]..sort((a, b) => b.week.compareTo(a.week));
    final thisWeek = routineWeek(next: false), nextWeek = routineWeek(next: true);
    final now = sent.where((r) => r.week == thisWeek).firstOrNull;
    if (now != null) sent..remove(now)..insert(0, now);
    if (sent.isEmpty) return const AppCard(child: WordText('아직 받은 개인운동 루틴이 없어요. 선생님이 보내면 여기에 보여요.'));
    Widget body(PtRoutine r) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          for (final d in r.days)
            if (d.items.isNotEmpty) RoutineDayView(d),
          if (r.caution.isNotEmpty) WarningBox(r.caution, caution: true),
          if (r.notice.isNotEmpty) Padding(padding: const EdgeInsets.only(top: AppSpace.m), child: WordText(r.notice)),
        ]);
    String title(PtRoutine r) => '${r.week == thisWeek ? '이번 주 · ' : r.week == nextWeek ? '다음 주 · ' : ''}${r.week.month}월 ${r.week.day}일 주 개인운동';
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const Muted('수업이 없는 날 혼자 하는 운동이에요. 운동을 누르면 하는 방법을 볼 수 있어요.'),
      AppCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [WordText(title(sent.first), style: AppText.title), body(sent.first)])),
      for (final r in sent.skip(1)) FoldTile(title: Text(title(r)), children: [body(r)]),
    ]);
  }
}
