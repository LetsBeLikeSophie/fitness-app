import 'package:supabase_flutter/supabase_flutter.dart';

import 'auth_service.dart';

/// AI가 글을 쓰지 못한 이유. [message]는 화면에 그대로 보인다
class PtWriterException implements Exception {
  const PtWriterException(this.message);
  final String message;
}

/// 종목마다 설명 글을 받는다. 열쇠는 보낸 목록의 순서. 시험에서는 바꿔 끼운다
Future<Map<int, String>> Function(List<Map<String, Object>> items) writeLogDescs = _write;

/// 서버의 write-pt-log 함수를 부른다. API 키는 서버에만 있고, 내용은 로그에 남기지 않는다
Future<Map<int, String>> _write(List<Map<String, Object>> items) async {
  if (!AuthService.enabled || !AuthService.isTrainerAccount) {
    throw const PtWriterException('선생님 계정으로 로그인해야 AI를 쓸 수 있어요');
  }
  try {
    final res = await Supabase.instance.client.functions
        .invoke('write-pt-log', body: {'items': items})
        .timeout(const Duration(seconds: 140));
    return {for (final x in (res.data as Map)['items'] as List) x['id'] as int: x['desc'] as String};
  } on FunctionException catch (e) {
    final code = e.details is Map ? (e.details as Map)['error'] : null;
    throw PtWriterException(switch (code) {
      'no_key' => 'AI 열쇠(API 키)가 아직 서버에 없어요',
      'bad_key' => 'AI 열쇠(API 키)를 다시 확인해 주세요',
      'busy' => 'AI가 지금 바빠요. 잠시 뒤 다시 눌러 주세요',
      'not_trainer' => '선생님 계정으로 로그인해야 AI를 쓸 수 있어요',
      _ => 'AI가 글을 쓰지 못했어요. 다시 눌러 주세요',
    });
  } catch (_) {
    throw const PtWriterException('AI가 글을 쓰지 못했어요. 인터넷을 확인하고 다시 눌러 주세요');
  }
}
