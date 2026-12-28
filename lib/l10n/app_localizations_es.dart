// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Spanish Castilian (`es`).
class AppLocalizationsEs extends AppLocalizations {
  AppLocalizationsEs([String locale = 'es']) : super(locale);

  @override
  String get title => 'Anotador';

  @override
  String get version => 'Versión';

  @override
  String get home => 'Inicio';

  @override
  String get settings => 'Configuración';

  @override
  String get interface => 'Interfaz';

  @override
  String get language => 'Idioma';

  @override
  String get es => 'Español';

  @override
  String get en => 'Inglés';

  @override
  String get theme => 'Tema';

  @override
  String get light_theme => 'Claro';

  @override
  String get dark_theme => 'Oscuro';

  @override
  String get languageSelector => 'Seleccione el idioma';

  @override
  String get players => 'Jugadores';

  @override
  String get add_player => 'Agregar jugador';

  @override
  String get input_name => 'Nombre';

  @override
  String get input_initial => 'Inicial';

  @override
  String get favorite => 'Favorito';

  @override
  String get cancel => 'Cancelar';

  @override
  String get save => 'Guardar';

  @override
  String get error_field_mandatory => 'Por favor complete este campo';

  @override
  String get edit_player => 'Editar jugador';

  @override
  String get no_selected_players => 'No seleccionó jugadores';

  @override
  String get no_players_description =>
      'Espere! Tiene que elegir jugadores o formar equipos para la partida.';

  @override
  String get back => 'Volver';

  @override
  String get page_not_found => 'Página no encontrada';

  @override
  String get comingSoon => 'Próximamente...';

  @override
  String player_added_success(String name) {
    return '¡El jugador $name fue agregado con éxito!';
  }

  @override
  String player_edited_success(String name) {
    return '¡El jugador $name fue editado con éxito!';
  }

  @override
  String player_removed_success(String name) {
    return 'El jugador $name fue removido';
  }

  @override
  String get start => 'Comenzar';

  @override
  String get teams => 'Equipos';

  @override
  String get team => 'Equipo';

  @override
  String get ffa => 'Oponentes';

  @override
  String get new_match => 'Nueva partida';

  @override
  String empty_list(String name) {
    return 'La lista $name está vacia';
  }

  @override
  String get match_in_progress => 'Hay una partida en curso';

  @override
  String get continue_match_question => '¿Querés continuar la partida vigente?';

  @override
  String get are_you_sure => '¿Estás seguro?';

  @override
  String get match_available_later =>
      'La partida estará disponible para continuarla más tarde';

  @override
  String get games => 'Juegos';

  @override
  String get stats => 'Estadísticas';

  @override
  String get accept => 'Aceptar';

  @override
  String get rules => 'Reglas';

  @override
  String get basic => 'Básico';

  @override
  String get target_score_wins => 'El primero que llega gana';

  @override
  String get customize_game => 'Personalizar juego';

  @override
  String get game_name => 'Nombre del juego';

  @override
  String get scoreboard_type => 'Tipo de anotador';

  @override
  String get is_negative_allowed => 'Permite puntaje negativo';

  @override
  String get target_score => 'Puntaje';

  @override
  String get more_settings => 'Otras reglas';

  @override
  String get bad_plus_good => 'Malas + Buenas';

  @override
  String get restart_match => 'Reinicar partida';

  @override
  String get exit => 'Salir';

  @override
  String get add_team => 'Agregar equipo';

  @override
  String get onboarding_welcome_title => '¡Bienvenido a tu nuevo Anotador!';

  @override
  String get onboarding_welcome_description =>
      'En esta app podrás llevar el puntaje de todos tus juegos de cartas y dados, y ver tus estadísticas';

  @override
  String get onboarding_letsgo_title => '¡Comencemos!';

  @override
  String get onboarding_letsgo_description =>
      'Completá tu nombre para empezar a registrar tus partidas';

  @override
  String get onboarding_quote => '¡No te olvides de mostrar el tanto!';

  @override
  String get onboarding_missing_name =>
      'Tu nombre nos permite llevar tus estadísticas';

  @override
  String get display_name => 'Nombre de usuario';

  @override
  String get done => 'Listo';

  @override
  String get new_game => 'Nuevo juego';

  @override
  String get max => 'Max';

  @override
  String get min => 'Min';

  @override
  String get step => 'Intervalo';

  @override
  String get np_title => 'Selector de puntaje';

  @override
  String get np_max_title => 'Valor máximo';

  @override
  String get np_max_description =>
      'Puntuación máxima en el selector. Siempre podes indicar valores mayores manualmente.';

  @override
  String get np_min_title => 'Valor mínimo';

  @override
  String get np_min_description =>
      'Puntuación mínima en el selector. Siempre podes indicar valores menores manualmente.';

  @override
  String get np_step_title => 'Valor del intervalo';

