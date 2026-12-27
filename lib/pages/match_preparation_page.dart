import 'package:anotador/constants/const_variables.dart';
import 'package:anotador/controllers/game_controller.dart';
import 'package:anotador/controllers/match_controller.dart';
import 'package:anotador/controllers/user_controller.dart';
import 'package:anotador/model/game.dart';
import 'package:anotador/model/match.dart';
import 'package:anotador/model/team.dart';
import 'package:anotador/model/truco/truco_score.dart';
import 'package:anotador/model/truco_game.dart';
import 'package:anotador/model/user.dart';
import 'package:anotador/pages/game_settings.dart';
import 'package:anotador/pages/pick_players_page.dart';
import 'package:anotador/patterns/widget_view.dart';
import 'package:anotador/routes/routes.dart';
import 'package:anotador/themes/app_theme.dart';
import 'package:anotador/widgets/back_header.dart';
import 'package:anotador/widgets/custom_floating_action_button.dart';
import 'package:anotador/widgets/custom_text_button.dart';
import 'package:anotador/widgets/dialogs/input_dialog.dart';
import 'package:anotador/widgets/dialogs/single_choice_dialog.dart';
import 'package:flutter/material.dart';
import 'package:anotador/l10n/app_localizations.dart';
import 'package:line_icons/line_icons.dart';
import 'package:provider/provider.dart';
import 'package:settings_ui/settings_ui.dart';

enum _MatchMode { quick, ffa, teams }

class MatchPreparationScreen extends StatefulWidget {
  static const String routeName = "/match/preparation";
  final Game selectedGame;

  const MatchPreparationScreen({Key? key, required this.selectedGame})
      : super(key: key);

  @override
  _MatchPreparationScreenState createState() => _MatchPreparationScreenState();
}

