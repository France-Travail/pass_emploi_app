import 'package:pass_emploi_app/features/orientation/favoris/orientation_favoris_actions.dart';
import 'package:pass_emploi_app/features/orientation/favoris/orientation_favoris_state.dart';
import 'package:pass_emploi_app/redux/app_state.dart';
import 'package:pass_emploi_app/repositories/orientation/orientation_favoris_repository.dart';
import 'package:redux/redux.dart';

class OrientationFavorisMiddleware extends MiddlewareClass<AppState> {
  final OrientationFavorisRepository _repository;

  OrientationFavorisMiddleware(this._repository);

  @override
  void call(Store<AppState> store, action, NextDispatcher next) async {
    final before = store.state.orientationFavorisState;
    next(action);

    switch (action) {
      case OrientationFavorisRequestAction():
        await _load(store, before);
      case OrientationFavoriRetirerAction():
        await _retirer(store, before, action.codeRome);
    }
  }

  Future<void> _load(Store<AppState> store, OrientationFavorisState before) async {
    if (before is OrientationFavorisLoadingState) return;
    final userId = store.state.userId();
    if (userId == null) {
      store.dispatch(OrientationFavorisFailureAction());
      return;
    }
    store.dispatch(OrientationFavorisLoadingAction());
    final session = store.state.loginState;
    final metiers = await _repository.get(userId);
    if (!identical(store.state.loginState, session)) return;
    if (metiers == null) {
      store.dispatch(OrientationFavorisFailureAction());
    } else {
      store.dispatch(OrientationFavorisSuccessAction(metiers));
    }
  }

  Future<void> _retirer(Store<AppState> store, OrientationFavorisState before, String codeRome) async {
    final userId = store.state.userId();
    if (userId == null || before is! OrientationFavorisSuccessState) return;
    final retire = before.metiers.where((metier) => metier.codeRome == codeRome).firstOrNull;
    if (retire == null) return;
    final session = store.state.loginState;
    final isRetire = await _repository.retirer(userId, codeRome);
    if (isRetire || !identical(store.state.loginState, session)) return;
    store.dispatch(OrientationFavoriRetraitFailureAction(retire));
  }
}
