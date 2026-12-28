import 'package:anotador/constants/const_variables.dart';
import 'package:anotador/controllers/game_controller.dart';
import 'package:anotador/controllers/match_controller.dart';
import 'package:anotador/controllers/user_controller.dart';
import 'package:anotador/design_system/design_system.dart';
import 'package:anotador/l10n/app_localizations.dart';
import 'package:anotador/model/game.dart';
import 'package:anotador/model/generala_game.dart';
import 'package:anotador/model/team.dart';
import 'package:anotador/model/truco/truco_score.dart';
import 'package:anotador/model/truco_game.dart';
import 'package:anotador/model/user.dart';
import 'package:anotador/pages/game_settings.dart';
import 'package:anotador/pages/pick_players_page.dart';
import 'package:anotador/routes/routes.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';

enum _MatchMode { quick, ffa, teams }

class _QuickParticipant {
  final String name;
  final User? user;

  const _QuickParticipant.guest(this.name) : user = null;

  _QuickParticipant.existing(User this.user) : name = user.name;

  bool get isExisting => user != null;
}

class MatchPreparationScreen extends StatefulWidget {
  static const String routeName = '/match/preparation';

  final Game selectedGame;

  const MatchPreparationScreen({
    super.key,
    required this.selectedGame,
  });

  @override
  State<MatchPreparationScreen> createState() => _MatchPreparationScreenState();
}

