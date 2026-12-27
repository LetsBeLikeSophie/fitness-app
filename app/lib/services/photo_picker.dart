import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

/// 사진첩을 못 연 이유를 회원에게 보여 줄 말로 담는다
class PhotoPickError implements Exception {
  const PhotoPickError(this.message);
  final String message;
}

/// 사진첩을 열어 식단 사진 한 장을 고른다. 고르지 않고 닫으면 null (사용자 요청 2026-12-27)
/// 사진은 앱 메모리에만 둔다. 서버로 보내거나 폰에 따로 저장하거나 로그에 남기지 않는다.
/// 시험에서는 진짜 사진첩 대신 다른 함수로 바꿔 끼운다
Future<Uint8List?> Function() pickMealPhoto = _pickFromGallery;

Future<Uint8List?> _pickFromGallery() async {
  try {
    // 큰 사진은 줄여서 메모리를 아낀다. 찍은 곳 같은 추가 정보는 읽지 않는다
    final file = await ImagePicker().pickImage(
        source: ImageSource.gallery, maxWidth: 1280, maxHeight: 1280, imageQuality: 85, requestFullMetadata: false);
    return await file?.readAsBytes();
  } on PlatformException catch (e) {
    // 두 번 빨리 눌러 이미 열려 있는 때는 알릴 것이 없다
    if (e.code == 'already_active' || e.code == 'multiple_request') return null;
    throw PhotoPickError(e.code == 'photo_access_denied' ? '사진을 볼 수 없어요. 폰 설정에서 사진 접근을 켜 주세요' : '사진을 불러오지 못했어요. 다시 골라 주세요');
  } catch (_) {
    throw const PhotoPickError('사진을 불러오지 못했어요. 다시 골라 주세요');
  }
}
