import 'package:anotador/model/user.dart';
import 'package:anotador/repositories/user_repository.dart';
import 'package:flutter/material.dart';

class UserController extends ChangeNotifier {
  final UserRepository _userRepository = UserRepository();
  List<User>? _players;

  List<User>? get players => _players;

  User? get owner {
    final list = _players;
    if (list == null) return null;
    for (final user in list) {
      if (user.isOwner) return user;
    }
    return null;
  }

  UserController();

  static int comparePlayers(User a, User b) {
    if (a.isOwner != b.isOwner) {
      return a.isOwner ? -1 : 1;
    }
    if (a.favorite != b.favorite) {
      return a.favorite ? -1 : 1;
    }

    if (a.lastPlayedAt != null && b.lastPlayedAt != null) {
      final recencyCmp = b.lastPlayedAt!.compareTo(a.lastPlayedAt!);
      if (recencyCmp != 0) return recencyCmp;
    } else if (a.lastPlayedAt != null) {
      return -1;
    } else if (b.lastPlayedAt != null) {
      return 1;
    }

    if (a.matchCount != b.matchCount) {
      return b.matchCount.compareTo(a.matchCount);
    }

    return a.name.toLowerCase().compareTo(b.name.toLowerCase());
  }

  int sortPlayers(User a, User b) => comparePlayers(a, b);

  Future<User> addPlayer(User newPlayer) async {
    User player = await _userRepository.insertUser(newPlayer);
    _players ??= [];

    _players!.add(player);
    _players!.sort(sortPlayers);

    notifyListeners();
    return player;
  }

  Future<void> editPlayer(User editedPlayer) async {
    // Id is not empty, is really modifying one user
    await _userRepository.insertUser(editedPlayer);

    var pOnList =
        _players!.where((player) => player.id == editedPlayer.id).single;

    pOnList.name = editedPlayer.name;
    pOnList.initial = editedPlayer.initial;
    pOnList.favorite = editedPlayer.favorite;

    _players!.sort(sortPlayers);

    notifyListeners();
  }

  Future<void> deletePlayerById(int playerId) async {
    int wasDeleted = await _userRepository.delete(playerId);
    if (wasDeleted > 0) {
      _players!.removeWhere((player) => player.id == playerId);
      notifyListeners();
    }
  }

  Future<User> findOrCreateGuest(String name) {
    return _userRepository.findOrCreateGuest(name);
  }

  Future<User?> getOwner() async {
    return owner ?? await _userRepository.getOwner();
  }

  Future<void> initPlayerList() async {
    if (_players != null) {
      _players!.sort(sortPlayers);
      return;
    }
    await refreshPlayerList();
  }

  Future<void> refreshPlayerList() async {
    _players = await _userRepository.users();
    _players!.sort(sortPlayers);
    notifyListeners();
  }
}