class _MatchPreparationScreenState extends State<MatchPreparationScreen>
    with WidgetsBindingObserver {
  late MatchController _matchController;
  late GameController _gameController;
  late UserController _userController;
  _MatchMode _mode = _MatchMode.quick;
  List<User>? ffaList;
  List<User>? playersTeamA;
  List<User>? playersTeamB;
  late String teamAName = AppLocalizations.of(context)!.team + " A";
  late String teamBName = AppLocalizations.of(context)!.team + " B";

  late final TextEditingController _quickTeamAController =
      TextEditingController();
  late final TextEditingController _quickTeamBController =
      TextEditingController();

  User? _quickOwner;
  final List<String> _quickGuestNames = [];
  bool _isAddingQuickPlayer = false;
  final TextEditingController _quickAddController = TextEditingController();
  final FocusNode _quickAddFocusNode = FocusNode();
  final ScrollController _scrollController = ScrollController();
  final GlobalKey _quickAddKey = GlobalKey();
  double _lastBottomInset = 0;

  bool _quickInitialized = false;
  bool _isStarting = false;

  @override
  void initState() {
    WidgetsBinding.instance.addObserver(this);
    _matchController = Provider.of<MatchController>(context, listen: false);
    _gameController = Provider.of<GameController>(context, listen: false);
    _userController = Provider.of<UserController>(context, listen: false);
    _initGameController();
    checkMatchInProgress();
    super.initState();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_quickInitialized) {
      _quickInitialized = true;
      _initQuickSlots();
    }
  }

  @override
  void didChangeMetrics() {
    final views = WidgetsBinding.instance.platformDispatcher.views;
    if (views.isEmpty) return;
    final bottomInset = views.first.viewInsets.bottom;
    if (bottomInset != _lastBottomInset) {
      _lastBottomInset = bottomInset;
      if (bottomInset > 0 &&
          _isAddingQuickPlayer &&
          _quickAddFocusNode.hasFocus) {
        _scheduleScrollToQuickInput();
      }
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _quickTeamAController.dispose();
    _quickTeamBController.dispose();
    _quickAddController.dispose();
    _quickAddFocusNode.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _scheduleScrollToQuickInput() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final ctx = _quickAddKey.currentContext;
      if (ctx != null) {
        Scrollable.ensureVisible(
          ctx,
          alignment: 1.0,
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOut,
        );
      } else if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _initQuickSlots() async {
    final l10n = AppLocalizations.of(context)!;
    if (widget.selectedGame is TrucoGame) {
      _quickTeamAController.text = l10n.us;
      _quickTeamBController.text = l10n.them;
    } else {
      final owner = await _userController.getOwner();
      if (!mounted) return;
      setState(() {
        _quickOwner = owner;
      });
    }
  }

  void handleStartAddingQuickPlayer() {
    setState(() {
      _isAddingQuickPlayer = true;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _quickAddFocusNode.requestFocus();
        _scheduleScrollToQuickInput();
      }
    });
  }

  void handleSubmitQuickPlayer([String? _]) {
    final name = _quickAddController.text.trim();
    if (name.isEmpty) {
      _quickAddFocusNode.requestFocus();
      _scheduleScrollToQuickInput();
      return;
    }
    setState(() {
      _quickGuestNames.add(name);
      _quickAddController.clear();
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _quickAddFocusNode.requestFocus();
        _scheduleScrollToQuickInput();
      }
    });
  }

  void handleRemoveQuickGuestAt(int index) {
    setState(() {
      _quickGuestNames.removeAt(index);
    });
  }

  @override
  Widget build(BuildContext context) {
    return _MatchPreparationPhoneView(this);
  }

  Future<void> _initGameController() async {
    await _gameController.setSelected(widget.selectedGame);
  }

  Future<void> checkMatchInProgress() async {
    var m = await _matchController
        .getMatchInProgressByGameId(widget.selectedGame.id!);
    if (m != null && mounted) {
      _showMessageDialog(m, context);
    }
  }

  _showMessageDialog(Match m, BuildContext context) => showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => AlertDialog(
          title: Text(AppLocalizations.of(context)!.match_in_progress),
          content: Text(AppLocalizations.of(context)!.continue_match_question),
          actions: <Widget>[
            CustomTextButton(
                onTap: () => handleContinueMatch(m),
                text: AppLocalizations.of(context)!.accept),
            CustomTextButton(
                onTap: () => handleCancelMatchesByGameId(),
                text: AppLocalizations.of(context)!.cancel),
          ],
        ),
      );

  void handleContinueMatch(Match match) {
    Navigator.of(context).pop();
    _matchController.continueMatch(match);
    goToMatch();
  }

  void handleCancelMatchesByGameId() async {
    Navigator.of(context).pop();
    await _matchController.cancelMatchesByGameId(widget.selectedGame.id!);
  }

  void handleAddPlayerBtn(List<User>? alreadySelectedPlayers,
      List<User>? unavailablePlayers, Function(List<User>?) onPlayers) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => PickPlayersScreen(
            preSelectedUsers: alreadySelectedPlayers,
            unavailableUsers: unavailablePlayers,
            onConfirmSelection: onPlayers),
      ),
    );
  }

  void handleAddPlayerBtnToFFA() {
    handleAddPlayerBtn(
        ffaList, null, (players) => setState(() => ffaList = players));
  }

  void handleAddPlayerBtnToTeamA() {
    handleAddPlayerBtn(playersTeamA, playersTeamB,
        (players) => setState(() => playersTeamA = players));
  }

  void handleAddPlayerBtnToTeamB() {
    handleAddPlayerBtn(playersTeamB, playersTeamA,
        (players) => setState(() => playersTeamB = players));
  }

  void handleRemovePlayerFromFFA(User user) {
    setState(() {
      ffaList?.removeWhere((u) => u.id == user.id);
    });
  }

  void handleRemovePlayerFromTeamA(User user) {
    setState(() {
      playersTeamA?.removeWhere((u) => u.id == user.id);
    });
  }

  void handleRemovePlayerFromTeamB(User user) {
    setState(() {
      playersTeamB?.removeWhere((u) => u.id == user.id);
    });
  }

  void handleRulesTargetScoreChanged(int targetScore) {
    _gameController.updateTargetScore(targetScore);
  }

  //only for Truco
  void handleRulesScoreInfoChanged(TrucoScore scoreInfo) {
    _gameController.updateScoreInfo(scoreInfo);
  }

  void handleRulesTargetScoreWinsChanged(bool targetScoreWins) {
    _gameController.updateTargetScoreWins(targetScoreWins);
  }

  void handleMoreSettings(BuildContext context) {
    Navigator.pushNamed(context, GameSettings.routeName);
  }

  void handleModeChanged(_MatchMode nextMode) {
    setState(() {
      _mode = nextMode;
    });
  }

  Future<List<Team>?> _createQuickTeams() async {
    final l10n = AppLocalizations.of(context)!;
    final owner = _quickOwner ?? await _userController.getOwner();

    if (widget.selectedGame is TrucoGame) {
      final rawA = _quickTeamAController.text.trim();
      final rawB = _quickTeamBController.text.trim();
      final nameA = rawA.isEmpty ? l10n.us : rawA;
      final nameB = rawB.isEmpty ? l10n.them : rawB;

      final playerA = owner ?? await _userController.findOrCreateGuest(nameA);
      final playerB = await _userController.findOrCreateGuest(nameB);

      return [
        Team.createTeam([playerA], teamName: nameA).single,
        Team.createTeam([playerB], teamName: nameB).single,
      ];
    }

    final pending = _quickAddController.text.trim();
    if (pending.isNotEmpty) {
      _quickGuestNames.add(pending);
      _quickAddController.clear();
    }

    if (_quickGuestNames.isEmpty) {
      return null;
    }

    final List<Team> teams = [];
    if (owner != null) {
      teams.add(Team.createTeam([owner], teamName: owner.name).single);
    }
    for (final name in _quickGuestNames) {
      final guest = await _userController.findOrCreateGuest(name);
      teams.add(Team.createTeam([guest], teamName: name).single);
    }
    return teams.length >= 2 ? teams : null;
  }

  List<Team>? _createTeams() {
    List<Team> teams = [];
    if (_mode == _MatchMode.ffa && ffaList != null) {
      teams = Team.createTeam(ffaList!, oneTeamPerUser: true);
    } else if (_mode == _MatchMode.teams &&
        playersTeamA != null &&
        playersTeamB != null &&
        playersTeamA!.isNotEmpty &&
        playersTeamB!.isNotEmpty) {
      //TODO improve this to handle N teams
      var teamA = Team.createTeam(playersTeamA!, teamName: teamAName).single;
      var teamB = Team.createTeam(playersTeamB!, teamName: teamBName).single;

      teams.add(teamA);
      teams.add(teamB);
    }

    if (teams.isEmpty) return null;

    return teams;
  }

  Future<void> _showNoPlayersDialog() async {
    return showDialog<void>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text(AppLocalizations.of(context)!.no_selected_players),
          content: SingleChildScrollView(
            child: ListBody(
              children: <Widget>[
                Text(AppLocalizations.of(context)!.no_players_description),
              ],
            ),
          ),
          actions: <Widget>[
            TextButton(
              child: Text(AppLocalizations.of(context)!.back),
              onPressed: () {
                Navigator.of(context).pop();
              },
            ),
          ],
        );
      },
    );
  }

  Future<void> handleStartBtn() async {
    if (_isStarting) return;
    _isStarting = true;
    try {
      final List<Team>? teams = _mode == _MatchMode.quick
          ? await _createQuickTeams()
          : _createTeams();

      if (teams == null) {
        if (mounted) {
          _showNoPlayersDialog();
        }
        return;
      }

      final bool isFFA = _mode == _MatchMode.quick
          ? widget.selectedGame is! TrucoGame
          : _mode == _MatchMode.ffa;

      await _matchController.start(widget.selectedGame, isFFA, teams);
      if (mounted) {
        goToMatch();
      }
    } finally {
      _isStarting = false;
    }
  }

  void goToMatch() {
    Navigator.pushReplacementNamed(context, Routes.matchBoard);
  }
}

