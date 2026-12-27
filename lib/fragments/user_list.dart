import 'package:anotador/model/user.dart';
import 'package:anotador/patterns/widget_view.dart';
import 'package:flutter/material.dart';
import 'package:anotador/l10n/app_localizations.dart';
import 'package:line_icons/line_icons.dart';

class PlayerTile extends StatefulWidget {
  final User user;

  final void Function(User, bool)? onItemTapped;
  final void Function(User)? onFavoriteIconTapped;
  final bool? isTapped;

  const PlayerTile(
      {Key? key,
      required this.user,
      required this.onItemTapped,
      this.onFavoriteIconTapped,
      this.isTapped})
      : super(key: key);

  @override
  _PlayerTileState createState() => _PlayerTileState();
}

class _PlayerTileState extends State<PlayerTile> {
  bool _isSelected = false;

  Widget? _buildTrailing() {
    var onFavorite = widget.onFavoriteIconTapped;
    if (onFavorite != null) {
      return IconButton(
        icon: Icon(
          LineIcons.star,
          color: widget.user.favorite
              ? Theme.of(context).colorScheme.secondary
              : Colors.grey,
        ),
        onPressed: () => onFavorite(widget.user),
      );
    } else {
      return _isSelected
          ? Icon(
              LineIcons.check,
              color: Theme.of(context).colorScheme.secondary,
            )
          : null;
    }
  }

  Card makeListTile() => Card(
        elevation: 4.0,
        margin: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 6.0),
        child: ListTile(
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 16.0, vertical: 10.0),
          title: Text.rich(
            TextSpan(
              text: widget.user.name,
              style:
                  const TextStyle(fontSize: 18.0, fontWeight: FontWeight.bold),
              children: widget.user.isOwner
                  ? [
                      TextSpan(
                        text: ' (${AppLocalizations.of(context)!.me_tag})',
                        style: TextStyle(
                          fontSize: 14.0,
                          fontWeight: FontWeight.normal,
                          color: Theme.of(context).colorScheme.secondary,
                        ),
                      ),
                    ]
                  : null,
            ),
          ),
          leading: CircleAvatar(
            backgroundColor: Theme.of(context).colorScheme.secondary,
            child: Text(
              widget.user.initial,
              style: TextStyle(
                fontSize: 20,
                color: Theme.of(context).colorScheme.surface,
              ),
            ),
          ),
          trailing: _buildTrailing(),
          onTap: () {
            setState(() {
              _isSelected = !_isSelected;
            });

            if (widget.onItemTapped != null) {
              widget.onItemTapped!(widget.user, _isSelected);
            }
          },
        ),
      );

  @override
  void initState() {
    _isSelected = widget.isTapped ?? false;
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    _isSelected = widget.isTapped ?? false;
    return makeListTile();
  }
}

class UserList extends StatefulWidget {
  final List<User>? users;
  final List<User>? preSelectedUsers;
  final void Function(User, bool)? onItemTapped;
  final void Function(User)? onFavoriteIconTapped;
  final String searchQuery;
  final bool groupByFavorite;
  final Widget? emptySearchAction;

  const UserList(
      {Key? key,
      this.users,
      this.preSelectedUsers,
      this.onItemTapped,
      this.onFavoriteIconTapped,
      this.searchQuery = '',
      this.groupByFavorite = true,
      this.emptySearchAction})
      : super(key: key);

  @override
  _UserListState createState() => _UserListState();
}

class _UserListState extends State<UserList> {
  @override
  Widget build(BuildContext context) {
    return _UserListView(this);
  }
}

class _UserListView extends WidgetView<UserList, _UserListState> {
  const _UserListView(state, {Key? key}) : super(state, key: key);

  Widget _buildTile(User user) {
    return PlayerTile(
      user: user,
      onItemTapped: widget.onItemTapped,
      onFavoriteIconTapped: widget.onFavoriteIconTapped,
      isTapped:
          widget.preSelectedUsers?.where((u) => u.id == user.id).isNotEmpty,
    );
  }

  Widget _buildSectionHeader(BuildContext context, String title) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16.0, 12.0, 16.0, 4.0),
      child: Text(
        title,
        style: Theme.of(context).textTheme.titleSmall?.copyWith(
              color: Theme.of(context).colorScheme.secondary,
              fontWeight: FontWeight.bold,
            ),
      ),
    );
  }

  Widget _buildUserList(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final users = widget.users;
    if (users == null || users.isEmpty) {
      return Center(
        child: Text(l10n.empty_list(l10n.players)),
      );
    }

    final query = widget.searchQuery.trim().toLowerCase();
    final filtered = query.isEmpty
        ? users
        : users.where((u) => u.name.toLowerCase().contains(query)).toList();

    if (filtered.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(l10n.no_search_results),
            if (widget.emptySearchAction != null) ...[
              const SizedBox(height: 12),
              widget.emptySearchAction!,
            ],
          ],
        ),
      );
    }

    if (!widget.groupByFavorite) {
      return ListView(
        children: [
          ...filtered.map(_buildTile),
          if (widget.emptySearchAction != null && query.isNotEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8),
              child: widget.emptySearchAction!,
            ),
        ],
      );
    }

    final favorites =
        filtered.where((u) => u.favorite || u.isOwner).toList();
    final others = filtered.where((u) => !u.favorite && !u.isOwner).toList();

    final List<Widget> items = [];

    if (favorites.isNotEmpty) {
      items.add(_buildSectionHeader(context, l10n.favorites));
      items.addAll(favorites.map(_buildTile));
    }

    if (others.isNotEmpty) {
      items.add(
        Theme(
          data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
          child: ExpansionTile(
            key: ValueKey('other_players_${query.isNotEmpty}'),
            initiallyExpanded: query.isNotEmpty || favorites.isEmpty,
            tilePadding: const EdgeInsets.symmetric(horizontal: 16.0),
            title: Text(
              '${l10n.other_players} (${others.length})',
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    color: Theme.of(context).colorScheme.secondary,
                    fontWeight: FontWeight.bold,
                  ),
            ),
            children: others.map(_buildTile).toList(),
          ),
        ),
      );
    }

    if (widget.emptySearchAction != null && query.isNotEmpty) {
      items.add(
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
          child: widget.emptySearchAction!,
        ),
      );
    }

    return ListView(
      children: items,
    );
  }

  @override
  Widget build(BuildContext context) {
    return _buildUserList(context);
  }
}
