import 'package:pass_emploi_app/models/chat/message.dart';
import 'package:pass_emploi_app/models/chat/sender.dart';
import 'package:pass_emploi_app/poc_orientation/mes_pistes.dart';
import 'package:pass_emploi_app/poc_orientation/parcours_metiers_textes.dart';
import 'package:uuid/uuid.dart';

// Le message que le jeune envoie à son conseiller, prérempli et modifiable : les métiers qui le tentent, son profil
// RIASEC (le nom officiel, que le conseiller connaît), ses thèmes. Le conseiller est vouvoyé.
String messagePourLeConseiller(MesPistesEtat etat) {
  final profil = etat.profilRiasec;
  return [
    ParcoursMetiersTextes.messageBonjour,
    ParcoursMetiersTextes.messageQuiMeTentent,
    for (final piste in etat.quiTentent) '- ${piste.metier.libelle}',
    if (profil != null && !profil.estPlat)
      ParcoursMetiersTextes.messageProfil([for (final famille in profil.dominants) famille.nom]),
    if (etat.centresInteret.isNotEmpty) ParcoursMetiersTextes.messageThemes(etat.centresInteret),
    ParcoursMetiersTextes.messageConclusion,
  ].join('\n');
}

// « Aucun ne me tente » puis « En parler à mon conseiller ».
String messageAucunNeMeTente(MesPistesEtat etat) {
  final profil = etat.profilRiasec;
  return [
    ParcoursMetiersTextes.messageBonjour,
    ParcoursMetiersTextes.messageAucun,
    if (profil != null && !profil.estPlat)
      ParcoursMetiersTextes.messageProfil([for (final famille in profil.dominants) famille.nom]),
    ParcoursMetiersTextes.messageAide,
  ].join('\n');
}

// En démo, le message partagé s'ajoute à la messagerie fictive (voir modeDemoChat) : rien ne part sur le réseau.
class PocMessagesDemo {
  static final _messages = <Message>[];

  static List<Message> get messages => List.unmodifiable(_messages);

  static void ajouter(String texte) {
    _messages.add(
      Message(
        id: const Uuid().v4(),
        content: texte,
        creationDate: DateTime.now(),
        sentBy: Sender.jeune,
        type: MessageType.message,
        sendingStatus: MessageSendingStatus.sent,
        contentStatus: MessageContentStatus.content,
        pieceJointes: const [],
      ),
    );
  }

  static void vider() => _messages.clear();
}
