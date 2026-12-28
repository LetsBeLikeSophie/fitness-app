# fitness-app

운동앱 (가칭) — 1차 버전 개발 중

## 폴더 구조

- `app/` — Flutter 앱 (아이폰·안드로이드·웹)
- `docs/` — 기획서와 HTML 프로토타입
- [`docs/피드백/`](docs/피드백/) — 받은 피드백과 처리 상태
- `private/` — API 키 등 비밀 파일 보관 (GitHub에 올라가지 않음)

## 목업 실행하기

Chrome에서 바로 실행돼요 (Xcode·Android Studio 없이 가능).

```bash
cd ~/Developer/fitness-app/app && flutter run -d chrome
```

- 선생님 화면은 서버에 선생님으로 표시한 계정으로 로그인하면 나와요
- 개발 중에 역할을 바꿔 가며 보려면 `app/lib/config.dart`의 `showDemoBar`를 `true`로 바꿔요 (올리기 전에 `false`로)
- 실행 중에 코드를 고치면 터미널에서 `r`을 눌러 바로 반영해요 (`q`는 종료)

## 테스트

```bash
cd ~/Developer/fitness-app/app && flutter test
```
