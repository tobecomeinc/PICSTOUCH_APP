import 'dart:async';
import 'dart:io';

import 'package:http/http.dart';
import 'package:openapi/api.dart';

const String picstouchManagerDisconnectedMessage = '픽스터치 매니저가 연결되어 있지 않습니다.';

String? resolvePicstouchManagerErrorMessage(Object error) {
  return isPicstouchManagerConnectionError(error) ? picstouchManagerDisconnectedMessage : null;
}

bool isPicstouchManagerConnectionError(Object error) {
  if (error is ApiException) {
    if (_isConnectionMessage(error.message)) {
      return true;
    }

    final innerException = error.innerException;
    if (innerException != null && _isNetworkException(innerException)) {
      return true;
    }
  }

  return _isNetworkException(error);
}

bool _isNetworkException(Object error) {
  return error is SocketException ||
      error is TimeoutException ||
      error is HandshakeException ||
      error is TlsException ||
      error is ClientException;
}

bool _isConnectionMessage(String? message) {
  if (message == null || message.isEmpty) {
    return false;
  }

  final normalized = message.toLowerCase();
  return normalized.contains('server is not reachable') ||
      normalized.contains('socket operation failed') ||
      normalized.contains('http connection failed') ||
      normalized.contains('tls/ssl communication failed') ||
      normalized.contains('i/o operation failed');
}
