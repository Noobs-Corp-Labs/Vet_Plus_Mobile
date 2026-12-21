import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

/// Abre [url] só por conexão segura, inclusive em cada redirecionamento.
///
/// [allowHttp] existe para os testes com servidor local e para o build de
/// desenvolvimento.
Future<HttpClientResponse> openHttps(
  HttpClient client,
  Uri url, {
  required bool allowHttp,
}) async {
  var target = url;
  for (var redirects = 0; redirects <= 5; redirects++) {
    if (!target.isScheme('https') && !(allowHttp && target.isScheme('http'))) {
      throw HttpException('Endereço sem HTTPS', uri: target);
    }
    final request = await client.getUrl(target);
    request.followRedirects = false;
    final response = await request.close();
    if (response.statusCode == HttpStatus.ok) return response;
    final location = response.headers.value(HttpHeaders.locationHeader);
    if (!response.isRedirect || location == null) {
      throw HttpException('Resposta ${response.statusCode}', uri: target);
    }
    await response.drain<void>();
    target = target.resolve(location);
  }
  throw HttpException('Redirecionamentos demais', uri: url);
}

/// Lê um texto de [url] por `GET`, sem corpo nem identificação, com limite de
/// [maxBytes] e de [timeout] para a consulta inteira.
Future<String> readHttpsText(
  Uri url, {
  required bool allowHttp,
  required int maxBytes,
  required Duration timeout,
}) async {
  final client = HttpClient()..userAgent = null;
  try {
    return await _read(client, url, allowHttp, maxBytes).timeout(timeout);
  } finally {
    client.close(force: true);
  }
}

Future<String> _read(
  HttpClient client,
  Uri url,
  bool allowHttp,
  int maxBytes,
) async {
  final response = await openHttps(client, url, allowHttp: allowHttp);
  final bytes = BytesBuilder(copy: false);
  await for (final chunk in response) {
    bytes.add(chunk);
    if (bytes.length > maxBytes) {
      throw HttpException('Resposta grande demais', uri: url);
    }
  }
  return utf8.decode(bytes.takeBytes());
}