class _MatchPreparationScreenState extends State<MatchPreparationScreen>
    with WidgetsBindingObserver {
  _MatchMode _mode = _MatchMode.quick;
  bool _initializedQuickSlots = false;
  bool _isStarting = false;
  bool _isAddingQuickGuest = false;

  // Quick mode — Truco teams
  final TextEditingController _trucoTeamAController = TextEditingController();
  final TextEditingController _trucoTeamBController = TextEditingController();

  // Quick mode — Normal game
  User? _quickOwner;
  final List<_QuickParticipant> _quickParticipants = [];
  final TextEditingController _quickAddController = TextEditingController();
  final FocusNode _quickAddFocusNode = FocusNode();
  final GlobalKey _quickAddFieldKey = GlobalKey();

  // FFA & Teams mode
  List<User> _ffaPlayers = [];
  List<User> _teamAPlayers = [];
  List<User> _teamBPlayers = [];

  double _lastBottomInset = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    context.read<GameController>().setSelected(widget.selectedGame);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _checkOngoingMatch();
      }
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initializedQuickSlots) return;
    _initializedQuickSlots = true;

    final l10n = AppLocalizations.of(context)!;
    if (widget.selectedGame is TrucoGame) {
      _trucoTeamAController.text = l10n.us;
      _trucoTeamBController.text = l10n.them;
    } else {
      _loadOwner();
    }
  }

  @override
  void didChangeMetrics() {
    super.didChangeMetrics();
    if (!mounted) return;
    final view = View.maybeOf(context);
    if (view == null) return;
    final bottomInset = view.viewInsets.bottom / view.devicePixelRatio;
    final keyboardOpening = bottomInset > _lastBottomInset && bottomInset > 0;
    _lastBottomInset = bottomInset;

    if (keyboardOpening && _quickAddFocusNode.hasFocus) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _scrollQuickAddIntoView();
      });
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _trucoTeamAController.dispose();
    _trucoTeamBController.dispose();
    _quickAddController.dispose();
    _quickAddFocusNode.dispose();
    super.dispose();
  }

  Future<void> _loadOwner() async {
    final userController = context.read<UserController>();
    final owner = await userController.getOwner();
    await userController.initPlayerList();
    if (!mounted) return;
    setState(() => _quickOwner = owner);
  }

  Future<void> _checkOngoingMatch() async {
    final gameId = widget.selectedGame.id;
    if (gameId == null) return;

    final matchController = context.read<MatchController>();
    final ongoing = await matchController.getMatchInProgressByGameId(gameId);
    if (ongoing == null || !mounted) return;

    final l10n = AppLocalizations.of(context)!;
    final shouldContinue = await showAppConfirmDialog(
      context: context,
      barrierDismissible: false,
      title: l10n.match_in_progress,
      message: l10n.continue_match_question,
      confirmLabel: l10n.accept,
      cancelLabel: l10n.cancel,
    );

    if (!mounted) return;

    if (shouldContinue == true) {
      matchController.continueMatch(ongoing);
      Navigator.pushReplacementNamed(context, Routes.matchBoard);
    } else {
      await matchController.cancelMatchesByGameId(gameId);
    }
  }

  void _scrollQuickAddIntoView() {
    final targetContext = _quickAddFieldKey.currentContext;
    if (targetContext == null || !mounted) return;
    Scrollable.ensureVisible(
      targetContext,
      duration: AppMotion.durationOf(context, AppMotion.medium),
      curve: AppMotion.decelerate,
      alignment: 0.85,
    );
  }

  void _revealQuickAddInput() {
    HapticFeedback.selectionClick();
    setState(() => _isAddingQuickGuest = true);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _quickAddFocusNode.requestFocus();
      _scrollQuickAddIntoView();
    });
  }

  void _submitQuickGuest() {
    final trimmed = _quickAddController.text.trim();
    if (trimmed.isEmpty) {
      _quickAddFocusNode.unfocus();
      setState(() => _isAddingQuickGuest = false);
      return;
    }

    HapticFeedback.selectionClick();
    setState(() {
      _quickParticipants.add(_QuickParticipant.guest(trimmed));
      _quickAddController.clear();
    });
    _quickAddFocusNode.requestFocus();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _scrollQuickAddIntoView();
    });
  }

  void _selectQuickFavorite(User user) {
    final alreadyAdded = _quickParticipants.any(
      (p) => p.user?.id != null && p.user?.id == user.id,
    );
    if (alreadyAdded) return;

    HapticFeedback.selectionClick();
    setState(() {
      _quickParticipants.add(_QuickParticipant.existing(user));
      _quickAddController.clear();
    });
    _quickAddFocusNode.requestFocus();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _scrollQuickAddIntoView();
    });
  }

  void _removeQuickParticipant(int index) {
    HapticFeedback.selectionClick();
    setState(() {
      _quickParticipants.removeAt(index);
    });
  }

  void _openFfaPicker() {
    HapticFeedback.selectionClick();
    Navigator.push<void>(
      context,
      MaterialPageRoute<void>(
        builder: (_) => PickPlayersScreen(
          preSelectedUsers: _ffaPlayers,
          unavailableUsers: null,
          onConfirmSelection: (selected) {
            if (!mounted) return;
            setState(() => _ffaPlayers = List<User>.from(selected));
          },
        ),
      ),
    );
  }

  void _openTeamPicker({required bool isTeamA}) {
    HapticFeedback.selectionClick();
    Navigator.push<void>(
      context,
      MaterialPageRoute<void>(
        builder: (_) => PickPlayersScreen(
          preSelectedUsers: isTeamA ? _teamAPlayers : _teamBPlayers,
          unavailableUsers: isTeamA ? _teamBPlayers : _teamAPlayers,
          onConfirmSelection: (selected) {
            if (!mounted) return;
            setState(() {
              if (isTeamA) {
                _teamAPlayers = List<User>.from(selected);
              } else {
                _teamBPlayers = List<User>.from(selected);
              }
            });
          },
        ),
      ),
    );
  }

  Future<List<Team>?> _buildTeams(
    AppLocalizations l10n,
    UserController userController,
  ) async {
    switch (_mode) {
      case _MatchMode.quick:
        if (widget.selectedGame is TrucoGame) {
          final rawA = _trucoTeamAController.text.trim();
          final rawB = _trucoTeamBController.text.trim();
          final nameA = rawA.isEmpty ? l10n.us : rawA;
          final nameB = rawB.isEmpty ? l10n.them : rawB;

          final owner = await userController.getOwner();
          final playerA = owner ?? await userController.findOrCreateGuest(nameA);
          final playerB = await userController.findOrCreateGuest(nameB);

          return [
            Team.createTeam([playerA], teamName: nameA).single,
            Team.createTeam([playerB], teamName: nameB).single,
          ];
        } else {
          final pending = _quickAddController.text.trim();
          if (pending.isNotEmpty) {
            _quickParticipants.add(_QuickParticipant.guest(pending));
            _quickAddController.clear();
          }

          if (_quickParticipants.isEmpty) {
            return null;
          }

          final owner = _quickOwner ?? await userController.getOwner();
          final List<User> participants = [
            ?owner,
          ];

          for (final entry in _quickParticipants) {
            if (entry.user != null) {
              participants.add(entry.user!);
            } else {
              participants
                  .add(await userController.findOrCreateGuest(entry.name));
            }
          }

          if (participants.length < 2) {
            return null;
          }

          return Team.createTeam(participants, oneTeamPerUser: true);
        }

      case _MatchMode.ffa:
        if (_ffaPlayers.isEmpty) return null;
        return Team.createTeam(_ffaPlayers, oneTeamPerUser: true);

      case _MatchMode.teams:
        if (_teamAPlayers.isEmpty || _teamBPlayers.isEmpty) return null;
        final teamAName = '${l10n.team} A';
        final teamBName = '${l10n.team} B';
        return [
          Team.createTeam(_teamAPlayers, teamName: teamAName).single,
          Team.createTeam(_teamBPlayers, teamName: teamBName).single,
        ];
    }
  }

  Future<void> _onStartPressed() async {
    if (_isStarting) return;
    FocusScope.of(context).unfocus();

    setState(() => _isStarting = true);

    final l10n = AppLocalizations.of(context)!;
    final userController = context.read<UserController>();
    final matchController = context.read<MatchController>();

    try {
      final teams = await _buildTeams(l10n, userController);
      if (!mounted) return;

      if (teams == null) {
        HapticFeedback.heavyImpact();
        await showDialog<void>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: Text(l10n.no_selected_players),
            content: Text(l10n.no_players_description),
            actions: [
              FilledButton(
                onPressed: () => Navigator.pop(ctx),
                child: Text(l10n.back),
              ),
            ],
          ),
        );
        return;
      }

      HapticFeedback.lightImpact();
      final isFFA = _mode == _MatchMode.quick
          ? widget.selectedGame is! TrucoGame
          : _mode == _MatchMode.ffa;

      await matchController.start(widget.selectedGame, isFFA, teams);
      if (!mounted) return;
      Navigator.pushReplacementNamed(context, Routes.matchBoard);
    } finally {
      if (mounted) {
        setState(() => _isStarting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final isTruco = widget.selectedGame is TrucoGame;
    final isGenerala = widget.selectedGame is GeneralaGame;
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    final bottomPadding = MediaQuery.paddingOf(context).bottom;

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(LucideIcons.arrowLeft, size: 20),
          tooltip: l10n.back,
          onPressed: () => Navigator.maybePop(context),
        ),
        title: _PreparationHeaderTitle(
          fallbackName: widget.selectedGame.name,
        ),
        actions: [
          if (!isTruco)
            IconButton(
              icon: const Icon(LucideIcons.slidersHorizontal, size: 20),
              tooltip: l10n.customize_game,
              onPressed: () {
                HapticFeedback.selectionClick();
                context.read<GameController>().setSelected(widget.selectedGame);
                Navigator.pushNamed(context, Routes.gameSettings);
              },
            ),
          const SizedBox(width: AppSpacing.xxs),
        ],
      ),
      body: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: ListView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: EdgeInsets.fromLTRB(
              AppSpacing.md,
              AppSpacing.xs,
              AppSpacing.md,
              AppSpacing.xl + bottomPadding,
            ),
            children: [
              _MatchModeSelector(
                selectedMode: _mode,
                allowTeams: !isGenerala,
                onChanged: (next) {
                  HapticFeedback.selectionClick();
                  FocusScope.of(context).unfocus();
                  setState(() => _mode = next);
                },
              ),
              const SizedBox(height: AppSpacing.md),
              AnimatedSize(
                duration: AppMotion.durationOf(context, AppMotion.medium),
                curve: AppMotion.emphasized,
                alignment: Alignment.topCenter,
                child: AnimatedSwitcher(
                  duration: AppMotion.durationOf(context, AppMotion.medium),
                  switchInCurve: AppMotion.emphasized,
                  switchOutCurve: AppMotion.accelerate,
                  transitionBuilder: (child, animation) {
                    if (disableAnimations) return child;
                    return FadeTransition(
                      opacity: animation,
                      child: SlideTransition(
                        position: Tween<Offset>(
                          begin: const Offset(0, 0.03),
                          end: Offset.zero,
                        ).animate(animation),
                        child: child,
                      ),
                    );
                  },
                  child: KeyedSubtree(
                    key: ValueKey(_mode),
                    child: _RosterContent(
                      mode: _mode,
                      isTruco: isTruco,
                      trucoTeamAController: _trucoTeamAController,
                      trucoTeamBController: _trucoTeamBController,
                      quickOwner: _quickOwner,
                      quickParticipants: _quickParticipants,
                      isAddingQuickGuest: _isAddingQuickGuest,
                      quickAddController: _quickAddController,
                      quickAddFocusNode: _quickAddFocusNode,
                      quickAddFieldKey: _quickAddFieldKey,
                      onRevealQuickAdd: _revealQuickAddInput,
                      onSubmitQuickGuest: _submitQuickGuest,
                      onSelectQuickFavorite: _selectQuickFavorite,
                      onRemoveQuickParticipant: _removeQuickParticipant,
                      ffaPlayers: _ffaPlayers,
                      onPickFfaPlayers: _openFfaPicker,
                      onRemoveFfaPlayer: (user) {
                        HapticFeedback.selectionClick();
                        setState(() => _ffaPlayers.remove(user));
                      },
                      teamAPlayers: _teamAPlayers,
                      teamBPlayers: _teamBPlayers,
                      onPickTeamA: () => _openTeamPicker(isTeamA: true),
                      onPickTeamB: () => _openTeamPicker(isTeamA: false),
                      onRemoveTeamAPlayer: (user) {
                        HapticFeedback.selectionClick();
                        setState(() => _teamAPlayers.remove(user));
                      },
                      onRemoveTeamBPlayer: (user) {
                        HapticFeedback.selectionClick();
                        setState(() => _teamBPlayers.remove(user));
                      },
                    ),
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              if (isGenerala)
                const _GeneralaRulesSummary()
              else
                _QuickRulesSection(fallbackGame: widget.selectedGame),
            ],
          ),
        ),
      ),
      bottomNavigationBar: _StickyStartBar(
        isStarting: _isStarting,
        onStart: _onStartPressed,
      ),
    );
  }
}

