import 'package:flutter_test/flutter_test.dart';
import 'package:photo_please/ads.dart';
import 'package:photo_please/models.dart';

void main() {
  test('no build shows ads while the production unit is empty', () {
    for (final release in [true, false]) {
      for (final android in [true, false]) {
        expect(
          rewardedAdUnitId(release: release, android: android, production: ''),
          isNull,
        );
      }
    }
  });

  test('with a production unit, only release builds use it', () {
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
      rewardedAdUnitId(release: false, android: false, production: production),
      'ca-app-pub-3940256099942544/1712485313',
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
