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
}
