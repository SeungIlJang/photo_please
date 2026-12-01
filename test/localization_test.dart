import 'package:flutter_test/flutter_test.dart';
import 'package:photo_please/services.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('all supported locales have matching UI keys', () async {
    final en = await AppStrings.load('en');
    final ko = await AppStrings.load('ko');
    final ja = await AppStrings.load('ja');
    expect(ko.values.keys.toSet(), en.values.keys.toSet());
    expect(ja.values.keys.toSet(), en.values.keys.toSet());
  });
}