class _PreparationHeaderTitle extends StatelessWidget {
  const _PreparationHeaderTitle({
    required this.fallbackName,
  });

  final String fallbackName;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Selector<GameController, String>(
      selector: (_, controller) =>
          controller.selectedGame?.name ?? fallbackName,
      builder: (context, gameName, _) {
        return Text(
          gameName,
          style: textTheme.titleLarge,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        );
      },
    );
  }
}

class _MatchModeSelector extends StatelessWidget {
  const _MatchModeSelector({
    required this.selectedMode,
    required this.onChanged,
    this.allowTeams = true,
  });

  final _MatchMode selectedMode;
  final ValueChanged<_MatchMode> onChanged;
  final bool allowTeams;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return SizedBox(
      width: double.infinity,
      child: SegmentedButton<_MatchMode>(
        showSelectedIcon: false,
        style: const ButtonStyle(
          minimumSize: WidgetStatePropertyAll(Size(48, 48)),
          padding: WidgetStatePropertyAll(
            EdgeInsets.symmetric(horizontal: AppSpacing.xs),
          ),
        ),
        segments: [
          ButtonSegment<_MatchMode>(
            value: _MatchMode.quick,
            icon: const Icon(LucideIcons.zap, size: 16),
            label: Text(
              l10n.quick_match,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          ButtonSegment<_MatchMode>(
            value: _MatchMode.ffa,
            label: Text(
              l10n.ffa,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          if (allowTeams)
            ButtonSegment<_MatchMode>(
              value: _MatchMode.teams,
              label: Text(
                l10n.teams,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
        ],
        selected: {selectedMode},
        onSelectionChanged: (selection) {
          if (selection.isNotEmpty) {
            onChanged(selection.first);
          }
        },
      ),
    );
  }
}

class _RosterContent extends StatelessWidget {
  const _RosterContent({
    required this.mode,
    required this.isTruco,
    required this.trucoTeamAController,
    required this.trucoTeamBController,
    required this.quickOwner,
    required this.quickParticipants,
    required this.isAddingQuickGuest,
    required this.quickAddController,
    required this.quickAddFocusNode,
    required this.quickAddFieldKey,
    required this.onRevealQuickAdd,
    required this.onSubmitQuickGuest,
    required this.onSelectQuickFavorite,
    required this.onRemoveQuickParticipant,
    required this.ffaPlayers,
    required this.onPickFfaPlayers,
    required this.onRemoveFfaPlayer,
    required this.teamAPlayers,
    required this.teamBPlayers,
    required this.onPickTeamA,
    required this.onPickTeamB,
    required this.onRemoveTeamAPlayer,
    required this.onRemoveTeamBPlayer,
  });

  final _MatchMode mode;
  final bool isTruco;
  final TextEditingController trucoTeamAController;
  final TextEditingController trucoTeamBController;
  final User? quickOwner;
  final List<_QuickParticipant> quickParticipants;
  final bool isAddingQuickGuest;
  final TextEditingController quickAddController;
  final FocusNode quickAddFocusNode;
  final GlobalKey quickAddFieldKey;
  final VoidCallback onRevealQuickAdd;
  final VoidCallback onSubmitQuickGuest;
  final ValueChanged<User> onSelectQuickFavorite;
  final ValueChanged<int> onRemoveQuickParticipant;
  final List<User> ffaPlayers;
  final VoidCallback onPickFfaPlayers;
  final ValueChanged<User> onRemoveFfaPlayer;
  final List<User> teamAPlayers;
  final List<User> teamBPlayers;
  final VoidCallback onPickTeamA;
  final VoidCallback onPickTeamB;
  final ValueChanged<User> onRemoveTeamAPlayer;
  final ValueChanged<User> onRemoveTeamBPlayer;

  @override
  Widget build(BuildContext context) {
    switch (mode) {
      case _MatchMode.quick:
        if (isTruco) {
          return _QuickTrucoRoster(
            teamAController: trucoTeamAController,
            teamBController: trucoTeamBController,
          );
        }
        return _QuickNormalRoster(
          owner: quickOwner,
          participants: quickParticipants,
          isAddingGuest: isAddingQuickGuest,
          addController: quickAddController,
          addFocusNode: quickAddFocusNode,
          addFieldKey: quickAddFieldKey,
          onRevealInput: onRevealQuickAdd,
          onSubmitGuest: onSubmitQuickGuest,
          onSelectFavorite: onSelectQuickFavorite,
          onRemoveParticipant: onRemoveQuickParticipant,
        );
      case _MatchMode.ffa:
        return _FfaRoster(
          players: ffaPlayers,
          onPickPlayers: onPickFfaPlayers,
          onRemovePlayer: onRemoveFfaPlayer,
        );
      case _MatchMode.teams:
        return _TeamsRoster(
          teamAPlayers: teamAPlayers,
          teamBPlayers: teamBPlayers,
          onPickTeamA: onPickTeamA,
          onPickTeamB: onPickTeamB,
          onRemoveTeamAPlayer: onRemoveTeamAPlayer,
          onRemoveTeamBPlayer: onRemoveTeamBPlayer,
        );
    }
  }
}

class _QuickTrucoRoster extends StatelessWidget {
  const _QuickTrucoRoster({
    required this.teamAController,
    required this.teamBController,
  });

  final TextEditingController teamAController;
  final TextEditingController teamBController;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final isDark = scheme.brightness == Brightness.dark;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppSectionHeader(title: l10n.teams),
        Material(
          color: isDark
              ? scheme.surfaceContainerLow
              : scheme.surfaceContainerLowest,
          shape: RoundedRectangleBorder(
            borderRadius: AppRadius.card,
            side: BorderSide(
              color:
                  scheme.outlineVariant.withValues(alpha: isDark ? 0.45 : 0.65),
              width: 1,
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _TrucoTeamField(
                  controller: teamAController,
                  label: '${l10n.team} A',
                  hintText: l10n.us,
                  textInputAction: TextInputAction.next,
                  isHighlighted: true,
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
                  child: Row(
                    children: [
                      Expanded(
                        child: Divider(
                          color: scheme.outlineVariant.withValues(alpha: 0.6),
                        ),
                      ),
                      Container(
                        margin: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.sm,
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.sm,
                          vertical: AppSpacing.xxs,
                        ),
                        decoration: BoxDecoration(
                          color: scheme.surfaceContainerHigh,
                          borderRadius: AppRadius.chip,
                        ),
                        child: Text(
                          'VS',
                          style: textTheme.labelSmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                            letterSpacing: 1.2,
                          ),
                        ),
                      ),
                      Expanded(
                        child: Divider(
                          color: scheme.outlineVariant.withValues(alpha: 0.6),
                        ),
                      ),
                    ],
                  ),
                ),
                _TrucoTeamField(
                  controller: teamBController,
                  label: '${l10n.team} B',
                  hintText: l10n.them,
                  textInputAction: TextInputAction.done,
                  isHighlighted: false,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _TrucoTeamField extends StatelessWidget {
  const _TrucoTeamField({
    required this.controller,
    required this.label,
    required this.hintText,
    required this.textInputAction,
    required this.isHighlighted,
  });

  final TextEditingController controller;
  final String label;
  final String hintText;
  final TextInputAction textInputAction;
  final bool isHighlighted;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: textTheme.labelMedium?.copyWith(
            color: scheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        Row(
          children: [
            ValueListenableBuilder<TextEditingValue>(
              valueListenable: controller,
              builder: (context, value, _) {
                final text = value.text.trim();
                final effective = text.isEmpty ? hintText : text;
                return AppAvatar(
                  initial: effective,
                  seedText: effective,
                  size: 40,
                  isHighlighted: isHighlighted,
                );
              },
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: TextField(
                controller: controller,
                textCapitalization: TextCapitalization.words,
                textInputAction: textInputAction,
                decoration: InputDecoration(
                  hintText: hintText,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _QuickNormalRoster extends StatelessWidget {
  const _QuickNormalRoster({
    required this.owner,
    required this.participants,
    required this.isAddingGuest,
    required this.addController,
    required this.addFocusNode,
    required this.addFieldKey,
    required this.onRevealInput,
    required this.onSubmitGuest,
    required this.onSelectFavorite,
    required this.onRemoveParticipant,
  });

  final User? owner;
  final List<_QuickParticipant> participants;
  final bool isAddingGuest;
  final TextEditingController addController;
  final FocusNode addFocusNode;
  final GlobalKey addFieldKey;
  final VoidCallback onRevealInput;
  final VoidCallback onSubmitGuest;
  final ValueChanged<User> onSelectFavorite;
  final ValueChanged<int> onRemoveParticipant;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final ownerName = owner?.name ?? l10n.player_number(1);
    final ownerInitial = owner?.initial ?? ownerName;
    final selectedIds = <int>{
      for (final p in participants)
        if (p.user?.id != null) p.user!.id!,
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppSectionHeader(
          title: l10n.players,
          trailing: _CountBadge(count: 1 + participants.length),
        ),
        AppSurfaceGroup(
          children: [
            ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 56),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md,
                  vertical: AppSpacing.sm,
                ),
                child: Row(
                  children: [
                    AppAvatar(
                      initial: ownerInitial,
                      seedText: ownerName,
                      size: 38,
                      isHighlighted: true,
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Text(
                        ownerName,
                        style: textTheme.bodyLarge?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.sm,
                        vertical: AppSpacing.xxs,
                      ),
                      decoration: BoxDecoration(
                        color: scheme.primaryContainer,
                        borderRadius: AppRadius.chip,
                      ),
                      child: Text(
                        l10n.you_tag,
                        style: textTheme.labelSmall?.copyWith(
                          color: scheme.onPrimaryContainer,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            for (int i = 0; i < participants.length; i++)
              ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 56),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.md,
                    AppSpacing.xxs,
                    AppSpacing.xxs,
                    AppSpacing.xxs,
                  ),
                  child: Row(
                    children: [
                      AppAvatar(
                        initial:
                            participants[i].user?.initial ?? participants[i].name,
                        seedText: participants[i].name,
                        size: 38,
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: Text(
                          participants[i].name,
                          style: textTheme.bodyLarge?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (participants[i].isExisting)
                        Padding(
                          padding: const EdgeInsets.only(right: AppSpacing.xxs),
                          child: Icon(
                            LucideIcons.star,
                            size: 16,
                            color: scheme.primary,
                          ),
                        ),
                      IconButton(
                        icon: Icon(
                          LucideIcons.x,
                          size: 18,
                          color: scheme.onSurfaceVariant,
                        ),
                        tooltip: l10n.cancel,
                        onPressed: () => onRemoveParticipant(i),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        AnimatedSwitcher(
          duration: AppMotion.durationOf(context, AppMotion.medium),
          switchInCurve: AppMotion.decelerate,
          switchOutCurve: AppMotion.accelerate,
          child: isAddingGuest
              ? KeyedSubtree(
                  key: addFieldKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Expanded(
                            child: TextField(
                              controller: addController,
                              focusNode: addFocusNode,
                              autofocus: true,
                              textCapitalization: TextCapitalization.words,
                              textInputAction: TextInputAction.next,
                              onSubmitted: (_) => onSubmitGuest(),
                              decoration: InputDecoration(
                                hintText: l10n.quick_player_name_hint,
                                prefixIcon: const Icon(
                                  LucideIcons.userPlus,
                                  size: 18,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: AppSpacing.xs),
                          IconButton.filledTonal(
                            icon: const Icon(LucideIcons.check, size: 20),
                            tooltip: l10n.add_player,
                            style: IconButton.styleFrom(
                              minimumSize: const Size(52, 52),
                              shape: RoundedRectangleBorder(
                                borderRadius: AppRadius.input,
                              ),
                            ),
                            onPressed: onSubmitGuest,
                          ),
                        ],
                      ),
                      _FavoriteSuggestions(
                        queryController: addController,
                        selectedIds: selectedIds,
                        onSelectFavorite: onSelectFavorite,
                      ),
                    ],
                  ),
                )
              : SizedBox(
                  key: const ValueKey('add_guest_button'),
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: onRevealInput,
                    icon: const Icon(LucideIcons.userPlus, size: 18),
                    label: Text(l10n.add_player),
                  ),
                ),
        ),
      ],
    );
  }
}

class _FavoriteSuggestions extends StatelessWidget {
  const _FavoriteSuggestions({
    required this.queryController,
    required this.selectedIds,
    required this.onSelectFavorite,
  });

  final TextEditingController queryController;
  final Set<int> selectedIds;
  final ValueChanged<User> onSelectFavorite;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Selector<UserController, List<User>>(
      selector: (_, controller) {
        final players = controller.players;
        if (players == null) return const <User>[];
        return players
            .where((u) => u.favorite && !u.isOwner && !u.isGuest)
            .toList(growable: false);
      },
      builder: (context, favorites, _) {
        if (favorites.isEmpty) return const SizedBox.shrink();

        return ValueListenableBuilder<TextEditingValue>(
          valueListenable: queryController,
          builder: (context, value, _) {
            final query = value.text.trim().toLowerCase();
            final suggestions = favorites
                .where((u) {
                  if (u.id != null && selectedIds.contains(u.id)) {
                    return false;
                  }
                  if (query.isEmpty) return true;
                  return u.name.toLowerCase().contains(query);
                })
                .toList(growable: false);

            if (suggestions.isEmpty) return const SizedBox.shrink();

            return Padding(
              padding: const EdgeInsets.only(top: AppSpacing.sm),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        LucideIcons.star,
                        size: 13,
                        color: scheme.primary,
                      ),
                      const SizedBox(width: AppSpacing.xxs),
                      Text(
                        l10n.favorites,
                        style: textTheme.labelMedium?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Wrap(
                    spacing: AppSpacing.xs,
                    runSpacing: AppSpacing.xs,
                    children: [
                      for (final fav in suggestions)
                        ActionChip(
                          avatar: AppAvatar(
                            initial: fav.initial,
                            seedText: fav.name,
                            size: 24,
                          ),
                          label: Text(
                            fav.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          onPressed: () => onSelectFavorite(fav),
                          materialTapTargetSize:
                              MaterialTapTargetSize.padded,
                        ),
                    ],
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}

class _FfaRoster extends StatelessWidget {
  const _FfaRoster({
    required this.players,
    required this.onPickPlayers,
    required this.onRemovePlayer,
  });

  final List<User> players;
  final VoidCallback onPickPlayers;
  final ValueChanged<User> onRemovePlayer;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final isDark = scheme.brightness == Brightness.dark;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppSectionHeader(
          title: l10n.players,
          trailing: _CountBadge(count: players.length),
        ),
        Material(
          color: isDark
              ? scheme.surfaceContainerLow
              : scheme.surfaceContainerLowest,
          shape: RoundedRectangleBorder(
            borderRadius: AppRadius.card,
            side: BorderSide(
              color:
                  scheme.outlineVariant.withValues(alpha: isDark ? 0.45 : 0.65),
              width: 1,
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (players.isEmpty)
                  Text(
                    l10n.empty_list(l10n.players),
                    style: textTheme.bodyMedium?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  )
                else
                  Wrap(
                    spacing: AppSpacing.xs,
                    runSpacing: AppSpacing.xs,
                    children: [
                      for (final user in players)
                        _RemovablePlayerChip(
                          user: user,
                          onRemove: () => onRemovePlayer(user),
                        ),
                    ],
                  ),
                const SizedBox(height: AppSpacing.md),
                Align(
                  alignment: Alignment.centerLeft,
                  child: FilledButton.tonalIcon(
                    onPressed: onPickPlayers,
                    icon: const Icon(LucideIcons.userPlus, size: 18),
                    label: Text(l10n.add_player),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _TeamsRoster extends StatelessWidget {
  const _TeamsRoster({
    required this.teamAPlayers,
    required this.teamBPlayers,
    required this.onPickTeamA,
    required this.onPickTeamB,
    required this.onRemoveTeamAPlayer,
    required this.onRemoveTeamBPlayer,
  });

  final List<User> teamAPlayers;
  final List<User> teamBPlayers;
  final VoidCallback onPickTeamA;
  final VoidCallback onPickTeamB;
  final ValueChanged<User> onRemoveTeamAPlayer;
  final ValueChanged<User> onRemoveTeamBPlayer;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppSectionHeader(title: l10n.teams),
        _TeamRosterBlock(
          teamName: '${l10n.team} A',
          players: teamAPlayers,
          onPickPlayers: onPickTeamA,
          onRemovePlayer: onRemoveTeamAPlayer,
        ),
        const SizedBox(height: AppSpacing.sm),
        _TeamRosterBlock(
          teamName: '${l10n.team} B',
          players: teamBPlayers,
          onPickPlayers: onPickTeamB,
          onRemovePlayer: onRemoveTeamBPlayer,
        ),
      ],
    );
  }
}

class _TeamRosterBlock extends StatelessWidget {
  const _TeamRosterBlock({
    required this.teamName,
    required this.players,
    required this.onPickPlayers,
    required this.onRemovePlayer,
  });

  final String teamName;
  final List<User> players;
  final VoidCallback onPickPlayers;
  final ValueChanged<User> onRemovePlayer;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final isDark = scheme.brightness == Brightness.dark;

    return Material(
      color:
          isDark ? scheme.surfaceContainerLow : scheme.surfaceContainerLowest,
      shape: RoundedRectangleBorder(
        borderRadius: AppRadius.card,
        side: BorderSide(
          color: scheme.outlineVariant.withValues(alpha: isDark ? 0.45 : 0.65),
          width: 1,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    teamName,
                    style: textTheme.titleMedium,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: AppSpacing.xs),
                _CountBadge(count: players.length),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            if (players.isEmpty)
              Text(
                l10n.empty_list(teamName),
                style: textTheme.bodyMedium?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              )
            else
              Wrap(
                spacing: AppSpacing.xs,
                runSpacing: AppSpacing.xs,
                children: [
                  for (final user in players)
                    _RemovablePlayerChip(
                      user: user,
                      onRemove: () => onRemovePlayer(user),
                    ),
                ],
              ),
            const SizedBox(height: AppSpacing.md),
            Align(
              alignment: Alignment.centerLeft,
              child: FilledButton.tonalIcon(
                onPressed: onPickPlayers,
                icon: const Icon(LucideIcons.userPlus, size: 18),
                label: Text(l10n.add_player),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RemovablePlayerChip extends StatelessWidget {
  const _RemovablePlayerChip({
    required this.user,
    required this.onRemove,
  });

  final User user;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    return InputChip(
      avatar: AppAvatar(
        initial: user.initial,
        seedText: user.name,
        size: 24,
        isHighlighted: user.isOwner,
      ),
      label: Text(
        user.name,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      deleteIcon: const Icon(LucideIcons.x, size: 16),
      onDeleted: onRemove,
      materialTapTargetSize: MaterialTapTargetSize.padded,
    );
  }
}

class _CountBadge extends StatelessWidget {
  const _CountBadge({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.xs + 2,
        vertical: 2,
      ),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHigh,
        borderRadius: AppRadius.chip,
      ),
      child: Text(
        '$count',
        style: textTheme.labelSmall
            ?.copyWith(color: scheme.onSurfaceVariant)
            .tabular,
      ),
    );
  }
}

class _GeneralaRulesSummary extends StatelessWidget {
  const _GeneralaRulesSummary();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final isDense = context.select<GameController, bool>(
      (c) => c.generalaDenseGrid,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppSectionHeader(title: l10n.generala_sheet_layout),
        AppSurfaceGroup(
          children: [
            Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SegmentedButton<bool>(
                    showSelectedIcon: false,
                    segments: [
                      ButtonSegment<bool>(
                        value: false,
                        icon: const Icon(LucideIcons.columns3, size: 16),
                        label: Text(
                          l10n.generala_view_scrollable,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      ButtonSegment<bool>(
                        value: true,
                        icon: const Icon(LucideIcons.layoutGrid, size: 16),
                        label: Text(
                          l10n.generala_view_full_grid,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                    selected: {isDense},
                    onSelectionChanged: (selection) {
                      if (selection.isNotEmpty) {
                        HapticFeedback.selectionClick();
                        context
                            .read<GameController>()
                            .setGeneralaDenseGrid(selection.first);
                      }
                    },
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    isDense
                        ? l10n.generala_dense_subtitle
                        : l10n.generala_quick_hint,
                    style: textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _QuickRulesSection extends StatelessWidget {
  const _QuickRulesSection({required this.fallbackGame});

  final Game fallbackGame;

  Future<void> _editTrucoScore(
    BuildContext context,
    GameController gameController,
    TrucoGame trucoGame,
  ) async {
    final l10n = AppLocalizations.of(context)!;
    final choice = await showAppChoiceSheet<TrucoScore>(
      context: context,
      title: l10n.target_score,
      items: AppConstants.trucoPossibleScores,
      selected: trucoGame.scoreInfo,
    );
    if (choice != null) {
      await gameController.updateScoreInfo(choice);
    }
  }

  Future<void> _editNormalTargetScore(
    BuildContext context,
    GameController gameController,
    Game game,
  ) async {
    final l10n = AppLocalizations.of(context)!;
    final raw = await showAppInputSheet(
      context: context,
      title: l10n.target_score,
      initialValue: game.targetScore.toString(),
      isNumber: true,
    );
    if (raw == null) return;
    final parsed = int.tryParse(raw.trim());
    if (parsed != null && parsed > 0) {
      await gameController.updateTargetScore(parsed);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return Consumer<GameController>(
      builder: (context, gameController, _) {
        final game = gameController.selectedGame ?? fallbackGame;
        final isTruco = game is TrucoGame;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AppSectionHeader(title: l10n.rules),
            AppSurfaceGroup(
              children: [
                AppSettingsRow(
                  icon: LucideIcons.flag,
                  title: l10n.target_score,
                  value: isTruco
                      ? game.scoreInfo.toString()
                      : game.targetScore.toString(),
                  onTap: () {
                    if (isTruco) {
                      _editTrucoScore(context, gameController, game);
                    } else {
                      _editNormalTargetScore(context, gameController, game);
                    }
                  },
                ),
                if (!isTruco) ...[
                  AppSwitchRow(
                    icon: LucideIcons.trophy,
                    title: l10n.target_score_wins,
                    value: game.targetScoreWins,
                    onChanged: (val) =>
                        gameController.updateTargetScoreWins(val),
                  ),
                  AppSettingsRow(
                    icon: LucideIcons.slidersHorizontal,
                    title: l10n.customize_game,
                    onTap: () => Navigator.pushNamed(
                      context,
                      GameSettings.routeName,
                    ),
                  ),
                ],
              ],
            ),
            if (!isTruco) ...[
              const SizedBox(height: AppSpacing.sm),
              AppSectionHeader(title: l10n.board_layout_label),
              AppSurfaceGroup(
                children: [
                  Padding(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        SegmentedButton<bool>(
                          showSelectedIcon: false,
                          segments: [
                            ButtonSegment<bool>(
                              value: false,
                              icon: const Icon(LucideIcons.columns3, size: 16),
                              label: Text(
                                l10n.generala_view_scrollable,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            ButtonSegment<bool>(
                              value: true,
                              icon:
                                  const Icon(LucideIcons.layoutGrid, size: 16),
                              label: Text(
                                l10n.generala_view_full_grid,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                          selected: {gameController.boardDenseGrid},
                          onSelectionChanged: (selection) {
                            if (selection.isNotEmpty) {
                              HapticFeedback.selectionClick();
                              gameController.setBoardDenseGrid(selection.first);
                            }
                          },
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          l10n.generala_dense_subtitle,
                          style: Theme.of(context)
                              .textTheme
                              .bodySmall
                              ?.copyWith(
                                color: Theme.of(context)
                                    .colorScheme
                                    .onSurfaceVariant,
                              ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ],
        );
      },
    );
  }
}

class _StickyStartBar extends StatelessWidget {
  const _StickyStartBar({
    required this.isStarting,
    required this.onStart,
  });

  final bool isStarting;
  final VoidCallback onStart;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final scheme = Theme.of(context).colorScheme;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: scheme.surface,
        border: Border(
          top: BorderSide(
            color: scheme.outlineVariant.withValues(alpha: 0.4),
            width: 1,
          ),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Align(
          heightFactor: 1,
          alignment: Alignment.center,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: isStarting ? null : onStart,
                  icon: isStarting
                      ? SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: scheme.onSurface.withValues(alpha: 0.38),
                          ),
                        )
                      : const Icon(LucideIcons.play, size: 18),
                  label: Text(l10n.start),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
