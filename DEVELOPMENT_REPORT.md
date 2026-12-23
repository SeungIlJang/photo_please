# 개발 결과 보고서

갱신일: 2026-12-02 (Asia/Seoul)

## 구현 완료

- Flutter Android/iOS 프로젝트, Material 3 홈 화면, 최초 실행 사용 방법, 설정 및 개인정보 안내
- 사용 방법은 5쪽짜리 넘겨 보기 화면이다(시작 방법, 구도·사람 위치 설정, 겹쳐서 촬영, 사진 따라 찍기, 결과·저장). 쪽마다 화면 그림(`assets/tutorial/`, 스토어용 화면 이미지를 축소한 것으로 한국어 화면)과 3~4개의 설명이 있고, 문구는 ARB의 `tutNTitle`/`tutNBody`다
- 실제 카메라 미리보기와 원본 파일 촬영, 전후면 전환, 플래시, 터치 초점, 핀치 줌, 앱 생명주기 재초기화
- 참고 사진 촬영 또는 시스템 갤러리 선택, 캐시 임시 보관 및 작업 종료 시 정리
- `사진 따라 찍기`는 갤러리 선택 직후 반투명 오버레이 카메라로 바로 이동; `새 구도 촬영`은 인물 가이드 편집 유지
- 사람 위치 1~4명 빠른 배치와 추가, 각 표시의 선택·이동·확대·회전·초기화·삭제; 표시 영역 기준 정규화 좌표
- 추가한 가이드마다 삭제(×) 버튼 제공. `초기화`는 전체 가이드 삭제, `제자리`는 선택 가이드 위치·크기·회전 복원
- 구도 설정을 사람 위치 표시 방식으로 개편: 1~4명 빠른 배치, 독립적인 이동·두 손가락 크기 조절, 전신/상반신 전환, 번호 표시 및 선택한 위치 삭제. 크기 슬라이더를 제거하고 `촬영 준비 완료` 버튼을 설정 스크롤 밖 하단에 고정
- 참고 사진 오버레이의 0~100% 불투명도 조절, 숨기기, 누르고 비교, 가이드/격자 표시
- 편집·카메라 공통 4:3 구도 영역, 중앙 Crop 좌표와 터치 초점 보정, 카메라 초기화·해제 작업 직렬화
- 원본 촬영 파일의 갤러리 저장, 시스템 공유, 확대, 참고 사진과 나란히 비교, 다시 찍기
- 결과 화면에서 원본·화사하게·내추럴·필름·청량 필터, 0–100% 강도 조절, 원본 길게 보기. 보정 파일은 기기에서만 생성하고 원본 촬영 파일을 덮어쓰지 않음
- 한국어·영어·일본어 ARB 리소스, 로컬 설정 저장
- 저장 횟수 제한과 보상형 광고 충전(배너 광고는 제거), 앱 아이콘, 오렌지 스플래시
- Shorebird 코드 푸시 앱 ID와 자동 업데이트 설정, Android 인터넷 권한, 출시 서명 설정 추가. 최초 Shorebird 릴리스는 미생성 상태이며, 배포 후 Dart 코드 패치 가능 (`OTA.md`)

## 주요 파일

- `lib/main.dart`: 앱, 홈, 설정, 사용 방법, 개인정보 화면
- `lib/camera_screen.dart`: 카메라 생명주기와 촬영 화면
- `lib/guide_editor.dart`, `lib/guide_painter.dart`, `lib/composition_geometry.dart`: 독립적인 사람 위치 편집·표시와 공통 구도 좌표
- `lib/result_screen.dart`: 결과, 저장, 공유
- `lib/photo_filters.dart`: 필터 보정, 축소 미리보기, 원본 해상도 내보내기
- `lib/services.dart`, `lib/models.dart`, `lib/ads.dart`: 저장, 모델, 광고
- `lib/l10n/*.arb`: 3개 언어 리소스
- `android/`, `ios/`: 플랫폼 프로젝트와 권한/광고 테스트 ID
- `assets/icons/app_icon.png`, `PRIVACY_POLICY.md`, `README.md`, `test/`
- `shorebird.yaml`, `OTA.md`, `android/key.properties.example`: OTA 앱 설정과 최초 배포·패치 절차

