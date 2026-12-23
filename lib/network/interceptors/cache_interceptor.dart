import 'package:dio/dio.dart';
import 'package:dio_cache_interceptor/dio_cache_interceptor.dart';
import 'package:pass_emploi_app/network/interceptors/pass_emploi_base_interceptor.dart';

class CacheInterceptor extends PassEmploiBaseInterceptor {
  static const _skipCache = 'skipCache';

  static Options withoutCache() => Options(extra: {_skipCache: true});

  final DioCacheInterceptor _decorated;

  CacheInterceptor(this._decorated);

  @override
  void onPassEmploiRequest(RequestOptions options, RequestInterceptorHandler handler) {
    if (options.shouldCache()) {
      _decorated.onRequest(options, handler);
    } else {
      super.onPassEmploiRequest(options, handler);
    }
  }

  @override
  void onPassEmploiResponse(Response<dynamic> response, ResponseInterceptorHandler handler) {
    if (response.requestOptions.shouldCache()) {
      _decorated.onResponse(response, handler);
    } else {
      super.onPassEmploiResponse(response, handler);
    }
  }

  @override
  void onPassEmploiError(DioException err, ErrorInterceptorHandler handler) {
    if (err.requestOptions.shouldCache()) {
      _decorated.onError(err, handler);
    } else {
      super.onPassEmploiError(err, handler);
    }
  }
}

extension on RequestOptions {
  bool shouldCache() =>
      extra[CacheInterceptor._skipCache] != true &&
      !_isMonSuiviRequest() &&
      !_isDetailsJeuneRequest() &&
      !_isSessionsDetailsRequest() &&
      !_isComptageDesHeuresRequest() &&
      !_isUserActionRequest() &&
      !_isPlanActionRequest() &&
      !_dependsOnCurrentProfile() &&
      !_isCguRequest();

  bool _isMonSuiviRequest() => uri.toString().contains('mon-suivi');

  bool _isDetailsJeuneRequest() => uri.toString().contains('jeunes') && uri.pathSegments.length == 2;

  bool _isSessionsDetailsRequest() => uri.toString().contains('sessions/');

  bool _isComptageDesHeuresRequest() => uri.toString().contains('comptage');

  bool _isUserActionRequest() => uri.toString().contains('actions/');

  // The plan must always come from the server: a cached plan served on network failure could be stale.
  bool _isPlanActionRequest() => uri.toString().contains('plan-action');

  // L'URL et l'identifiant ne changent pas quand un renouvellement modifie les droits du jeune.
  bool _dependsOnCurrentProfile() => uri.path.endsWith('/communications') || uri.path.endsWith('/fonctionnalites');

  // The CGU signature must always come from the server: a cached "never signed" answer (the API allows 20 minutes)
  // would bring the CGU page back on next launch, right after the user accepted them.
  bool _isCguRequest() => uri.path.endsWith('/cgu');
}