  @override
  String get np_step_description =>
      'Paso del intervalo. Con un intervalo de 10, las opciones serán 0, 10, 20, 30...';

  @override
  String np_max_error(int targetScore) {
    return 'El valor máximo debe ser menor al puntaje ($targetScore) objetivo';
  }

  @override
  String np_min_error(int npMaxVal) {
    return 'El valor mínimo debe ser menor al valor máximo ($npMaxVal)';
  }

  @override
  String get np_step_error => 'El valor del intervalo debe ser mayor a 0';

  @override
  String get game_name_missing => 'Por favor completá el nombre del juego';

  @override
  String get table_header_game => 'Juego';

  @override
  String get table_header_my_team => 'Equipo';

  @override
  String get table_header_opponent => 'Rivales';

  @override
  String get table_header_date => 'Fecha';

  @override
  String get table_header_score => 'Puntos';

  @override
  String get history => 'Historial';

  @override
  String get backup => 'Respaldar datos';

  @override
  String get manual => 'Manual';

  @override
  String get restore => 'Restaurar datos';

  @override
  String get pick_backup_file => 'Seleccionar archivo de respaldo';

  @override
  String get backup_options_title => '¿Cómo querés respaldar tus datos?';

  @override
  String get local_backup => 'Respaldo manual';

  @override
  String get google_drive_backup => 'Google Drive';

  @override
  String get backup_success => 'Respaldo exitoso en la carpeta Descargas';

  @override
  String get access_denied => 'Permiso denegado';

  @override
  String get access_denied_description =>
      'Para poder realizar el backup de tus datos, necesitás habilitar el permiso de almacenamiento en tu dispositivo. Para hacerlo, debes ir a la configuración de la aplicación.';

  @override
  String get filters => 'Filtros';

  @override
  String get restore_success => 'Datos restaurados con éxito';

  @override
  String get reload => 'Recargar';

  @override
  String get restore_error_invalid_file =>
      'El archivo no es válido. Seleccioná un archivo de respaldo válido con la extensión .db';

  @override
  String get restore_error_general => 'Error restaurando datos';

  @override
  String get restore_success_message =>
      'Es necesario recargar la aplicación para que los cambios surtan efecto.';

  @override
  String get quick_match => 'Rápida';

  @override
  String get favorites => 'Favoritos';

  @override
  String get other_players => 'Otros jugadores';

  @override
  String get search_players => 'Buscar jugadores...';

  @override
  String get guest_only_this_match => 'Solo esta partida (Invitado)';

  @override
  String get quick_add_player => 'Agregar rápido';

  @override
  String add_as_guest(String name) {
    return 'Agregar \"$name\"...';
  }

  @override
  String player_number(int number) {
    return 'Jugador $number';
  }

  @override
  String get us => 'Nosotros';

  @override
  String get them => 'Ellos';

  @override
  String get me_tag => 'Yo';

  @override
  String get you_tag => 'Vos';

  @override
  String get quick_player_name_hint => 'Nombre del jugador...';

  @override
  String get number_of_players => 'Cantidad de jugadores';

  @override
  String get no_search_results => 'No se encontraron jugadores';

  @override
  String get delete => 'Eliminar';

  @override
  String get delete_game => 'Eliminar juego';

  @override
  String delete_game_message(String name) {
    return '¿Eliminar \"$name\" de tu lista de juegos? El historial de partidas se mantendrá.';
  }

  @override
  String game_deleted_success(String name) {
    return '$name eliminado';
  }

  @override
  String get generala_rule_summary => '11 categorías · Planilla';

  @override
  String get generala_category_header => 'Jugada';

  @override
  String get generala_escalera => 'Escalera';

  @override
  String get generala_full => 'Full';

  @override
  String get generala_poker => 'Poker';

  @override
  String get generala_generala => 'Generala';

  @override
  String get generala_doble => 'Doble';

  @override
  String get generala_servida_short => 'S';

  @override
  String get generala_servida_label => 'Servida';

  @override
  String get generala_crossed_label => 'Tachado';

  @override
  String get generala_empty_label => 'Vacío';

  @override
  String get generala_undo => 'Deshacer';

  @override
  String generala_round(int current, int total) {
    return 'R$current/$total';
  }

  @override
  String get generala_servida_title => '¡Generala Servida!';

  @override
  String generala_servida_subtitle(String name) {
    return '$name ganó la partida al instante';
  }

  @override
  String get generala_finished_title => 'Partida finalizada';

  @override
  String get generala_tie_subtitle => 'Empate en el primer puesto';

  @override
  String generala_winner_subtitle(String name) {
    return 'Ganó $name';
  }

  @override
  String get generala_new_game => 'Nueva partida';

  @override
  String get generala_keep_playing => 'Seguir jugando';

  @override
  String get generala_rematch => 'Revancha';

  @override
  String get generala_view_sheet => 'Ver planilla';

