import 'package:flutter/material.dart';
import 'package:flutter_dsfr/flutter_dsfr.dart';
import 'package:pass_emploi_app/widgets/default_app_bar.dart';

// TODO: écrans O1-O3 (questions de pastilles), dans la PR suivante de feature/orientation.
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
