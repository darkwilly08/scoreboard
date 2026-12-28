import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_es.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegates.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        ...GlobalMaterialLocalizations.delegates,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('es'),
  ];

  /// No description provided for @title.
  ///
  /// In en, this message translates to:
  /// **'Scoreboard'**
  String get title;

  /// No description provided for @version.
  ///
  /// In en, this message translates to:
  /// **'Version'**
  String get version;

  /// No description provided for @home.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get home;

  /// No description provided for @settings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settings;

  /// No description provided for @interface.
  ///
  /// In en, this message translates to:
  /// **'Interface'**
  String get interface;

  /// No description provided for @language.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get language;

  /// No description provided for @es.
  ///
  /// In en, this message translates to:
  /// **'Spanish'**
  String get es;

  /// No description provided for @en.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get en;

  /// No description provided for @theme.
  ///
  /// In en, this message translates to:
  /// **'Theme'**
  String get theme;

  /// No description provided for @light_theme.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get light_theme;

  /// No description provided for @dark_theme.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get dark_theme;

  /// No description provided for @languageSelector.
  ///
  /// In en, this message translates to:
  /// **'Select the language'**
  String get languageSelector;

  /// No description provided for @players.
  ///
  /// In en, this message translates to:
  /// **'Players'**
  String get players;

  /// No description provided for @add_player.
  ///
  /// In en, this message translates to:
  /// **'Add player'**
  String get add_player;

  /// No description provided for @input_name.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get input_name;

  /// No description provided for @input_initial.
  ///
  /// In en, this message translates to:
  /// **'Initial'**
  String get input_initial;

  /// No description provided for @favorite.
  ///
  /// In en, this message translates to:
  /// **'Favorite'**
  String get favorite;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @save.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get save;

  /// No description provided for @error_field_mandatory.
  ///
  /// In en, this message translates to:
  /// **'This field is mandatory'**
  String get error_field_mandatory;

  /// No description provided for @edit_player.
  ///
  /// In en, this message translates to:
  /// **'Edit player'**
  String get edit_player;

  /// No description provided for @no_selected_players.
  ///
  /// In en, this message translates to:
  /// **'No selected players'**
  String get no_selected_players;

  /// No description provided for @no_players_description.
  ///
  /// In en, this message translates to:
  /// **'Wait! You need to add players or teams before starting the match.'**
  String get no_players_description;

  /// No description provided for @back.
  ///
  /// In en, this message translates to:
  /// **'Go back'**
  String get back;

  /// No description provided for @page_not_found.
  ///
  /// In en, this message translates to:
  /// **'Page not found'**
  String get page_not_found;

  /// No description provided for @comingSoon.
  ///
  /// In en, this message translates to:
  /// **'Coming soon...'**
  String get comingSoon;

  /// No description provided for @player_added_success.
  ///
  /// In en, this message translates to:
  /// **'{name} was added successfuly!'**
  String player_added_success(String name);

  /// No description provided for @player_edited_success.
  ///
  /// In en, this message translates to:
  /// **'{name} was edited successfuly!'**
  String player_edited_success(String name);

  /// No description provided for @player_removed_success.
  ///
  /// In en, this message translates to:
  /// **'{name} deleted'**
  String player_removed_success(String name);

  /// No description provided for @start.
  ///
  /// In en, this message translates to:
  /// **'Start'**
  String get start;

  /// No description provided for @teams.
  ///
  /// In en, this message translates to:
  /// **'Teams'**
  String get teams;

  /// No description provided for @team.
  ///
  /// In en, this message translates to:
  /// **'Team'**
  String get team;

  /// No description provided for @ffa.
  ///
  /// In en, this message translates to:
  /// **'FFA'**
  String get ffa;

  /// No description provided for @new_match.
  ///
  /// In en, this message translates to:
  /// **'New match'**
  String get new_match;

  /// No description provided for @empty_list.
  ///
  /// In en, this message translates to:
  /// **'{name} list is empty'**
  String empty_list(String name);

  /// No description provided for @match_in_progress.
  ///
  /// In en, this message translates to:
  /// **'There\'s a match in progress'**
  String get match_in_progress;

  /// No description provided for @continue_match_question.
  ///
  /// In en, this message translates to:
  /// **'Do you want to continue the ongoing match?'**
  String get continue_match_question;

  /// No description provided for @are_you_sure.
  ///
  /// In en, this message translates to:
  /// **'Are you sure?'**
  String get are_you_sure;

  /// No description provided for @match_available_later.
  ///
  /// In en, this message translates to:
  /// **'The match will be available to continue it later'**
  String get match_available_later;

  /// No description provided for @games.
  ///
  /// In en, this message translates to:
  /// **'Games'**
  String get games;

  /// No description provided for @stats.
  ///
  /// In en, this message translates to:
  /// **'Stats'**
  String get stats;

  /// No description provided for @accept.
  ///
  /// In en, this message translates to:
  /// **'Accept'**
  String get accept;

  /// No description provided for @rules.
  ///
  /// In en, this message translates to:
  /// **'Rules'**
  String get rules;

  /// No description provided for @basic.
  ///
  /// In en, this message translates to:
  /// **'Basic'**
  String get basic;

  /// No description provided for @target_score_wins.
  ///
  /// In en, this message translates to:
  /// **'Target score wins'**
  String get target_score_wins;

  /// No description provided for @customize_game.
  ///
  /// In en, this message translates to:
  /// **'Customize game'**
  String get customize_game;

  /// No description provided for @game_name.
  ///
  /// In en, this message translates to:
  /// **'Game name'**
  String get game_name;

  /// No description provided for @scoreboard_type.
  ///
  /// In en, this message translates to:
  /// **'Scoreboard type'**
  String get scoreboard_type;

  /// No description provided for @is_negative_allowed.
  ///
  /// In en, this message translates to:
  /// **'Allows negative scores'**
  String get is_negative_allowed;

  /// No description provided for @target_score.
  ///
  /// In en, this message translates to:
  /// **'Target score'**
  String get target_score;

  /// No description provided for @more_settings.
  ///
  /// In en, this message translates to:
  /// **'More rules'**
  String get more_settings;

  /// No description provided for @bad_plus_good.
  ///
  /// In en, this message translates to:
  /// **'Bad + Good'**
  String get bad_plus_good;

  /// No description provided for @restart_match.
  ///
  /// In en, this message translates to:
  /// **'Restart match'**
  String get restart_match;

  /// No description provided for @exit.
  ///
  /// In en, this message translates to:
  /// **'Exit'**
  String get exit;

  /// No description provided for @add_team.
  ///
  /// In en, this message translates to:
  /// **'Add Team'**
  String get add_team;

  /// No description provided for @onboarding_welcome_title.
  ///
  /// In en, this message translates to:
  /// **'Welcome to the Scoreboard App!'**
  String get onboarding_welcome_title;

  /// No description provided for @onboarding_welcome_description.
  ///
  /// In en, this message translates to:
  /// **'Here you can keep score of popular card and dice games and also create your own'**
  String get onboarding_welcome_description;

  /// No description provided for @onboarding_letsgo_title.
  ///
  /// In en, this message translates to:
  /// **'Let’s get started!'**
  String get onboarding_letsgo_title;

  /// No description provided for @onboarding_letsgo_description.
  ///
  /// In en, this message translates to:
  /// **'Write down your name and start keeping track of your wins!'**
  String get onboarding_letsgo_description;

  /// No description provided for @onboarding_quote.
  ///
  /// In en, this message translates to:
  /// **'While playing Uno remember: Safety first'**
  String get onboarding_quote;

  /// No description provided for @onboarding_missing_name.
  ///
  /// In en, this message translates to:
  /// **'Please tell us your name'**
  String get onboarding_missing_name;

  /// No description provided for @display_name.
  ///
  /// In en, this message translates to:
  /// **'Display name'**
  String get display_name;

  /// No description provided for @done.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get done;

  /// No description provided for @new_game.
  ///
  /// In en, this message translates to:
  /// **'New game'**
  String get new_game;

  /// No description provided for @max.
  ///
  /// In en, this message translates to:
  /// **'Max'**
  String get max;

  /// No description provided for @min.
  ///
  /// In en, this message translates to:
  /// **'Min'**
  String get min;

  /// No description provided for @step.
  ///
  /// In en, this message translates to:
  /// **'Step'**
  String get step;

  /// No description provided for @np_title.
  ///
  /// In en, this message translates to:
  /// **'Popup - number picker'**
  String get np_title;

  /// No description provided for @np_max_title.
  ///
  /// In en, this message translates to:
  /// **'Max value'**
  String get np_max_title;

  /// No description provided for @np_max_description.
  ///
  /// In en, this message translates to:
  /// **'The highest score on the selector. You can still type in higher values manually.'**
  String get np_max_description;

  /// No description provided for @np_min_title.
  ///
  /// In en, this message translates to:
  /// **'Min value'**
  String get np_min_title;

  /// No description provided for @np_min_description.
  ///
  /// In en, this message translates to:
  /// **'The lowest score on the selector. You can still type in lower values manually.'**
  String get np_min_description;

  /// No description provided for @np_step_title.
  ///
  /// In en, this message translates to:
  /// **'Step value'**
  String get np_step_title;

  /// No description provided for @np_step_description.
  ///
  /// In en, this message translates to:
  /// **'Resolution of the selector. With a step of 10, the options would be 0, 10, 20, 30 and so on.'**
  String get np_step_description;

  /// No description provided for @np_max_error.
  ///
  /// In en, this message translates to:
  /// **'Number picker max value must be lower or equal to target score ({targetScore})'**
  String np_max_error(int targetScore);

  /// No description provided for @np_min_error.
  ///
  /// In en, this message translates to:
  /// **'Number picker min value must be lower than number picker max value ({npMaxVal})'**
  String np_min_error(int npMaxVal);

  /// No description provided for @np_step_error.
  ///
  /// In en, this message translates to:
  /// **'Number picker step value must be greater than 0'**
  String get np_step_error;

  /// No description provided for @game_name_missing.
  ///
  /// In en, this message translates to:
  /// **'Please add a game title to continue!'**
  String get game_name_missing;

  /// No description provided for @table_header_game.
  ///
  /// In en, this message translates to:
  /// **'Game'**
  String get table_header_game;

  /// No description provided for @table_header_my_team.
  ///
  /// In en, this message translates to:
  /// **'My Team'**
  String get table_header_my_team;

  /// No description provided for @table_header_opponent.
  ///
  /// In en, this message translates to:
  /// **'Opponents'**
  String get table_header_opponent;

  /// No description provided for @table_header_date.
  ///
  /// In en, this message translates to:
  /// **'Date'**
  String get table_header_date;

  /// No description provided for @table_header_score.
  ///
  /// In en, this message translates to:
  /// **'Score'**
  String get table_header_score;

  /// No description provided for @history.
  ///
  /// In en, this message translates to:
  /// **'History'**
  String get history;

  /// No description provided for @backup.
  ///
  /// In en, this message translates to:
  /// **'Data backup'**
  String get backup;

  /// No description provided for @manual.
  ///
  /// In en, this message translates to:
  /// **'Manual'**
  String get manual;

  /// No description provided for @restore.
  ///
  /// In en, this message translates to:
  /// **'Data restore'**
  String get restore;

  /// No description provided for @pick_backup_file.
  ///
  /// In en, this message translates to:
  /// **'Pick backup file'**
  String get pick_backup_file;

  /// No description provided for @backup_options_title.
  ///
  /// In en, this message translates to:
  /// **'Backup options'**
  String get backup_options_title;

  /// No description provided for @local_backup.
  ///
  /// In en, this message translates to:
  /// **'Manual backup'**
  String get local_backup;

  /// No description provided for @google_drive_backup.
  ///
  /// In en, this message translates to:
  /// **'Google Drive'**
  String get google_drive_backup;

  /// No description provided for @backup_success.
  ///
  /// In en, this message translates to:
  /// **'Backup saved in Download folder successfully'**
  String get backup_success;

  /// No description provided for @access_denied.
  ///
  /// In en, this message translates to:
  /// **'Access denied'**
  String get access_denied;

  /// No description provided for @access_denied_description.
  ///
  /// In en, this message translates to:
  /// **'You need to grant file access permission in order to download the backup file. Please open the app settings and grant the permission.'**
  String get access_denied_description;

  /// No description provided for @filters.
  ///
  /// In en, this message translates to:
  /// **'Filters'**
  String get filters;

  /// No description provided for @restore_success.
  ///
  /// In en, this message translates to:
  /// **'Data restored successfully'**
  String get restore_success;

  /// No description provided for @reload.
  ///
  /// In en, this message translates to:
  /// **'Reload'**
  String get reload;

  /// No description provided for @restore_error_invalid_file.
  ///
  /// In en, this message translates to:
  /// **'The file is not valid. Please select a valid backup file with the .db extension'**
  String get restore_error_invalid_file;

  /// No description provided for @restore_error_general.
  ///
  /// In en, this message translates to:
  /// **'Error restoring backup'**
  String get restore_error_general;

  /// No description provided for @restore_success_message.
  ///
  /// In en, this message translates to:
  /// **'We need to reload the app to apply the changes'**
  String get restore_success_message;

  /// No description provided for @quick_match.
  ///
  /// In en, this message translates to:
  /// **'Quick'**
  String get quick_match;

  /// No description provided for @favorites.
  ///
  /// In en, this message translates to:
  /// **'Favorites'**
  String get favorites;

  /// No description provided for @other_players.
  ///
  /// In en, this message translates to:
  /// **'Other players'**
  String get other_players;

  /// No description provided for @search_players.
  ///
  /// In en, this message translates to:
  /// **'Search players...'**
  String get search_players;

  /// No description provided for @guest_only_this_match.
  ///
  /// In en, this message translates to:
  /// **'Only this match (Guest)'**
  String get guest_only_this_match;

  /// No description provided for @quick_add_player.
  ///
  /// In en, this message translates to:
  /// **'Quick add'**
  String get quick_add_player;

  /// No description provided for @add_as_guest.
  ///
  /// In en, this message translates to:
  /// **'Add \"{name}\"...'**
  String add_as_guest(String name);

  /// No description provided for @player_number.
  ///
  /// In en, this message translates to:
  /// **'Player {number}'**
  String player_number(int number);

  /// No description provided for @us.
  ///
  /// In en, this message translates to:
  /// **'Us'**
  String get us;

  /// No description provided for @them.
  ///
  /// In en, this message translates to:
  /// **'Them'**
  String get them;

  /// No description provided for @me_tag.
  ///
  /// In en, this message translates to:
  /// **'Me'**
  String get me_tag;

  /// No description provided for @you_tag.
  ///
  /// In en, this message translates to:
  /// **'You'**
  String get you_tag;

  /// No description provided for @quick_player_name_hint.
  ///
  /// In en, this message translates to:
  /// **'Player name...'**
  String get quick_player_name_hint;

  /// No description provided for @number_of_players.
  ///
  /// In en, this message translates to:
  /// **'Number of players'**
  String get number_of_players;

  /// No description provided for @no_search_results.
  ///
  /// In en, this message translates to:
  /// **'No players found'**
  String get no_search_results;

  /// No description provided for @delete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get delete;

  /// No description provided for @delete_game.
  ///
  /// In en, this message translates to:
  /// **'Delete game'**
  String get delete_game;

  /// No description provided for @delete_game_message.
  ///
  /// In en, this message translates to:
  /// **'Remove \"{name}\" from your games list? Past match history will be kept.'**
  String delete_game_message(String name);

  /// No description provided for @game_deleted_success.
  ///
  /// In en, this message translates to:
  /// **'{name} deleted'**
  String game_deleted_success(String name);

  /// No description provided for @generala_rule_summary.
  ///
  /// In en, this message translates to:
  /// **'11 categories · Sheet'**
  String get generala_rule_summary;

  /// No description provided for @generala_category_header.
  ///
  /// In en, this message translates to:
  /// **'Play'**
  String get generala_category_header;

  /// No description provided for @generala_escalera.
  ///
  /// In en, this message translates to:
  /// **'Straight'**
  String get generala_escalera;

  /// No description provided for @generala_full.
  ///
  /// In en, this message translates to:
  /// **'Full'**
  String get generala_full;

  /// No description provided for @generala_poker.
  ///
  /// In en, this message translates to:
  /// **'Poker'**
  String get generala_poker;

  /// No description provided for @generala_generala.
  ///
  /// In en, this message translates to:
  /// **'Generala'**
  String get generala_generala;

  /// No description provided for @generala_doble.
  ///
  /// In en, this message translates to:
  /// **'Double'**
  String get generala_doble;

  /// No description provided for @generala_servida_short.
  ///
  /// In en, this message translates to:
  /// **'S'**
  String get generala_servida_short;

  /// No description provided for @generala_servida_label.
  ///
  /// In en, this message translates to:
  /// **'First roll'**
  String get generala_servida_label;

  /// No description provided for @generala_crossed_label.
  ///
  /// In en, this message translates to:
  /// **'Crossed out'**
  String get generala_crossed_label;

  /// No description provided for @generala_empty_label.
  ///
  /// In en, this message translates to:
  /// **'Empty'**
  String get generala_empty_label;

  /// No description provided for @generala_undo.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get generala_undo;

  /// No description provided for @generala_round.
  ///
  /// In en, this message translates to:
  /// **'R{current}/{total}'**
  String generala_round(int current, int total);

  /// No description provided for @generala_servida_title.
  ///
  /// In en, this message translates to:
  /// **'Generala Servida!'**
  String get generala_servida_title;

  /// No description provided for @generala_servida_subtitle.
  ///
  /// In en, this message translates to:
  /// **'{name} won instantly on first roll'**
  String generala_servida_subtitle(String name);

  /// No description provided for @generala_finished_title.
  ///
  /// In en, this message translates to:
  /// **'Match finished'**
  String get generala_finished_title;

  /// No description provided for @generala_tie_subtitle.
  ///
  /// In en, this message translates to:
  /// **'Tie for first place'**
  String get generala_tie_subtitle;

  /// No description provided for @generala_winner_subtitle.
  ///
  /// In en, this message translates to:
  /// **'{name} wins'**
  String generala_winner_subtitle(String name);

  /// No description provided for @generala_new_game.
  ///
  /// In en, this message translates to:
  /// **'New match'**
  String get generala_new_game;

  /// No description provided for @generala_keep_playing.
  ///
  /// In en, this message translates to:
  /// **'Keep playing'**
  String get generala_keep_playing;

  /// No description provided for @generala_rematch.
  ///
  /// In en, this message translates to:
  /// **'Rematch'**
  String get generala_rematch;

  /// No description provided for @generala_view_sheet.
  ///
  /// In en, this message translates to:
  /// **'View sheet'**
  String get generala_view_sheet;

  /// No description provided for @generala_quick_hint.
  ///
  /// In en, this message translates to:
  /// **'Tap to cycle · Hold to cross out'**
  String get generala_quick_hint;

  /// No description provided for @generala_active_turn.
  ///
  /// In en, this message translates to:
  /// **'{name}\'s turn'**
  String generala_active_turn(String name);

  /// No description provided for @generala_sheet_layout.
  ///
  /// In en, this message translates to:
  /// **'Sheet layout'**
  String get generala_sheet_layout;

  /// No description provided for @board_layout_label.
  ///
  /// In en, this message translates to:
  /// **'Board layout'**
  String get board_layout_label;

  /// No description provided for @generala_view_scrollable.
  ///
  /// In en, this message translates to:
  /// **'Scroll'**
  String get generala_view_scrollable;

  /// No description provided for @generala_view_full_grid.
  ///
  /// In en, this message translates to:
  /// **'Full grid'**
  String get generala_view_full_grid;

  /// No description provided for @generala_dense_subtitle.
  ///
  /// In en, this message translates to:
  /// **'Show all players at once without horizontal scrolling'**
  String get generala_dense_subtitle;

  /// No description provided for @undo.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get undo;

  /// No description provided for @quick_score_section.
  ///
  /// In en, this message translates to:
  /// **'Quick scoring'**
  String get quick_score_section;

  /// No description provided for @require_long_press_title.
  ///
  /// In en, this message translates to:
  /// **'Require long press'**
  String get require_long_press_title;

  /// No description provided for @require_long_press_subtitle_on.
  ///
  /// In en, this message translates to:
  /// **'Long press a column (~300 ms) to scrub up or down for points'**
  String get require_long_press_subtitle_on;

  /// No description provided for @require_long_press_subtitle_off.
  ///
  /// In en, this message translates to:
  /// **'Tap to add the base step, then keep tapping or drag immediately; long press also scrubs anytime'**
  String get require_long_press_subtitle_off;

  /// No description provided for @show_round_deltas_title.
  ///
  /// In en, this message translates to:
  /// **'Show round change'**
  String get show_round_deltas_title;

  /// No description provided for @show_round_deltas_subtitle.
  ///
  /// In en, this message translates to:
  /// **'Shows +xxx / -xxx above each score starting from the second round'**
  String get show_round_deltas_subtitle;

  /// No description provided for @home_in_progress_label.
  ///
  /// In en, this message translates to:
  /// **'Match in progress'**
  String get home_in_progress_label;

  /// No description provided for @home_resume_match.
  ///
  /// In en, this message translates to:
  /// **'Resume'**
  String get home_resume_match;

  /// No description provided for @home_last_session_label.
  ///
  /// In en, this message translates to:
  /// **'Last session · {date}'**
  String home_last_session_label(String date);

  /// No description provided for @home_date_today.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get home_date_today;

  /// No description provided for @home_date_yesterday.
  ///
  /// In en, this message translates to:
  /// **'Yesterday'**
  String get home_date_yesterday;

  /// No description provided for @home_day_single_won.
  ///
  /// In en, this message translates to:
  /// **'You won at {game}'**
  String home_day_single_won(String game);

  /// No description provided for @home_day_single_lost.
  ///
  /// In en, this message translates to:
  /// **'You lost at {game}'**
  String home_day_single_lost(String game);

  /// No description provided for @home_day_single_played.
  ///
  /// In en, this message translates to:
  /// **'1 match of {game}'**
  String home_day_single_played(String game);

  /// No description provided for @home_day_undefeated.
  ///
  /// In en, this message translates to:
  /// **'Undefeated! {won} of {total} won'**
  String home_day_undefeated(int won, int total);

  /// No description provided for @home_day_winless.
  ///
  /// In en, this message translates to:
  /// **'0 of {total} — time for a rematch'**
  String home_day_winless(int total);

  /// No description provided for @home_day_mixed.
  ///
  /// In en, this message translates to:
  /// **'You won {won} of {total}'**
  String home_day_mixed(int won, int total);

  /// No description provided for @home_day_played_only.
  ///
  /// In en, this message translates to:
  /// **'{total} matches played'**
  String home_day_played_only(int total);

  /// No description provided for @home_win_short.
  ///
  /// In en, this message translates to:
  /// **'W'**
  String get home_win_short;

  /// No description provided for @home_loss_short.
  ///
  /// In en, this message translates to:
  /// **'L'**
  String get home_loss_short;

  /// No description provided for @home_welcome_title.
  ///
  /// In en, this message translates to:
  /// **'Ready to keep score?'**
  String get home_welcome_title;

  /// No description provided for @home_welcome_subtitle.
  ///
  /// In en, this message translates to:
  /// **'Pick a game below or create your own.'**
  String get home_welcome_subtitle;

  /// No description provided for @home_create_custom_game_title.
  ///
  /// In en, this message translates to:
  /// **'Create custom game'**
  String get home_create_custom_game_title;

  /// No description provided for @home_create_custom_game_subtitle.
  ///
  /// In en, this message translates to:
  /// **'Set your own rules & target score'**
  String get home_create_custom_game_subtitle;

  /// No description provided for @home_phrase_undefeated_1.
  ///
  /// In en, this message translates to:
  /// **'Undefeated ({won}/{total}). Anyone else?'**
  String home_phrase_undefeated_1(int won, int total);

  /// No description provided for @home_phrase_undefeated_2.
  ///
  /// In en, this message translates to:
  /// **'Clean sweep. Too easy.'**
  String get home_phrase_undefeated_2;

  /// No description provided for @home_phrase_undefeated_3.
  ///
  /// In en, this message translates to:
  /// **'Unstoppable. Who’s next?'**
  String get home_phrase_undefeated_3;

  /// No description provided for @home_phrase_majority_win_1.
  ///
  /// In en, this message translates to:
  /// **'Solid run — won {won} of {total}.'**
  String home_phrase_majority_win_1(int won, int total);

  /// No description provided for @home_phrase_majority_win_2.
  ///
  /// In en, this message translates to:
  /// **'On a roll ({won}/{total}). Keep it going?'**
  String home_phrase_majority_win_2(int won, int total);

  /// No description provided for @home_phrase_majority_win_3.
  ///
  /// In en, this message translates to:
  /// **'Good session. Rematch?'**
  String get home_phrase_majority_win_3;

  /// No description provided for @home_phrase_even_1.
  ///
  /// In en, this message translates to:
  /// **'Neck and neck ({won}/{total}). Tiebreaker?'**
  String home_phrase_even_1(int won, int total);

  /// No description provided for @home_phrase_even_2.
  ///
  /// In en, this message translates to:
  /// **'Dead even. Time to settle it.'**
  String get home_phrase_even_2;

  /// No description provided for @home_phrase_even_3.
  ///
  /// In en, this message translates to:
  /// **'Split the room. One more?'**
  String get home_phrase_even_3;

  /// No description provided for @home_phrase_majority_loss_1.
  ///
  /// In en, this message translates to:
  /// **'Rough one ({won}/{total}). Rematch?'**
  String home_phrase_majority_loss_1(int won, int total);

  /// No description provided for @home_phrase_majority_loss_2.
  ///
  /// In en, this message translates to:
  /// **'Tough crowd. Ready to bounce back?'**
  String get home_phrase_majority_loss_2;

  /// No description provided for @home_phrase_majority_loss_3.
  ///
  /// In en, this message translates to:
  /// **'Could\'ve gone better. Run it back?'**
  String get home_phrase_majority_loss_3;

  /// No description provided for @home_phrase_winless_1.
  ///
  /// In en, this message translates to:
  /// **'We don\'t talk about this session.'**
  String get home_phrase_winless_1;

  /// No description provided for @home_phrase_winless_2.
  ///
  /// In en, this message translates to:
  /// **'0 for {total}. Nowhere to go but up.'**
  String home_phrase_winless_2(int total);

  /// No description provided for @home_phrase_winless_3.
  ///
  /// In en, this message translates to:
  /// **'Ouch. Immediate rematch required.'**
  String get home_phrase_winless_3;

  /// No description provided for @home_phrase_single_win_1.
  ///
  /// In en, this message translates to:
  /// **'One and done. Clean win.'**
  String get home_phrase_single_win_1;

  /// No description provided for @home_phrase_single_win_2.
  ///
  /// In en, this message translates to:
  /// **'Quick win. Ready for round two?'**
  String get home_phrase_single_win_2;

  /// No description provided for @home_phrase_single_loss_1.
  ///
  /// In en, this message translates to:
  /// **'That was just a warm-up, right?'**
  String get home_phrase_single_loss_1;

  /// No description provided for @home_phrase_single_loss_2.
  ///
  /// In en, this message translates to:
  /// **'Doesn\'t count. Run it back.'**
  String get home_phrase_single_loss_2;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'es'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'es':
      return AppLocalizationsEs();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
