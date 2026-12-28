import 'package:anotador/controllers/stats_controller.dart';
import 'package:anotador/fragments/game_list.dart';
import 'package:anotador/l10n/app_localizations.dart';
import 'package:anotador/pages/board/raw_table_page.dart';
import 'package:anotador/pages/settings_page.dart';
import 'package:anotador/pages/users_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';

class HomeScreen extends StatefulWidget {
  static const String routeName = '/';

  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  static const double _railBreakpoint = 600.0;
  static const double _extendedRailBreakpoint = 900.0;

  late final List<Widget> _pages = <Widget>[
    GameListScreen(onOpenHistory: () => _onDestinationSelected(1)),
    const RawTablePage(embedded: true),
    const UsersScreen(embedded: true),
    const SettingsScreen(embedded: true),
  ];

  int _selectedIndex = 0;

  void _onDestinationSelected(int index) {
    if (index != _selectedIndex) {
      HapticFeedback.selectionClick();
      setState(() => _selectedIndex = index);
    }

    if (index == 1) {
      context.read<StatsController>().getRawTable();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final destinations = <_HomeDestination>[
      _HomeDestination(label: l10n.games, icon: LucideIcons.gamepad2),
      _HomeDestination(label: l10n.history, icon: LucideIcons.history),
      _HomeDestination(label: l10n.players, icon: LucideIcons.users),
      _HomeDestination(label: l10n.settings, icon: LucideIcons.settings),
    ];

    final content = IndexedStack(
      index: _selectedIndex,
      children: _pages,
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth >= _railBreakpoint;

        if (isWide) {
          final isExtended = constraints.maxWidth >= _extendedRailBreakpoint;
          return _WideHomeShell(
            selectedIndex: _selectedIndex,
            isExtended: isExtended,
            destinations: destinations,
            onDestinationSelected: _onDestinationSelected,
            content: content,
          );
        }

        return _CompactHomeShell(
          selectedIndex: _selectedIndex,
          destinations: destinations,
          onDestinationSelected: _onDestinationSelected,
          content: content,
        );
      },
    );
  }
}

class _HomeDestination {
  const _HomeDestination({
    required this.label,
    required this.icon,
  });

  final String label;
  final IconData icon;
}

class _CompactHomeShell extends StatelessWidget {
  const _CompactHomeShell({
    required this.selectedIndex,
    required this.destinations,
    required this.onDestinationSelected,
    required this.content,
  });

  final int selectedIndex;
  final List<_HomeDestination> destinations;
  final ValueChanged<int> onDestinationSelected;
  final Widget content;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      body: content,
      bottomNavigationBar: DecoratedBox(
        decoration: BoxDecoration(
          border: Border(
            top: BorderSide(
              color: scheme.outlineVariant.withValues(alpha: 0.45),
              width: 1,
            ),
          ),
        ),
        child: NavigationBar(
          selectedIndex: selectedIndex,
          onDestinationSelected: onDestinationSelected,
          destinations: [
            for (final destination in destinations)
              NavigationDestination(
                icon: Icon(destination.icon),
                selectedIcon: Icon(destination.icon),
                label: destination.label,
              ),
          ],
        ),
      ),
    );
  }
}

class _WideHomeShell extends StatelessWidget {
  const _WideHomeShell({
    required this.selectedIndex,
    required this.isExtended,
    required this.destinations,
    required this.onDestinationSelected,
    required this.content,
  });

  final int selectedIndex;
  final bool isExtended;
  final List<_HomeDestination> destinations;
  final ValueChanged<int> onDestinationSelected;
  final Widget content;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final railBg = theme.navigationRailTheme.backgroundColor ??
        (scheme.brightness == Brightness.dark
            ? scheme.surfaceContainerLow
            : scheme.surfaceContainerLowest);

    return Scaffold(
      body: Row(
        children: [
          Material(
            color: railBg,
            child: SafeArea(
              right: false,
              child: NavigationRail(
                selectedIndex: selectedIndex,
                extended: isExtended,
                labelType: isExtended
                    ? NavigationRailLabelType.none
                    : NavigationRailLabelType.all,
                onDestinationSelected: onDestinationSelected,
                destinations: [
                  for (final destination in destinations)
                    NavigationRailDestination(
                      icon: Icon(destination.icon),
                      selectedIcon: Icon(destination.icon),
                      label: Text(destination.label),
                    ),
                ],
              ),
            ),
          ),
          VerticalDivider(
            width: 1,
            thickness: 1,
            color: scheme.outlineVariant.withValues(alpha: 0.45),
          ),
          Expanded(child: content),
        ],
      ),
    );
  }
}
