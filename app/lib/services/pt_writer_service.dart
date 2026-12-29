import 'package:supabase_flutter/supabase_flutter.dart';

import 'auth_service.dart';

/// AI가 글을 쓰지 못한 이유. [message]는 화면에 그대로 보인다
class PtWriterException implements Exception {
  const PtWriterException(this.message);
  final String message;
}

/// 종목마다 설명 글을 받는다. 열쇠는 보낸 목록의 순서. 시험에서는 바꿔 끼운다
Future<Map<int, String>> Function(List<Map<String, Object>> items) writeLogDescs = _write;

/// 일주일 개인운동 루틴을 받는다. 시험에서는 바꿔 끼운다
Future<Map<String, dynamic>> Function(Map<String, Object> request) writeRoutine =
    (request) async => (await _call('write-pt-routine', request, '루틴을 짜지')).cast<String, dynamic>();

/// 수업루틴을 받는다. 같은 서버 함수가 kind로 나눈다. 시험에서는 바꿔 끼운다
Future<Map<String, dynamic>> Function(Map<String, Object> request) writeClassRoutine =
    (request) async => (await _call('write-pt-routine', request, '수업루틴을 짜지')).cast<String, dynamic>();

Future<Map<int, String>> _write(List<Map<String, Object>> items) async {
  final data = await _call('write-pt-log', {'items': items}, '글을 쓰지');
  return {for (final x in data['items'] as List) x['id'] as int: x['desc'] as String};
}

/// 서버 함수를 부른다. API 키는 서버에만 있고, 내용은 로그에 남기지 않는다. [cannot]은 '글을 쓰지'처럼 못 한 일
Future<Map> _call(String name, Map<String, Object> body, String cannot) async {
  if (!AuthService.enabled || !AuthService.isTrainerAccount) {
    throw const PtWriterException('선생님 계정으로 로그인해야 AI를 쓸 수 있어요');
  }
  try {
    final res = await Supabase.instance.client.functions.invoke(name, body: body).timeout(const Duration(seconds: 140));
    return res.data as Map;
  } on FunctionException catch (e) {
    final code = e.details is Map ? (e.details as Map)['error'] : null;
    throw PtWriterException(switch (code) {
      'no_key' => 'AI 열쇠(API 키)가 아직 서버에 없어요',
      'bad_key' => 'AI 열쇠(API 키)를 다시 확인해 주세요',
      'busy' => 'AI가 지금 바빠요. 잠시 뒤 다시 눌러 주세요',
      'not_trainer' => '선생님 계정으로 로그인해야 AI를 쓸 수 있어요',
      _ => 'AI가 $cannot 못했어요. 다시 눌러 주세요',
    });
  } catch (_) {
    throw PtWriterException('AI가 $cannot 못했어요. 인터넷을 확인하고 다시 눌러 주세요');
  }
}