## 의존성

Flutter 3.50.1, Dart 3.14.0. 주요 해결 버전: `camera 0.12.2`, `image_picker 1.2.4`, `shared_preferences 2.5.6`, `path_provider 2.1.6`, `gal 3.0.1`, `share_plus 13.3.1`, `google_mobile_ads 9.2.0`, `package_info_plus 10.2.2`, `image 4.13.1`, `flutter_launcher_icons 0.14.4`. 전체 버전은 `pubspec.lock` 참조.

## 검증 결과

- `flutter pub get`: 성공
- `dart format lib test`: 성공
- `flutter analyze`: 문제 0건
- `flutter test`: 18개 통과 (오류 보고 화면, 구도 영역·Crop 좌표, 촬영 결과 구도 Crop, 사람 위치 선택·다시 그리기, 가이드 삭제 UI, 가이드 좌표 모델, 언어 키 일치, 필터 색상·원본 보존·해상도)
- `flutter build apk --debug`: 성공. `build/app/outputs/flutter-apk/app-debug.apk`
- `shorebird doctor`: 문제 0건. 최초 서명된 Shorebird AAB와 실기기 패치 검증은 Play 패키지 ID·업로드 키 확정 후 진행
- iOS 빌드: Windows 환경이라 실행하지 못함
- 실제 Android/iPhone 테스트: 연결된 모바일 기기가 없어 실행하지 못함

첫 Android 빌드에서 Kotlin 증분 캐시 종료 오류가 발생해 `android/gradle.properties`에서 `kotlin.incremental=false`로 설정했다. 이후 디버그 빌드가 성공했다.

## 미구현 및 알려진 제한

