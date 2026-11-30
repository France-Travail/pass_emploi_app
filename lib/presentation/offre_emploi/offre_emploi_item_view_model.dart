import 'package:equatable/equatable.dart';
import 'package:pass_emploi_app/models/offre_emploi.dart';
import 'package:pass_emploi_app/poc_offres_emploi/libelles_france_travail.dart';
import 'package:pass_emploi_app/poc_offres_emploi/poc_offres_emploi_strings.dart';
import 'package:pass_emploi_app/presentation/offre_emploi/offre_emploi_origin_view_model.dart';

class OffreEmploiItemViewModel extends Equatable {
  final String id;
  final String title;
  final String? companyName;
  final String contractType;
  final String? duration;
  final String? location;
  final OffreEmploiOriginViewModel? originViewModel;
  // POC offres d'emploi
  final String? publicationLabel;
  final List<String> tags;

  OffreEmploiItemViewModel({
    required this.id,
    required this.title,
    required this.companyName,
    required this.contractType,
    required this.duration,
    required this.location,
    required this.originViewModel,
    this.publicationLabel,
    this.tags = const [],
  });

  factory OffreEmploiItemViewModel.create(OffreEmploi offre) {
    final publicationDate = offre.publicationDate;
    return OffreEmploiItemViewModel(
      id: offre.id,
      title: offre.title,
      companyName: offre.companyName,
      contractType: libelleTypeContrat(code: offre.contractType, libelleDeLOffre: offre.contractTypeLabel),
      duration: offre.duration,
      location: offre.location,
      originViewModel: OffreEmploiOriginViewModel.from(offre.origin),
      publicationLabel: publicationDate != null ? libellePublication(publicationDate) : null,
      tags: [if (offre.debutantAccepte == true) PocOffresEmploiStrings.debutantAccepte],
    );
  }

  @override
  List<Object?> get props => [
        id,
        title,
        companyName,
        contractType,
        location,
        duration,
        originViewModel,
        publicationLabel,
        tags,
      ];
}