class _MatchPreparationPhoneView
    extends WidgetView<MatchPreparationScreen, _MatchPreparationScreenState> {
  const _MatchPreparationPhoneView(state, {Key? key}) : super(state, key: key);

  _showTargetScoreInputDialog(BuildContext context) async {
    var dialog = InputDialog(
        title: Text(AppLocalizations.of(context)!.target_score),
        isNumber: true,
        val: widget.selectedGame.targetScore.toString());
    String? valStr = await dialog.show(context);

    int? score = valStr != null ? int.tryParse(valStr) : null;
    if (score != null) {
      state.handleRulesTargetScoreChanged(score);
    }
  }

  void _showTrucoScoreSingleChoiceDialog(BuildContext context) async {
    var dialog = SingleChoiceDialog<TrucoScore>(
        title: Text(AppLocalizations.of(context)!.target_score +
            " (${AppLocalizations.of(context)!.bad_plus_good.toLowerCase()})"),
        items: AppConstants.trucoPossibleScores,
        selected: (widget.selectedGame as TrucoGame).scoreInfo);
    TrucoScore? trucoScore = await dialog.show(context);
    if (trucoScore != null) {
      state.handleRulesScoreInfoChanged(trucoScore);
    }
  }

  List<SettingsTile> _getQuickSettingsTiles(context) {
    List<SettingsTile> quickSettings = [
      SettingsTile(
        leading: const Icon(LineIcons.flagCheckered),
        title: Text(AppLocalizations.of(context)!.target_score),
        value: widget.selectedGame is! TrucoGame
            ? Text(widget.selectedGame.targetScore.toString())
            : Text(
                (widget.selectedGame as TrucoGame).scoreInfo.toString(),
              ),
        onPressed: widget.selectedGame is TrucoGame
            ? _showTrucoScoreSingleChoiceDialog
            : _showTargetScoreInputDialog,
      ),
    ];
    if (widget.selectedGame is! TrucoGame) {
      quickSettings.add(SettingsTile.switchTile(
        leading: const Icon(LineIcons.trophy),
        title: Text(AppLocalizations.of(context)!.target_score_wins),
        initialValue: widget.selectedGame.targetScoreWins,
        onToggle: widget.selectedGame is! TrucoGame
            ? state.handleRulesTargetScoreWinsChanged
            : null,
      ));
      quickSettings.add(SettingsTile(
        leading: const Icon(LineIcons.horizontalSliders),
        title: Text(AppLocalizations.of(context)!.customize_game),
        onPressed: state.handleMoreSettings,
      ));
    }
    return quickSettings;
  }

  Widget _buildSettingsList(BuildContext context) {
    return Consumer<GameController>(builder: (context, gameController, _) {
      return SettingsList(
        contentPadding: const EdgeInsetsDirectional.all(0),
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        darkTheme: SettingsThemeData(
          settingsListBackground: AppTheme.darkTheme.scaffoldBackgroundColor,
        ),
        lightTheme: SettingsThemeData(
          settingsListBackground: AppTheme.lightTheme.scaffoldBackgroundColor,
        ),
        sections: [
          SettingsSection(
            title: Text(
              AppLocalizations.of(context)!.rules,
              style: TextStyle(color: Theme.of(context).colorScheme.secondary),
            ),
            tiles: _getQuickSettingsTiles(context),
          ),
        ],
      );
    });
  }

  Widget _buildListHeader(
      String title, void Function() onAction, BuildContext context) {
    return Row(
      children: [
        Text(
          title,
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const Spacer(),
        CustomFloatingActionButton(
          onTap: onAction,
          iconData: LineIcons.plus,
        ),
      ],
    );
  }

  Widget _buildListBody(List<User>? elements, String emptyMsg,
      void Function(User) onRemove, BuildContext context) {
    if (elements == null || elements.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 16.0),
        child: Text(emptyMsg),
      );
    } else {
      return Wrap(
        spacing: 8.0,
        children: elements
            .map((e) => InputChip(
                  label: Text(e.name),
                  onDeleted: () => onRemove(e),
                ))
            .toList(),
      );
    }
  }

  Widget _buildQuickSection(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    if (widget.selectedGame is TrucoGame) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 8.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(bottom: 8.0),
              child: TextField(
                controller: state._quickTeamAController,
                decoration: InputDecoration(
                  isDense: true,
                  filled: true,
                  labelText: '${l10n.team} A',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10.0),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(bottom: 8.0),
              child: TextField(
                controller: state._quickTeamBController,
                decoration: InputDecoration(
                  isDense: true,
                  filled: true,
                  labelText: '${l10n.team} B',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10.0),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
            ),
          ],
        ),
      );
    }

    final ownerName = state._quickOwner?.name ?? l10n.player_number(1);
    final ownerInitial = state._quickOwner?.initial ??
        (ownerName.isNotEmpty ? ownerName[0].toUpperCase() : '?');

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 8.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Card(
            margin: const EdgeInsets.only(bottom: 8.0),
            child: ListTile(
              dense: true,
              leading: CircleAvatar(
                radius: 16,
                backgroundColor: Theme.of(context).colorScheme.secondary,
                child: Text(
                  ownerInitial,
                  style: TextStyle(
                    fontSize: 14,
                    color: Theme.of(context).colorScheme.surface,
                  ),
                ),
              ),
              title: Row(
                children: [
                  Flexible(
                    child: Text(
                      ownerName,
                      style: const TextStyle(fontWeight: FontWeight.bold),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: Theme.of(context)
                          .colorScheme
                          .secondary
                          .withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      l10n.you_tag,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: Theme.of(context).colorScheme.secondary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          for (int i = 0; i < state._quickGuestNames.length; i++)
            Card(
              margin: const EdgeInsets.only(bottom: 8.0),
              child: ListTile(
                dense: true,
                leading: CircleAvatar(
                  radius: 16,
                  backgroundColor:
                      Theme.of(context).colorScheme.secondaryContainer,
                  child: Text(
                    state._quickGuestNames[i][0].toUpperCase(),
                    style: TextStyle(
                      fontSize: 14,
                      color: Theme.of(context).colorScheme.onSecondaryContainer,
                    ),
                  ),
                ),
                title: Text(state._quickGuestNames[i]),
                trailing: IconButton(
                  icon: const Icon(LineIcons.times, size: 18),
                  onPressed: () => state.handleRemoveQuickGuestAt(i),
                ),
              ),
            ),
          const SizedBox(height: 4),
          if (!state._isAddingQuickPlayer)
            OutlinedButton.icon(
              icon: const Icon(LineIcons.plus),
              label: Text(l10n.add_player),
              onPressed: state.handleStartAddingQuickPlayer,
            )
          else
            TextField(
              key: state._quickAddKey,
              controller: state._quickAddController,
              focusNode: state._quickAddFocusNode,
              autofocus: true,
              scrollPadding: const EdgeInsets.all(16.0),
              textCapitalization: TextCapitalization.words,
              textInputAction: TextInputAction.next,
              onEditingComplete: () {},
              onSubmitted: state.handleSubmitQuickPlayer,
              decoration: InputDecoration(
                isDense: true,
                filled: true,
                hintText: l10n.quick_player_name_hint,
                prefixIcon: const Icon(LineIcons.userPlus),
                suffixIcon: IconButton(
                  icon: const Icon(LineIcons.check),
                  onPressed: state.handleSubmitQuickPlayer,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10.0),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildFFASection(BuildContext context) {
    var playersStr = AppLocalizations.of(context)!.players;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildListHeader(playersStr, state.handleAddPlayerBtnToFFA, context),
          _buildListBody(
              state.ffaList,
              AppLocalizations.of(context)!.empty_list(playersStr),
              state.handleRemovePlayerFromFFA,
              context)
        ],
      ),
    );
  }

  Widget _buildTeamASection(BuildContext context) {
    var teamAName = AppLocalizations.of(context)!.team + " A";
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildListHeader(teamAName, state.handleAddPlayerBtnToTeamA, context),
          _buildListBody(
              state.playersTeamA,
              AppLocalizations.of(context)!.empty_list(teamAName),
              state.handleRemovePlayerFromTeamA,
              context)
        ],
      ),
    );
  }

  Widget _buildTeamBSection(BuildContext context) {
    var teamBName = AppLocalizations.of(context)!.team + " B";
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildListHeader(teamBName, state.handleAddPlayerBtnToTeamB, context),
          _buildListBody(
              state.playersTeamB,
              AppLocalizations.of(context)!.empty_list(teamBName),
              state.handleRemovePlayerFromTeamB,
              context)
        ],
      ),
    );
  }

  Widget _buldTeamsSection(BuildContext context) {
    return Column(
      children: [_buildTeamASection(context), _buildTeamBSection(context)],
    );
  }

  Widget _buildBody(BuildContext context) {
    switch (state._mode) {
      case _MatchMode.quick:
        return _buildQuickSection(context);
      case _MatchMode.ffa:
        return _buildFFASection(context);
      case _MatchMode.teams:
        return _buldTeamsSection(context);
    }
  }

  Widget _buildModeSelector(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return SizedBox(
      width: double.infinity,
      child: SegmentedButton<_MatchMode>(
        segments: [
          ButtonSegment<_MatchMode>(
            value: _MatchMode.quick,
            label: Text(l10n.quick_match),
            icon: const Icon(Icons.bolt),
          ),
          ButtonSegment<_MatchMode>(
            value: _MatchMode.ffa,
            label: Text(l10n.ffa),
          ),
          ButtonSegment<_MatchMode>(
            value: _MatchMode.teams,
            label: Text(l10n.teams),
          ),
        ],
        selected: {state._mode},
        onSelectionChanged: (selection) =>
            state.handleModeChanged(selection.first),
      ),
    );
  }

  Widget _buildStartButton(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.secondary,
          borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(60.0),
              topRight: Radius.circular(60.0)),
          boxShadow: [
            BoxShadow(
              color: Colors.grey.withValues(alpha: 0.6),
              spreadRadius: 3,
              blurRadius: 10,
              offset: const Offset(0, -1), // changes position of shadow
            ),
          ]),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(60.0),
              topRight: Radius.circular(60.0)),
          onTap: state.handleStartBtn,
          child: SafeArea(
            top: false,
            child: SizedBox(
              height: 50,
              child: Center(
                child: Text(
                  AppLocalizations.of(context)!.start,
                  style: TextStyle(
                      fontSize: 20,
                      color: Theme.of(context).colorScheme.primaryContainer),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: BackHeader(title: AppLocalizations.of(context)!.new_match),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              controller: state._scrollController,
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: const EdgeInsets.only(bottom: 16.0),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.start,
                children: [
                  _buildSettingsList(context),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16.0, vertical: 8.0),
                    child: _buildModeSelector(context),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16.0),
                    child: _buildBody(context),
                  ),
                ],
              ),
            ),
          ),
          _buildStartButton(context),
        ],
      ),
    );
  }
}
