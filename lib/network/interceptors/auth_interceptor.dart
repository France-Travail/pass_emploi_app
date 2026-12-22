import 'package:dio/dio.dart';
import 'package:pass_emploi_app/auth/auth_access_token_retriever.dart';
import 'package:pass_emploi_app/network/interceptors/pass_emploi_base_interceptor.dart';

class AuthInterceptor extends PassEmploiBaseInterceptor {
  final AuthAccessTokenRetriever _accessTokenRetriever;

  AuthInterceptor(this._accessTokenRetriever);

  @override
  void onPassEmploiRequest(RequestOptions options, RequestInterceptorHandler handler) async {
    try {
      final owner = _accessTokenRetriever.currentUser;
      final accessToken = await _accessTokenRetriever.accessToken();
      if (_isTaskUpdate(options) && !identical(owner, _accessTokenRetriever.currentUser)) {
        // La coche a été préparée avec les règles de déclaration du profil précédent.
        handler.reject(DioException(requestOptions: options, type: DioExceptionType.cancel));
        return;
      }
      options.headers["Authorization"] = "Bearer $accessToken";
      handler.next(options);
    } catch (error, stacktrace) {
      handler.reject(DioException(requestOptions: options, error: error, stackTrace: stacktrace), true);
    }
  }

  bool _isTaskUpdate(RequestOptions options) =>
      options.method == 'PATCH' && options.uri.path.contains('/plan-action/taches/');
}
