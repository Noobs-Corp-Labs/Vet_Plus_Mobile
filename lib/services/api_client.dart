import 'dart:convert';
import 'dart:io';

class ApiClient {
  ApiClient({required String baseUrl, HttpClient? httpClient})
    : _baseUri = _parseBaseUrl(baseUrl),
      _httpClient = httpClient ?? HttpClient();

  factory ApiClient.fromEnvironment({HttpClient? httpClient}) => ApiClient(
    baseUrl: const String.fromEnvironment('VET_PLUS_BACKEND_URL'),
    httpClient: httpClient,
  );

  final Uri _baseUri;
  final HttpClient _httpClient;

  Future<Object?> getJson(String path) => _send('GET', path);

  Future<Object?> postJson(String path, Map<String, Object?> body) =>
      _send('POST', path, body: body);

  void close({bool force = false}) {
    _httpClient.close(force: force);
  }

  Future<Object?> _send(
    String method,
    String path, {
    Map<String, Object?>? body,
  }) async {
    final requestUri = _baseUri.resolve(
      path.startsWith('/') ? path.substring(1) : path,
    );
    final request = await _httpClient.openUrl(method, requestUri);
    request.headers.set(HttpHeaders.acceptHeader, ContentType.json.mimeType);
    if (body != null) {
      request.headers.contentType = ContentType.json;
      request.write(jsonEncode(body));
    }

    final response = await request.close();
    final responseBody = await utf8.decoder.bind(response).join();
    final Object? decodedBody;
    try {
      decodedBody = jsonDecode(responseBody);
    } on FormatException catch (error) {
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw ApiClientException(
          statusCode: response.statusCode,
          message: responseBody.isEmpty
              ? 'Request failed with status ${response.statusCode}.'
              : responseBody,
          cause: error,
        );
      }
      throw ApiClientException(
        statusCode: response.statusCode,
        message: 'The server returned malformed JSON.',
        cause: error,
      );
    }

    if (response.statusCode < 200 || response.statusCode >= 300) {
      final detail = decodedBody is Map<String, dynamic>
          ? decodedBody['detail']?.toString()
          : null;
      throw ApiClientException(
        statusCode: response.statusCode,
        message: detail ?? 'Request failed with status ${response.statusCode}.',
      );
    }
    return decodedBody;
  }

  static Uri _parseBaseUrl(String value) {
    final uri = Uri.tryParse(value.trim());
    if (uri == null ||
        !uri.hasAuthority ||
        uri.host.isEmpty ||
        (uri.scheme != 'http' && uri.scheme != 'https') ||
        uri.userInfo.isNotEmpty ||
        uri.query.isNotEmpty ||
        uri.fragment.isNotEmpty) {
      throw ArgumentError.value(
        value,
        'baseUrl',
        'Must be an absolute HTTP(S) URL.',
      );
    }
    final path = uri.path.endsWith('/') ? uri.path : '${uri.path}/';
    return uri.replace(path: path);
  }
}

class ApiClientException implements Exception {
  const ApiClientException({
    required this.message,
    this.statusCode,
    this.cause,
  });

  final String message;
  final int? statusCode;
  final Object? cause;

  @override
  String toString() => 'ApiClientException: $message';
}
