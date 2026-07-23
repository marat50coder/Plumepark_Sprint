import 'package:flutter_test/flutter_test.dart';
import 'package:plumepark_sprint/core/game_data.dart';

/// Lightweight, deterministic tests that do not start timers or require
/// platform channels (which are unavailable in the pure test environment).
void main() {
  test('game data catalogs are well-formed', () {
    expect(kChickens.length, greaterThanOrEqualTo(7));
    expect(kEggs.length, 6);
    expect(kPowers.isNotEmpty, true);
    expect(kEnemies.isNotEmpty, true);
    expect(kLocations.length, 10);

    // The first chicken and location must be free (unlocked by default).
    expect(kChickens.first.price, 0);
    expect(kLocations.first.price, 0);

    // Every egg carries a spawn weight.
    for (final e in kEggs) {
      expect(e.weight, greaterThan(0));
    }
  });
}
