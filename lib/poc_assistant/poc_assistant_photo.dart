import 'dart:typed_data';

import 'package:image_picker/image_picker.dart';

// POC « assistant IA », essai « Albert » : le jeune choisit une photo de son CV parmi les photos du téléphone, pour
// avoir un avis. Sans l'essai (toutes les versions distribuées), rien ici ne sert.

/// Poids maximum d'une photo envoyée au serveur de l'essai : il refuse les images plus lourdes.
const pocAssistantPhotoPoidsMax = 4 * 1024 * 1024;

/// Choix d'une photo. Les tests le remplacent par un faux.
abstract class PocAssistantPhoto {
  static PocAssistantPhoto Function() fabrique = PocAssistantPhotoDuTelephone.new;

  /// La photo choisie ; null si le jeune referme ses photos sans rien choisir.
  Future<Uint8List?> choisir();
}

/// Les photos du téléphone (une photo du CV, ou une capture d'écran). L'image est réduite avant de quitter le
/// téléphone : 1 600 points de large suffisent pour lire un CV, et l'envoi reste rapide.
class PocAssistantPhotoDuTelephone implements PocAssistantPhoto {
  @override
  Future<Uint8List?> choisir() async {
    final fichier = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      maxWidth: 1600,
      maxHeight: 2400,
      imageQuality: 80,
      requestFullMetadata: false,
    );
    return fichier?.readAsBytes();
  }
}
