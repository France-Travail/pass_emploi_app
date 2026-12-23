import 'package:clock/clock.dart';
import 'package:equatable/equatable.dart';
import 'package:intl/intl.dart';
import 'package:pass_emploi_app/features/accueil/accueil_rappel.dart';
import 'package:pass_emploi_app/features/accueil/accueil_state.dart';
import 'package:pass_emploi_app/models/rendezvous.dart';
import 'package:pass_emploi_app/presentation/accueil/accueil_view_model.dart';
import 'package:pass_emploi_app/presentation/rendezvous/rendezvous_state_source.dart';
import 'package:pass_emploi_app/redux/app_state.dart';
import 'package:pass_emploi_app/ui/strings.dart';
import 'package:pass_emploi_app/utils/date_extensions.dart';
import 'package:pass_emploi_app/widgets/a11y/string_a11y_extensions.dart';

class RappelRendezvousViewModel extends Equatable {
  final Rendezvous _rdv;
  final RendezvousStateSource source;

  const RappelRendezvousViewModel._(this._rdv, this.source);

  static RappelRendezvousViewModel? create(AppState state) {
    final accueil = state.accueilState;
    if (!canShowRappel(state) || accueil is! AccueilSuccessState) return null;
    final now = clock.now();
    final rdv = accueil.accueil.prochainRendezVous;
    final session = accueil.accueil.prochaineSessionMilo;
    final prochainRdv = rdv != null && !rdv.isAnnule && !rdv.date.isBefore(now) ? rdv : null;
    if (session != null && !session.dateDeDebut.isBefore(now) && session.hasPriorityOver(prochainRdv)) {
      return RappelRendezvousViewModel._(session.toRendezVous, RendezvousStateSource.sessionMiloDetails);
    }
    if (prochainRdv == null) return null;
    return RappelRendezvousViewModel._(prochainRdv, RendezvousStateSource.accueilProchainRendezvous);
  }

  String get id => _rdv.id;
  String get weekday => DateFormat('E', locale).format(_rdv.date);
  String get day => _rdv.date.day.toString();
  String get month => _rdv.date.toAbbreviatedMonth();

  String get title {
    final title = _rdv.title?.trim();
    return title == null || title.isEmpty ? _rdv.type.label : title;
  }

  String get _hour => _rdv.date.toHourWithHSeparator();

  String? get _place {
    return [
      _rdv.organism,
      _rdv.modality,
      _rdv.address,
    ].nonNulls.map((s) => s.trim()).where((s) => s.isNotEmpty).firstOrNull;
  }

  String get subtitle => [_hour, ?_place].join(' · ');

  String get semanticsLabel {
    return [
      Strings.accueilRendezvousSection,
      title,
      _rdv.date.toDayOfWeekWithFullMonth(),
      _hour.toTimeAndDurationForScreenReaders().trim(),
      ?_place,
    ].join('. ');
  }

  bool isAvailable(AppState state) {
    return source == RendezvousStateSource.sessionMiloDetails ? canShowRappel(state) : create(state) == this;
  }

  @override
  List<Object?> get props => [_rdv, source];
}
