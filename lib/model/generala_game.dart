import 'package:anotador/model/game.dart';
import 'package:anotador/model/game_type.dart';
import 'package:anotador/repositories/tables.dart';

class GeneralaGame extends Game {
  GeneralaGame({
    super.id,
    required super.name,
    super.isDeleted = false,
  }) : super(
          targetScore: 0,
          targetScoreWins: true,
          isNegativeAllowed: false,
        ) {
    type = GameType(GameType.GENERALA);
  }

  factory GeneralaGame.fromJson(Map<String, dynamic> json) {
    return GeneralaGame(
      id: json['${Tables.game}_id'] as int?,
      name: json['${Tables.game}_name'] as String,
      isDeleted: (json['${Tables.game}_is_deleted'] ?? 0) > 0,
    );
  }
}
