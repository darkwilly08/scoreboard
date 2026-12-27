import 'package:anotador/controllers/user_controller.dart';
import 'package:anotador/model/user.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('UserController.comparePlayers', () {
    test('owner always comes first even if non-owner has more recent match',
        () {
      final owner = User(
        id: 0,
        name: 'Zoe',
        initial: 'Z',
        favorite: true,
        lastPlayedAt: DateTime(2026, 1, 1),
      );
      final recentFav = User(
        id: 1,
        name: 'Alice',
        initial: 'A',
        favorite: true,
        lastPlayedAt: DateTime(2026, 12, 1),
        matchCount: 50,
      );

      expect(UserController.comparePlayers(owner, recentFav), lessThan(0));
      expect(UserController.comparePlayers(recentFav, owner), greaterThan(0));
    });

    test('favorites come before non-favorites', () {
      final fav = User(id: 1, name: 'Zed', initial: 'Z', favorite: true);
      final nonFav = User(
        id: 2,
        name: 'Ana',
        initial: 'A',
        favorite: false,
        lastPlayedAt: DateTime(2026, 12, 1),
      );

      expect(UserController.comparePlayers(fav, nonFav), lessThan(0));
      expect(UserController.comparePlayers(nonFav, fav), greaterThan(0));
    });

    test('sorts by lastPlayedAt desc, then matchCount desc, then A-Z case-insensitive',
        () {
      final owner = User(id: 0, name: 'Yo', initial: 'Y', favorite: true);
      final recent = User(
        id: 1,
        name: 'carlos',
        initial: 'C',
        favorite: true,
        lastPlayedAt: DateTime(2026, 12, 10),
        matchCount: 1,
      );
      final olderMoreMatches = User(
        id: 2,
        name: 'Ana',
        initial: 'A',
        favorite: true,
        lastPlayedAt: DateTime(2026, 12, 5),
        matchCount: 10,
      );
      final neverPlayedA = User(
        id: 3,
        name: 'beto',
        initial: 'B',
        favorite: true,
      );
      final neverPlayedB = User(
        id: 4,
        name: 'Diego',
        initial: 'D',
        favorite: true,
      );

      final list = [
        neverPlayedB,
        olderMoreMatches,
        neverPlayedA,
        recent,
        owner,
      ];
      list.sort(UserController.comparePlayers);

      expect(list, equals([owner, recent, olderMoreMatches, neverPlayedA, neverPlayedB]));
    });
  });
}
