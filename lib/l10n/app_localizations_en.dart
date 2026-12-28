// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get title => 'Scoreboard';

  @override
  String get version => 'Version';

  @override
  String get home => 'Home';

  @override
  String get settings => 'Settings';

  @override
  String get interface => 'Interface';

  @override
  String get language => 'Language';

  @override
  String get es => 'Spanish';

  @override
  String get en => 'English';

  @override
  String get theme => 'Theme';

  @override
  String get light_theme => 'Light';

  @override
  String get dark_theme => 'Dark';

  @override
  String get languageSelector => 'Select the language';

  @override
  String get players => 'Players';

  @override
  String get add_player => 'Add player';

  @override
  String get input_name => 'Name';

  @override
  String get input_initial => 'Initial';

  @override
  String get favorite => 'Favorite';

  @override
  String get cancel => 'Cancel';

  @override
  String get save => 'Save';

  @override
  String get error_field_mandatory => 'This field is mandatory';

  @override
  String get edit_player => 'Edit player';

  @override
  String get no_selected_players => 'No selected players';

  @override
  String get no_players_description =>
      'Wait! You need to add players or teams before starting the match.';

  @override
  String get back => 'Go back';

  @override
  String get page_not_found => 'Page not found';

  @override
  String get comingSoon => 'Coming soon...';

  @override
  String player_added_success(String name) {
    return '$name was added successfuly!';
  }

  @override
  String player_edited_success(String name) {
    return '$name was edited successfuly!';
  }

  @override
  String player_removed_success(String name) {
    return '$name deleted';
  }

  @override
  String get start => 'Start';

  @override
  String get teams => 'Teams';

  @override
  String get team => 'Team';

  @override
  String get ffa => 'FFA';

  @override
  String get new_match => 'New match';

  @override
  String empty_list(String name) {
    return '$name list is empty';
  }

  @override
  String get match_in_progress => 'There\'s a match in progress';

  @override
  String get continue_match_question =>
      'Do you want to continue the ongoing match?';

  @override
  String get are_you_sure => 'Are you sure?';

  @override
  String get match_available_later =>
      'The match will be available to continue it later';

  @override
  String get games => 'Games';

  @override
  String get stats => 'Stats';

  @override
  String get accept => 'Accept';

  @override
  String get rules => 'Rules';

  @override
  String get basic => 'Basic';

  @override
  String get target_score_wins => 'Target score wins';

  @override
  String get customize_game => 'Customize game';

  @override
  String get game_name => 'Game name';

  @override
  String get scoreboard_type => 'Scoreboard type';

  @override
  String get is_negative_allowed => 'Allows negative scores';

  @override
  String get target_score => 'Target score';

  @override
  String get more_settings => 'More rules';

  @override
  String get bad_plus_good => 'Bad + Good';

  @override
  String get restart_match => 'Restart match';

  @override
  String get exit => 'Exit';

  @override
  String get add_team => 'Add Team';

  @override
  String get onboarding_welcome_title => 'Welcome to the Scoreboard App!';

  @override
  String get onboarding_welcome_description =>
      'Here you can keep score of popular card and dice games and also create your own';

  @override
  String get onboarding_letsgo_title => 'Let’s get started!';

  @override
  String get onboarding_letsgo_description =>
      'Write down your name and start keeping track of your wins!';

  @override
  String get onboarding_quote => 'While playing Uno remember: Safety first';

  @override
  String get onboarding_missing_name => 'Please tell us your name';

  @override
  String get display_name => 'Display name';

  @override
  String get done => 'Done';

  @override
  String get new_game => 'New game';

  @override
  String get max => 'Max';

  @override
  String get min => 'Min';

  @override
  String get step => 'Step';

  @override
  String get np_title => 'Popup - number picker';

  @override
  String get np_max_title => 'Max value';

  @override
  String get np_max_description =>
      'The highest score on the selector. You can still type in higher values manually.';

  @override
  String get np_min_title => 'Min value';

  @override
  String get np_min_description =>
      'The lowest score on the selector. You can still type in lower values manually.';

  @override
  String get np_step_title => 'Step value';

  @override
  String get np_step_description =>
      'Resolution of the selector. With a step of 10, the options would be 0, 10, 20, 30 and so on.';

  @override
  String np_max_error(int targetScore) {
    return 'Number picker max value must be lower or equal to target score ($targetScore)';
  }

  @override
  String np_min_error(int npMaxVal) {
    return 'Number picker min value must be lower than number picker max value ($npMaxVal)';
  }

  @override
  String get np_step_error => 'Number picker step value must be greater than 0';

  @override
  String get game_name_missing => 'Please add a game title to continue!';

  @override
  String get table_header_game => 'Game';

  @override
  String get table_header_my_team => 'My Team';

  @override
  String get table_header_opponent => 'Opponents';

  @override
  String get table_header_date => 'Date';

  @override
  String get table_header_score => 'Score';

  @override
  String get history => 'History';

  @override
  String get backup => 'Data backup';

  @override
  String get manual => 'Manual';

  @override
  String get restore => 'Data restore';

  @override
  String get pick_backup_file => 'Pick backup file';

  @override
  String get backup_options_title => 'Backup options';

  @override
  String get local_backup => 'Manual backup';

  @override
  String get google_drive_backup => 'Google Drive';

  @override
  String get backup_success => 'Backup saved in Download folder successfully';

  @override
  String get access_denied => 'Access denied';

  @override
  String get access_denied_description =>
      'You need to grant file access permission in order to download the backup file. Please open the app settings and grant the permission.';

  @override
  String get filters => 'Filters';

  @override
  String get restore_success => 'Data restored successfully';

  @override
  String get reload => 'Reload';

  @override
  String get restore_error_invalid_file =>
      'The file is not valid. Please select a valid backup file with the .db extension';

  @override
  String get restore_error_general => 'Error restoring backup';

  @override
  String get restore_success_message =>
      'We need to reload the app to apply the changes';

  @override
  String get quick_match => 'Quick';

  @override
  String get favorites => 'Favorites';

  @override
  String get other_players => 'Other players';

  @override
  String get search_players => 'Search players...';

  @override
  String get guest_only_this_match => 'Only this match (Guest)';

  @override
  String get quick_add_player => 'Quick add';

  @override
  String add_as_guest(String name) {
    return 'Add \"$name\"...';
  }

  @override
  String player_number(int number) {
    return 'Player $number';
  }

  @override
  String get us => 'Us';

  @override
  String get them => 'Them';

  @override
  String get me_tag => 'Me';

  @override
  String get you_tag => 'You';

  @override
  String get quick_player_name_hint => 'Player name...';

  @override
  String get number_of_players => 'Number of players';

  @override
  String get no_search_results => 'No players found';

  @override
  String get delete => 'Delete';

  @override
  String get delete_game => 'Delete game';

  @override
  String delete_game_message(String name) {
    return 'Remove \"$name\" from your games list? Past match history will be kept.';
  }

  @override
  String game_deleted_success(String name) {
    return '$name deleted';
  }

  @override
  String get generala_rule_summary => '11 categories · Sheet';

  @override
  String get generala_category_header => 'Play';

  @override
  String get generala_escalera => 'Straight';

  @override
  String get generala_full => 'Full';

  @override
  String get generala_poker => 'Poker';

  @override
  String get generala_generala => 'Generala';

  @override
  String get generala_doble => 'Double';

  @override
  String get generala_servida_short => 'S';

  @override
  String get generala_servida_label => 'First roll';

  @override
  String get generala_crossed_label => 'Crossed out';

  @override
  String get generala_empty_label => 'Empty';

  @override
  String get generala_undo => 'Undo';

  @override
  String generala_round(int current, int total) {
    return 'R$current/$total';
  }

  @override
  String get generala_servida_title => 'Generala Servida!';

  @override
  String generala_servida_subtitle(String name) {
    return '$name won instantly on first roll';
  }

  @override
  String get generala_finished_title => 'Match finished';

  @override
  String get generala_tie_subtitle => 'Tie for first place';

  @override
  String generala_winner_subtitle(String name) {
    return '$name wins';
  }

  @override
  String get generala_new_game => 'New match';

  @override
  String get generala_keep_playing => 'Keep playing';

  @override
  String get generala_rematch => 'Rematch';

  @override
  String get generala_view_sheet => 'View sheet';

  @override
  String get generala_quick_hint => 'Tap to cycle · Hold to cross out';

  @override
  String generala_active_turn(String name) {
    return '$name\'s turn';
  }

  @override
  String get generala_sheet_layout => 'Sheet layout';

  @override
  String get board_layout_label => 'Board layout';

  @override
  String get generala_view_scrollable => 'Scroll';

  @override
  String get generala_view_full_grid => 'Full grid';

  @override
  String get generala_dense_subtitle =>
      'Show all players at once without horizontal scrolling';

  @override
  String get undo => 'Undo';

  @override
  String get quick_score_section => 'Quick scoring';

  @override
  String get require_long_press_title => 'Require long press';

  @override
  String get require_long_press_subtitle_on =>
      'Long press a column (~300 ms) to scrub up or down for points';

  @override
  String get require_long_press_subtitle_off =>
      'Tap to add the base step, then keep tapping or drag immediately; long press also scrubs anytime';

  @override
  String get show_round_deltas_title => 'Show round change';

  @override
  String get show_round_deltas_subtitle =>
      'Shows +xxx / -xxx above each score starting from the second round';

  @override
  String get home_in_progress_label => 'Match in progress';

  @override
  String get home_resume_match => 'Resume';

  @override
  String home_last_session_label(String date) {
    return 'Last session · $date';
  }

  @override
  String get home_date_today => 'Today';

  @override
  String get home_date_yesterday => 'Yesterday';

  @override
  String home_day_single_won(String game) {
    return 'You won at $game';
  }

  @override
  String home_day_single_lost(String game) {
    return 'You lost at $game';
  }

  @override
  String home_day_single_played(String game) {
    return '1 match of $game';
  }

  @override
  String home_day_undefeated(int won, int total) {
    return 'Undefeated! $won of $total won';
  }

  @override
  String home_day_winless(int total) {
    return '0 of $total — time for a rematch';
  }

  @override
  String home_day_mixed(int won, int total) {
    return 'You won $won of $total';
  }

  @override
  String home_day_played_only(int total) {
    return '$total matches played';
  }

  @override
  String get home_win_short => 'W';

  @override
  String get home_loss_short => 'L';

  @override
  String get home_welcome_title => 'Ready to keep score?';

  @override
  String get home_welcome_subtitle => 'Pick a game below or create your own.';

  @override
  String get home_create_custom_game_title => 'Create custom game';

  @override
  String get home_create_custom_game_subtitle =>
      'Set your own rules & target score';

  @override
  String home_phrase_undefeated_1(int won, int total) {
    return 'Undefeated ($won/$total). Anyone else?';
  }

  @override
  String get home_phrase_undefeated_2 => 'Clean sweep. Too easy.';

  @override
  String get home_phrase_undefeated_3 => 'Unstoppable. Who’s next?';

  @override
  String home_phrase_majority_win_1(int won, int total) {
    return 'Solid run — won $won of $total.';
  }

  @override
  String home_phrase_majority_win_2(int won, int total) {
    return 'On a roll ($won/$total). Keep it going?';
  }

  @override
  String get home_phrase_majority_win_3 => 'Good session. Rematch?';

  @override
  String home_phrase_even_1(int won, int total) {
    return 'Neck and neck ($won/$total). Tiebreaker?';
  }

  @override
  String get home_phrase_even_2 => 'Dead even. Time to settle it.';

  @override
  String get home_phrase_even_3 => 'Split the room. One more?';

  @override
  String home_phrase_majority_loss_1(int won, int total) {
    return 'Rough one ($won/$total). Rematch?';
  }

  @override
  String get home_phrase_majority_loss_2 =>
      'Tough crowd. Ready to bounce back?';

  @override
  String get home_phrase_majority_loss_3 =>
      'Could\'ve gone better. Run it back?';

  @override
  String get home_phrase_winless_1 => 'We don\'t talk about this session.';

  @override
  String home_phrase_winless_2(int total) {
    return '0 for $total. Nowhere to go but up.';
  }

  @override
  String get home_phrase_winless_3 => 'Ouch. Immediate rematch required.';

  @override
  String get home_phrase_single_win_1 => 'One and done. Clean win.';

  @override
  String get home_phrase_single_win_2 => 'Quick win. Ready for round two?';

  @override
  String get home_phrase_single_loss_1 => 'That was just a warm-up, right?';

  @override
  String get home_phrase_single_loss_2 => 'Doesn\'t count. Run it back.';
}
