# Android 코드 푸시(Shorebird)

이 앱은 Shorebird 앱 ID를 등록했고 `shorebird.yaml`을 번들에 포함한다. Shorebird는 앱 실행 시 패치를 백그라운드에서 확인·다운로드하며, 다음 앱 실행부터 수정된 Dart 코드가 적용된다. **현재 초기 Shorebird 릴리스는 아직 생성·배포되지 않았다.**

## 최초 1회 배포

1. Play Console의 앱 패키지 ID를 `android/app/build.gradle.kts`의 `applicationId`와 일치시킨다. 현재 디버그 앱 ID인 `com.example.photo_please`는 출시 전에 확정해야 한다.
2. Android 업로드 키를 만들고 안전한 곳에 백업한다. `android/key.properties.example`을 `android/key.properties`로 복사해 실제 값과 키 경로를 채운다. 키 파일과 비밀번호는 Git에 올리지 않는다.
3. Shorebird 계정으로 `shorebird login`하고 프로젝트 루트에서 `shorebird doctor`를 실행한다.
4. `shorebird release android`로 **서명된 AAB**를 만든다. 생성된 `build/app/outputs/bundle/release/app-release.aab` 원본을 Play Console 내부 테스트 트랙에 올린다. `flutter build appbundle` 또는 Gradle로 재빌드한 AAB는 Shorebird 패치를 받을 수 없다. Play 밖에서 시험할 때는 `shorebird release android --artifact apk`로 초기 APK를 만들 수 있다.
5. 내부 테스터가 Play에서 이 앱을 설치해 초기 버전을 확인한다. 기존 일반 디버그 APK는 Shorebird 런타임이 없으므로 패치를 받을 수 없다.

## 이후 Dart 코드 수정 배포

1. `lib/`의 Dart 코드를 수정하고 `flutter analyze`, `flutter test`로 검증한다. 같은 릴리스에 패치할 때 `pubspec.yaml`의 `version`은 유지한다.
2. `shorebird patch android --track=staging`으로 시험 패치를 게시한다.
3. 연결된 테스트 기기에서 `shorebird preview --track=staging`으로 패치를 확인한다. 처음 실행에서 다운로드한 뒤 앱을 완전히 종료하고 다시 실행하면 적용된다. `shorebird preview`는 Android 앱을 제거한 뒤 설치할 수 있으므로 기기 내 앱 데이터에 주의한다.
4. 확인한 패치 번호를 `shorebird patches promote --release-version <버전+빌드번호> --patch-number <번호>`로 stable에 승격한다. 사용자 앱은 다음 실행 때 패치를 다운로드하고 그다음 실행부터 실행한다.

Android 네이티브 코드, 플러그인의 네이티브 부분, `AndroidManifest.xml`, 이미지·폰트·ARB 같은 번들 자산, Flutter 엔진 변경에는 새 Shorebird 릴리스와 Play AAB 업로드가 필요하다. 패치는 해당 릴리스 버전에만 적용된다.

기존 디버그 APK는 디버그 키로 서명돼 있다. 정식 업로드 키로 서명한 초기 앱은 이 APK 위에 덮어쓸 수 없으므로, 테스트 기기에서는 기존 앱을 제거하고 첫 Shorebird 빌드를 설치해야 할 수 있다. 제거 시 앱 저장 데이터가 삭제된다. 디버그 키를 정식 배포 키로 사용하지 않는다.

CLI 공식 문서: https://docs.shorebird.dev/code-push/ 및 https://docs.shorebird.dev/flutter-concepts/releasing-flutter-apps/android/
