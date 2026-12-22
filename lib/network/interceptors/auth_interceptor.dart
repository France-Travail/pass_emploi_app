import 'package:dio/dio.dart';
import 'package:pass_emploi_app/auth/auth_access_token_retriever.dart';
import 'package:pass_emploi_app/network/interceptors/pass_emploi_base_interceptor.dart';

class AuthInterceptor extends PassEmploiBaseInterceptor {
  static const _sessionGuard = 'isCurrentSession';

  static Options forSession(bool Function() isCurrent) => Options(extra: {_sessionGuard: isCurrent});

  final AuthAccessTokenRetriever _accessTokenRetriever;

  AuthInterceptor(this._accessTokenRetriever);

  @override
  void onPassEmploiRequest(RequestOptions options, RequestInterceptorHandler handler) async {
    try {
      final isCurrent = options.extra[_sessionGuard] as bool Function()?;
      final accessToken = await _accessTokenRetriever.accessToken();
      if (isCurrent != null && !isCurrent()) {
        handler.reject(
          DioException(requestOptions: options, type: DioExceptionType.cancel),
        );
        return;
      }
      options.headers["Authorization"] = "Bearer $accessToken";
      handler.next(options);
    } catch (error, stacktrace) {
      handler.reject(DioException(requestOptions: options, error: error, stackTrace: stacktrace), true);
    }
  }
}
