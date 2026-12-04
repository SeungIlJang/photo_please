import 'package:flutter_test/flutter_test.dart';
import 'package:photo_please/ads.dart';
import 'package:photo_please/models.dart';

void main() {
  test('non-release builds use Google test rewarded units', () {
    expect(
      rewardedAdUnitId(release: false, android: true),
      'ca-app-pub-3940256099942544/5224354917',
    );
    expect(
      rewardedAdUnitId(release: false, android: false),
      'ca-app-pub-3940256099942544/1712485313',
    );
  });

  test('release builds use the production unit once it is set', () {
    const production = 'ca-app-pub-1/2';
    expect(
      rewardedAdUnitId(release: true, android: true, production: production),
      production,
    );
    expect(
      rewardedAdUnitId(release: false, android: true, production: production),
      'ca-app-pub-3940256099942544/5224354917',
    );
    expect(
      rewardedAdUnitId(release: true, android: true, production: ''),
      'ca-app-pub-3940256099942544/5224354917',
    );
  });

  test('a new install starts with the free saves', () {
    final settings = AppSettings();
    expect(settings.credits, freeCredits);
    settings.update(credits: 3);
    settings.update(grid: true);
    expect(settings.credits, 3);
  });
}
