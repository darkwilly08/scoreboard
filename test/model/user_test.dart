import 'package:anotador/model/user.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('User equality and hashCode', () {
    test('users with same id and name are equal and have matching hashCode',
        () {
      final user1 = User(id: 1, name: 'Alice', initial: 'A', favorite: true);
      final user2 = User(id: 1, name: 'Alice', initial: 'AL', favorite: false);

      expect(user1, equals(user2));
      expect(user1.hashCode, equals(user2.hashCode));
      expect(user1.hashCode, equals(Object.hash(1, 'Alice')));
    });

    test('users with null ids and same name are equal and have matching hashCode',
        () {
      final user1 = User(name: 'Bob', initial: 'B', favorite: false);
      final user2 = User(name: 'Bob', initial: 'BO', favorite: true);

      expect(user1, equals(user2));
      expect(user1.hashCode, equals(user2.hashCode));
      expect(user1.hashCode, equals(Object.hash(null, 'Bob')));
    });

    test('users with different ids are not equal', () {
      final user1 = User(id: 1, name: 'Alice', initial: 'A', favorite: false);
      final user2 = User(id: 2, name: 'Alice', initial: 'A', favorite: false);

      expect(user1, isNot(equals(user2)));
    });

    test('users with one null id and one non-null id are not equal', () {
      final user1 = User(id: null, name: 'Alice', initial: 'A', favorite: false);
      final user2 = User(id: 1, name: 'Alice', initial: 'A', favorite: false);

      expect(user1, isNot(equals(user2)));
      expect(user2, isNot(equals(user1)));
    });

    test('users with different names are not equal', () {
      final user1 = User(id: 1, name: 'Alice', initial: 'A', favorite: false);
      final user2 = User(id: 1, name: 'Bob', initial: 'B', favorite: false);

      expect(user1, isNot(equals(user2)));
    });

    test('user is not equal to non-User object', () {
      final user = User(id: 1, name: 'Alice', initial: 'A', favorite: false);

      expect(user == 'Alice', isFalse);
    });
  });

  group('User guest, owner and serialization', () {
    test('isOwner is true only when id == 0', () {
      final owner = User(id: 0, name: 'Me', initial: 'M', favorite: true);
      final regular = User(id: 1, name: 'Alice', initial: 'A', favorite: true);

      expect(owner.isOwner, isTrue);
      expect(regular.isOwner, isFalse);
    });

    test('toMap includes user_is_guest', () {
      final guest = User(
          id: 5, name: 'Guest', initial: 'G', favorite: false, isGuest: true);
      final map = guest.toMap();

      expect(map['user_is_guest'], equals(1));
      expect(map['user_favorite'], equals(0));
    });

    test('fromJson parses guest and optional usage stats', () {
      final user = User.fromJson({
        'user_id': 2,
        'user_name': 'Bob',
        'user_initial': 'B',
        'user_favorite': 1,
        'user_is_guest': 1,
        'last_played_at': '2026-12-20 15:30:00.000',
        'match_count': 4,
      });

      expect(user.isGuest, isTrue);
      expect(user.favorite, isTrue);
      expect(user.matchCount, equals(4));
      expect(user.lastPlayedAt, equals(DateTime(2026, 12, 20, 15, 30)));
    });

    test('fromJson defaults isGuest and matchCount when omitted', () {
      final user = User.fromJson({
        'user_id': 3,
        'user_name': 'Carol',
        'user_initial': 'C',
        'user_favorite': 0,
      });

      expect(user.isGuest, isFalse);
      expect(user.matchCount, equals(0));
      expect(user.lastPlayedAt, isNull);
    });
  });
}
