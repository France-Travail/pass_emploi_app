import 'package:flutter/material.dart';
import 'package:flutter_redux/flutter_redux.dart';
import 'package:pass_emploi_app/models/user.dart';
import 'package:pass_emploi_app/redux/app_state.dart';

class CloseOnProfileChange extends StatelessWidget {
  const CloseOnProfileChange({super.key, required this.owner, required this.child, this.isAvailable});

  final User owner;
  final bool Function(AppState)? isAvailable;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final route = ModalRoute.of(context);
    void closeIfObsolete(bool isCurrent) {
      if (isCurrent || route == null || !route.isActive) return;
      route.navigator?.removeRoute(route);
    }

    return StoreConnector<AppState, bool>(
      converter: (store) => identical(store.state.user(), owner) && (isAvailable?.call(store.state) ?? true),
      distinct: true,
      onInitialBuild: closeIfObsolete,
      onDidChange: (_, isCurrent) => closeIfObsolete(isCurrent),
      builder: (_, isCurrent) => isCurrent ? child : const SizedBox.shrink(),
    );
  }
}