- 실시간 수평계, 촬영 비율 선택(1:1·16:9), 갤러리 사진 Crop 위치 조절, 가이드 색상 선택은 미구현
- 참고 이미지의 중앙 `BoxFit.cover` Crop과 카메라 미리보기를 같은 4:3 영역에 표시한다. 촬영 직후 결과 파일을 같은 구도 영역(세로 3:4, 가로 4:3)으로 중앙 Crop해 다시 저장하므로 프레임 밖 영역은 결과에 남지 않는다(JPEG 품질 95 재인코딩, Crop 실패 시 원본 유지). 촬영 해상도는 `ResolutionPreset.ultraHigh`(지원 기기에서 4K)이며, 저사양 기기의 미리보기 성능과 Crop 처리 시간은 실기기 확인이 필요하다. 전면 카메라 촬영본은 미리보기(거울상)와 맞도록 좌우 반전해 저장하고, 화면은 세로 방향으로 고정한다. 기기별 미리보기/촬영 화각, 전면 카메라 반전 방향이 실제 미리보기와 일치하는지, EXIF 방향은 실기기에서 확인이 필요하다.
- 광고: 갤러리에 저장한 사진 1장이 저장 횟수 1회다. 처음 10장이 무료이고, 홈 화면에서 보상형 광고를 끝까지 보면 10장이 충전된다(`lib/ads.dart`, 상수는 `lib/models.dart`). 횟수는 홈에서 촬영을 시작할 때만 확인하고 촬영 중에는 막지 않으며, 공유는 횟수를 쓰지 않는다. 횟수가 0일 때 광고를 불러오지 못하면 3장을 무료로 충전한다. 횟수는 기기에만 저장하므로 재설치하면 초기화된다. 출시 전까지는 광고를 끈다: 운영 보상형 ID(`lib/ads.dart`)가 비어 있는 동안 어떤 빌드도 광고를 요청하지 않고, 충전 버튼을 누르면 바로 10장이 채워진다. 운영 보상형 ID와 매니페스트의 운영 앱 ID를 채우면 릴리스 빌드는 운영 광고를, 디버그 빌드는 Google 테스트 광고를 보여 준다. 테스트 광고 시청 후 충전되는 것은 실기기에서 확인됐다. iOS는 운영 앱 ID와 보상형 ID가 설정돼 릴리스 빌드에서 실제 광고가 나온다. `Info.plist`에 `NSUserTrackingUsageDescription`과 Google 권장 `SKAdNetworkItems` 50개를 넣었고, 첫 광고 전에 앱 추적 허용을 한 번 묻는다(`app_tracking_transparency`, 거부해도 광고는 표시). iOS 빌드와 추적 허용 창은 확인하지 못했다. App Store Connect의 개인정보 라벨은 Google의 데이터 공개 안내에 맞춰 직접 입력해야 한다. 지역별 광고 동의 절차는 없다. 실제 광고 표시와 보상 지급은 실기기에서 확인하지 못했다.
- 릴리스(AAB) 시작 크래시의 원인: `play-services-ads`가 WorkManager 2.7.0(Room 2.2.5)을 끌어오는데, 이 버전의 보존 규칙은 생성자를 지정하지 않아 R8 full mode가 `WorkDatabase_Impl`의 생성자를 제거했다. WorkManager는 `androidx.startup`으로 프로세스 시작 시 초기화되며 이 클래스를 리플렉션으로 생성하므로, Flutter가 뜨기 전에 앱이 종료됐다(디버그는 R8을 쓰지 않아 정상). `android/app/build.gradle.kts`에서 `work-runtime`을 2.10.0으로 올리고 `android/app/proguard-rules.pro`에 Room 데이터베이스 생성자 보존 규칙을 추가해 해결했다. 릴리스 번들의 dex에서 생성자가 유지되는 것은 확인했으나 실기기 실행은 확인하지 못했다.
- 오류 표시: 디버그·릴리스 모두에서 처리되지 않은 Dart 오류는 캡처용 전체 화면 보고서(`lib/error_screen.dart`)로 표시한다. 첫 오류만 유지하며, 시작 단계 오류가 아니면 닫고 보던 화면으로 돌아갈 수 있다. Flutter가 뜨기 전의 Android Java/Kotlin 크래시는 별도 프로세스의 `CrashActivity`(`App.kt`에서 처리기 설치)가 스택을 화면에 보여 준다. NDK 수준의 네이티브 크래시(SIGSEGV 등)와 ANR은 잡지 못한다. iOS에는 네이티브 크래시 화면이 없다.
- 개인정보처리방침은 현재 앱 동작과 Shorebird·개발용 광고 데이터 흐름을 반영했다. 운영자 이름·문의 이메일은 아직 확인되지 않아 GitHub 문의 게시판을 임시 문의 창구로 사용한다. Play Console 제출 전에 운영자 정보와 데이터 보안 양식을 확인해야 한다.
- 자동화 테스트는 구도 계산, 가이드 UI, 다국어 리소스, 필터 픽셀 처리에 한정된다. 카메라, 갤러리, 광고, 저장·공유는 실기기 테스트가 필요하다.
- 필터 저장·공유의 기기별 처리 속도, 색감, EXIF/ICC 메타데이터 결과와 공유 앱 전달 완료는 실기기에서 확인해야 한다.

## 사용자가 출시 전에 설정할 항목

1. Android application ID `com.photoplease.app`과 Play Console 등록 정보를 확인하고, iOS bundle ID와 앱 서명 정보를 설정한다.
2. 운영 AdMob 앱 ID(매니페스트·Info.plist)와 보상형 광고 단위 ID(`lib/ads.dart`), 필요한 지역의 동의 절차, 스토어 개인정보 고지를 설정한다.
3. 개인정보처리방침에 운영 주체, 연락처, 시행일, 관할별 고지를 채운다.
4. Android/iPhone 실기기에서 촬영 정렬, 권한 거부/복구, 저장, 공유, 세로/가로, 전면/후면 카메라를 검증한다.
