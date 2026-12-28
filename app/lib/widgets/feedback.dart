import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../state/demo_state.dart';
import 'common.dart';

/// 테스트용 임시 피드백 창구 (사용자 요청 2026-12-07). 내 정보 > 도움·약관에서 연다 (상사 의견 12/21).
/// Supabase feedback 표에 보내기만 하고, 읽기는 대시보드에서만. 이름·연락처는 받지 않는다
void showFeedbackSheet(BuildContext context) => showAppSheet<void>(context, builder: (_) => const _FeedbackForm());

class _FeedbackForm extends StatefulWidget {
  const _FeedbackForm();

  @override
  State<_FeedbackForm> createState() => _FeedbackFormState();
}

class _FeedbackFormState extends State<_FeedbackForm> {
  final controller = TextEditingController();
  bool sending = false;
  String? error;

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final text = controller.text.trim();
    if (text.isEmpty) {
      setState(() => error = '의견을 적어 주세요.');
      return;
    }
    setState(() {
      sending = true;
      error = null;
    });
    try {
      await Supabase.instance.client.from('feedback').insert({'screen': '내 정보', 'role': demo.role, 'message': text});
      if (!mounted) return;
      final messenger = ScaffoldMessenger.of(context);
      Navigator.pop(context);
      toastOn(messenger, '의견을 보냈어요. 고맙습니다!');
    } catch (_) {
      if (mounted) {
        setState(() {
          sending = false;
          error = '보내지 못했어요. 인터넷 연결을 확인하고 다시 눌러 주세요.';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const SheetTitle('의견 남기기'),
        // 여기서는 보던 화면을 알 수 없어 직접 적어 달라고 한다
        const Muted('어느 화면에서 그랬는지 함께 적어 주세요. 이름이나 연락처는 적지 않아도 돼요.'),
        TextField(
          controller: controller,
          autofocus: true,
          minLines: 3,
          maxLines: 6,
          maxLength: 2000,
          decoration: InputDecoration(hintText: '예: 식단 화면에서 버튼이 잘 안 보여요', error: fieldError(error)),
        ),
        AppButton(sending ? '보내는 중…' : '보내기', onPressed: sending ? null : _send),
      ]);
}
