import 'package:anotador/controllers/user_controller.dart';
import 'package:anotador/fragments/user_list.dart';
import 'package:anotador/model/user.dart';
import 'package:anotador/patterns/widget_view.dart';
import 'package:anotador/widgets/back_header.dart';
import 'package:anotador/widgets/custom_text_button.dart';
import 'package:anotador/widgets/dialogs/quick_add_player_sheet.dart';
import 'package:flutter/material.dart';
import 'package:anotador/l10n/app_localizations.dart';
import 'package:line_icons/line_icons.dart';
import 'package:provider/provider.dart';

class PickPlayersScreen extends StatefulWidget {
  // static const String routeName = "/pickPlayers";

  final void Function(List<User>)? onConfirmSelection;
  final List<User>? unavailableUsers;
  final List<User>? preSelectedUsers;
  final bool multipleSelection;

  const PickPlayersScreen(
      {Key? key,
      required this.onConfirmSelection,
      this.unavailableUsers,
      this.preSelectedUsers,
      this.multipleSelection = true})
      : super(key: key);

  @override
  _PickPlayerscreenState createState() => _PickPlayerscreenState();
}

class _PickPlayerscreenState extends State<PickPlayersScreen> {
  final List<User> _selectedUsers = [];
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  late UserController _userController;

  @override
  void initState() {
    _userController = Provider.of<UserController>(context, listen: false);

    _userController.refreshPlayerList();

    if (widget.preSelectedUsers != null) {
      _selectedUsers.addAll(widget.preSelectedUsers!);
    }

    super.initState();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return _PickPlayersPhoneView(this);
  }

  Future<void> handleAddPlayerBtn({String? initialName}) async {
    final created =
        await QuickAddPlayerSheet.show(context, initialName: initialName);
    if (created != null && mounted) {
      setState(() {
        if (!widget.multipleSelection) _selectedUsers.clear();
        if (!_selectedUsers.any((u) => u.id == created.id)) {
          _selectedUsers.add(created);
        }
        _searchController.clear();
        _searchQuery = '';
      });
    }
  }

  void handleRemoveSelected(User user) {
    setState(() {
      _selectedUsers.removeWhere((element) => element.id == user.id);
    });
  }

  void handleSearchChanged(String value) {
    setState(() {
      _searchQuery = value;
    });
  }

  void handleClearSearch() {
    _searchController.clear();
    setState(() {
      _searchQuery = '';
    });
  }

  void handleCancelBtn() {
    Navigator.pop(context);
  }

  void handleAcceptBtn() {
    if (widget.onConfirmSelection != null) {
      widget.onConfirmSelection!(_selectedUsers);
    }
    Navigator.pop(context);
  }

  void handlePlayerTapped(User user, bool selected) {
    setState(() {
      if (!widget.multipleSelection) _selectedUsers.clear();

      if (selected) {
        _selectedUsers.add(user);
      } else {
        _selectedUsers.removeWhere((element) => element.id == user.id);
      }
    });
  }
}

class _PickPlayersPhoneView
    extends WidgetView<PickPlayersScreen, _PickPlayerscreenState> {
  const _PickPlayersPhoneView(state, {Key? key}) : super(state, key: key);

  Widget _buildSearchBar(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16.0, 8.0, 16.0, 4.0),
      child: TextField(
        controller: state._searchController,
        onChanged: state.handleSearchChanged,
        decoration: InputDecoration(
          hintText: AppLocalizations.of(context)!.search_players,
          prefixIcon: const Icon(LineIcons.search),
          suffixIcon: state._searchQuery.isNotEmpty
              ? IconButton(
                  icon: const Icon(LineIcons.times),
                  onPressed: state.handleClearSearch,
                )
              : null,
          filled: true,
          isDense: true,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12.0),
            borderSide: BorderSide.none,
          ),
        ),
      ),
    );
  }

  Widget _buildSelectedChips(BuildContext context) {
    if (state._selectedUsers.isEmpty) {
      return const SizedBox.shrink();
    }
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 4.0),
      child: Wrap(
        spacing: 8.0,
        runSpacing: 4.0,
        children: state._selectedUsers.map((user) {
          return InputChip(
            label: Text(user.name),
            onDeleted: () => state.handleRemoveSelected(user),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildUserList(BuildContext context) {
    return Consumer<UserController>(builder: (context, userController, _) {
      var players = userController.players;
      if (players == null) {
        return const Center(child: CircularProgressIndicator());
      }
      final availablePlayers = players
          .where((u) => widget.unavailableUsers == null
              ? true
              : !widget.unavailableUsers!.contains(u))
          .toList();

      final trimmedQuery = state._searchQuery.trim();
      final hasExactMatch = trimmedQuery.isNotEmpty &&
          availablePlayers.any(
              (u) => u.name.toLowerCase() == trimmedQuery.toLowerCase());

      final emptyAction = trimmedQuery.isNotEmpty && !hasExactMatch
          ? OutlinedButton.icon(
              icon: const Icon(LineIcons.plus),
              label: Text(
                AppLocalizations.of(context)!.add_as_guest(trimmedQuery),
              ),
              onPressed: () =>
                  state.handleAddPlayerBtn(initialName: trimmedQuery),
            )
          : null;

      return UserList(
        users: availablePlayers,
        onItemTapped: state.handlePlayerTapped,
        preSelectedUsers: state._selectedUsers,
        searchQuery: state._searchQuery,
        emptySearchAction: emptyAction,
      );
    });
  }

  Widget _buildTrailing() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        IconButton(
          icon: const Icon(LineIcons.plus),
          onPressed: () => state.handleAddPlayerBtn(),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
        appBar: BackHeader(
          title: AppLocalizations.of(context)!.players,
          trailing: _buildTrailing(),
        ),
        body: Column(
          children: [
            _buildSearchBar(context),
            _buildSelectedChips(context),
            Expanded(child: _buildUserList(context)),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                CustomTextButton(
                    onTap: () => state.handleCancelBtn(),
                    text: AppLocalizations.of(context)!.cancel),
                CustomTextButton(
                    onTap: () {
                      state.handleAcceptBtn();
                    },
                    text: AppLocalizations.of(context)!.accept),
              ],
            )
          ],
        ));
  }
}
