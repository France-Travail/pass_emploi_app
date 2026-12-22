import 'package:flutter/material.dart';
import 'package:flutter_dsfr/flutter_dsfr.dart';
import 'package:pass_emploi_app/widgets/default_app_bar.dart';

// TODO: remplacer par les écrans O1-O3 (titre de page, Tracker par étape, pastilles) ; feature/orientation ne
// part pas sur main avec cette page vide.
class OrientationQuestionsPage extends StatelessWidget {
  const OrientationQuestionsPage({super.key});

  static Route<void> route() {
    return MaterialPageRoute<void>(builder: (BuildContext context) => const OrientationQuestionsPage());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: DsfrColorDecisions.backgroundDefaultGrey(context),
      appBar: const BackAppBar(),
      body: const SizedBox.shrink(),
    );
  }
}