  @override
  String get generala_quick_hint => 'Tocá para sumar · Mantené para tachar';

  @override
  String generala_active_turn(String name) {
    return 'Turno de $name';
  }

  @override
  String get generala_sheet_layout => 'Vista de planilla';

  @override
  String get board_layout_label => 'Vista de tablero';

  @override
  String get generala_view_scrollable => 'Scroll';

  @override
  String get generala_view_full_grid => 'Completa';

  @override
  String get generala_dense_subtitle =>
      'Muestra todos los jugadores a la vez sin scroll horizontal';

  @override
  String get undo => 'Deshacer';

  @override
  String get quick_score_section => 'Carga rápida';

  @override
  String get require_long_press_title => 'Mantener presionado para cargar';

  @override
  String get require_long_press_subtitle_on =>
      'Mantené presionada una columna (~300 ms) para deslizar y sumar o restar puntos';

  @override
  String get require_long_press_subtitle_off =>
      'Tocá para sumar el paso base y luego seguí tocando o deslizá al instante; mantené presionado si preferís deslizar directo';

  @override
  String get show_round_deltas_title => 'Mostrar variación por ronda';

  @override
  String get show_round_deltas_subtitle =>
      'Muestra +xxx / -xxx arriba de cada puntaje desde la segunda ronda';

  @override
  String get home_in_progress_label => 'Partida en curso';

  @override
  String get home_resume_match => 'Reanudar';

  @override
  String home_last_session_label(String date) {
    return 'Última jornada · $date';
  }

  @override
  String get home_date_today => 'Hoy';

  @override
  String get home_date_yesterday => 'Ayer';

  @override
  String home_day_single_won(String game) {
    return 'Ganaste en $game';
  }

  @override
  String home_day_single_lost(String game) {
    return 'Perdiste en $game';
  }

  @override
  String home_day_single_played(String game) {
    return '1 partida de $game';
  }

  @override
  String home_day_undefeated(int won, int total) {
    return '¡Invicto! $won de $total ganadas';
  }

  @override
  String home_day_winless(int total) {
    return '0 de $total — pide revancha';
  }

  @override
  String home_day_mixed(int won, int total) {
    return 'Ganaste $won de $total';
  }

  @override
  String home_day_played_only(int total) {
    return '$total partidas jugadas';
  }

  @override
  String get home_win_short => 'G';

  @override
  String get home_loss_short => 'P';

  @override
  String get home_welcome_title => '¿A qué jugamos hoy?';

  @override
  String get home_welcome_subtitle =>
      'Elegí un juego de la lista o creá el tuyo.';

  @override
  String get home_create_custom_game_title => 'Crear juego personalizado';

  @override
  String get home_create_custom_game_subtitle =>
      'Definí tus reglas y puntaje objetivo';

  @override
  String home_phrase_undefeated_1(int won, int total) {
    return 'Barrida total ($won de $total). A otra cosa.';
  }

  @override
  String get home_phrase_undefeated_2 => 'Invicto. ¿Alguien que haga frente?';

  @override
  String get home_phrase_undefeated_3 => 'No dejaste ni las migas.';

  @override
  String home_phrase_majority_win_1(int won, int total) {
    return 'Afuera las excusas: $won de $total adentro.';
  }

  @override
  String home_phrase_majority_win_2(int won, int total) {
    return 'Buena cosecha ($won de $total). Se picó.';
  }

  @override
  String get home_phrase_majority_win_3 => 'Salió redonda la jornada.';

  @override
  String home_phrase_even_1(int won, int total) {
    return 'Palo y palo ($won de $total). Falta el desempate.';
  }

  @override
  String get home_phrase_even_2 => 'Ni para vos ni para mí. ¿Revancha?';

  @override
  String get home_phrase_even_3 => 'Tablas. Esto no puede quedar así.';

  @override
  String home_phrase_majority_loss_1(int won, int total) {
    return 'Dura la mano ($won de $total). ¿Revancha?';
  }

  @override
  String get home_phrase_majority_loss_2 => 'Al menos zafaste del zapatero.';

  @override
  String get home_phrase_majority_loss_3 =>
      'Jornada cuesta arriba. A levantar.';

  @override
  String get home_phrase_winless_1 => 'De esta sesión no se habla.';

  @override
  String home_phrase_winless_2(int total) {
    return 'Cero de $total. La próxima sale, tranquilo.';
  }

  @override
  String get home_phrase_winless_3 => 'Hoy tocó pagar el asado.';

  @override
  String get home_phrase_single_win_1 => 'Una y adentro. Eficacia pura.';

  @override
  String get home_phrase_single_win_2 => 'Cortita y al pie: victoria.';

  @override
  String get home_phrase_single_loss_1 => 'Esa fue de calentamiento, ¿no?';

  @override
  String get home_phrase_single_loss_2 => 'Una sola no cuenta. Revancha.';
}
