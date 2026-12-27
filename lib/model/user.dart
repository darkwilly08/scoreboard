import 'package:anotador/repositories/tables.dart';
import 'package:anotador/utils/date_helper.dart' as date_helper;

class User {
  int? id;
  String name;
  String initial;
  bool favorite;
  bool isGuest;
  DateTime? lastPlayedAt;
  int matchCount;

  bool get isOwner => id == 0;

  User(
      {this.id,
      required this.name,
      required this.initial,
      required this.favorite,
      this.isGuest = false,
      this.lastPlayedAt,
      this.matchCount = 0});

  Map<String, dynamic> toMap() {
    return {
      '${Tables.user}_id': id,
      '${Tables.user}_name': name,
      '${Tables.user}_initial': initial,
      '${Tables.user}_favorite': favorite ? 1 : 0,
      '${Tables.user}_is_guest': isGuest ? 1 : 0,
    };
  }

  factory User.fromJson(Map<String, dynamic> json) {
    final lastPlayedRaw = json['last_played_at'];
    return User(
        id: json['${Tables.user}_id'],
        name: json['${Tables.user}_name'],
        initial: json['${Tables.user}_initial'],
        favorite: (json['${Tables.user}_favorite'] as int) > 0,
        isGuest: ((json['${Tables.user}_is_guest'] as int?) ?? 0) > 0,
        lastPlayedAt: lastPlayedRaw is String && lastPlayedRaw.isNotEmpty
            ? date_helper.DateUtils.instance.fromDB(lastPlayedRaw)
            : null,
        matchCount: (json['match_count'] as int?) ?? 0);
  }

  @override
  bool operator ==(Object other) {
    if (other.runtimeType != runtimeType || other is! User) {
      return false;
    }

    User otherUser = other;

    if ((otherUser.id != null || id != null) && otherUser.id != id) {
      return false;
    }

    if (otherUser.name != name) {
      return false;
    }

    return true;
  }

  @override
  int get hashCode => Object.hash(id, name);
}
