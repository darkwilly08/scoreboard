import 'package:anotador/controllers/user_controller.dart';
import 'package:anotador/fragments/user_list.dart';
import 'package:anotador/model/user.dart';
import 'package:anotador/pages/add_user_page.dart';
import 'package:anotador/patterns/widget_view.dart';
import 'package:anotador/widgets/back_header.dart';
import 'package:flutter/material.dart';
import 'package:anotador/l10n/app_localizations.dart';
import 'package:line_icons/line_icons.dart';
import 'package:provider/provider.dart';

class UsersScreen extends StatefulWidget {
  static const String routeName = "/users";

  const UsersScreen({Key? key}) : super(key: key);

  @override
  _UserscreenState createState() => _UserscreenState();
}

class _UserscreenState extends State<UsersScreen> {
  late UserController _userController;
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  @override
  void initState() {
    _userController = Provider.of<UserController>(context, listen: false);

    _userController.refreshPlayerList();
    super.initState();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return _UsersPhoneView(this);
  }

  void handleSearchChanged(String value) {
    setState(() => _searchQuery = value);
  }

  void handleClearSearch() {
    _searchController.clear();
    setState(() => _searchQuery = '');
  }

  void handleAddPlayerBtn() {
    Navigator.push(context,
        MaterialPageRoute(builder: (context) => const AddUserScreen()));
  }

  void handleEditPlayerTap(User user, bool _) {
    Navigator.push(
        context,
        MaterialPageRoute(
            builder: (context) => AddUserScreen(
                  user: user,
                )));
  }

  Future<void> handleToggleFavorite(User user) async {
    user.favorite = !user.favorite;
    await _userController.editPlayer(user);
  }
}

class _UsersPhoneView extends WidgetView<UsersScreen, _UserscreenState> {
  const _UsersPhoneView(state, {Key? key}) : super(state, key: key);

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

  Widget _buildUserList(BuildContext context) {
    return Consumer<UserController>(builder: (context, userController, _) {
      var players = userController.players;
      if (players == null) {
        return const Center(child: CircularProgressIndicator());
      }

      return UserList(
        users: players,
        onItemTapped: state.handleEditPlayerTap,
        onFavoriteIconTapped: state.handleToggleFavorite,
        searchQuery: state._searchQuery,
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
            Expanded(child: _buildUserList(context)),
          ],
        ));
  }
}
