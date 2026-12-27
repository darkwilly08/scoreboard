import 'package:anotador/model/user.dart';
import 'package:anotador/repositories/tables.dart';
import 'package:anotador/utils/app_data.dart';
import 'package:sqflite/sqflite.dart';

class UserRepository {
  Future<User> insertUser(User user, {bool isOwner = false}) async {
    final db = await AppData.database;

    if (isOwner) {
      user.id = 0;
    }

    int userId = await db.insert(
      Tables.user,
      user.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );

    user.id = userId;

    return user;
  }

  Future<List<User>> users({bool includeGuests = false}) async {
    // Get a reference to the database.
    final db = await AppData.database;

    final List<Map<String, dynamic>> maps = await db.rawQuery('''
      SELECT u.*,
             MAX(m.${Tables.match}_created_at) AS last_played_at,
             COUNT(DISTINCT m.${Tables.match}_id) AS match_count
      FROM ${Tables.user} u
      LEFT JOIN ${Tables.team_player} tp
        ON tp.${Tables.team_player}_user_id = u.${Tables.user}_id
      LEFT JOIN ${Tables.team} t
        ON t.${Tables.team}_id = tp.${Tables.team_player}_team_id
      LEFT JOIN ${Tables.match} m
        ON m.${Tables.match}_id = t.${Tables.team}_match_id
      ${includeGuests ? '' : 'WHERE u.${Tables.user}_is_guest = 0'}
      GROUP BY u.${Tables.user}_id
    ''');

    return List.generate(maps.length, (i) {
      var json = maps[i];
      return User.fromJson(json);
    });
  }

  Future<User?> getOwner() async {
    final db = await AppData.database;
    final maps = await db.query(
      Tables.user,
      where: '${Tables.user}_id = ?',
      whereArgs: [0],
      limit: 1,
    );
    if (maps.isEmpty) return null;
    return User.fromJson(maps.first);
  }

  Future<User> findOrCreateGuest(String name) async {
    final trimmed = name.trim();
    final db = await AppData.database;
    final maps = await db.query(
      Tables.user,
      where:
          '${Tables.user}_is_guest = 1 AND LOWER(${Tables.user}_name) = LOWER(?)',
      whereArgs: [trimmed],
      limit: 1,
    );
    if (maps.isNotEmpty) {
      return User.fromJson(maps.first);
    }
    final guest = User(
      name: trimmed,
      initial: trimmed.isNotEmpty ? trimmed[0].toUpperCase() : '?',
      favorite: false,
      isGuest: true,
    );
    return insertUser(guest);
  }

  Future<int> delete(int userId) async {
    if (userId == 0) {
      return 0; // Owner user cannot be deleted
    }
    final db = await AppData.database;

    return await db.delete(Tables.user,
        where: '${Tables.user}_id = ?', whereArgs: [userId]);
  }
}
