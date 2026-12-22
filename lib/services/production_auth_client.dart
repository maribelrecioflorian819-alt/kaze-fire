import 'dart:convert';
import 'dart:io';

/// Cliente HTTP ligero para el Backend de Auth / Verificación de Correo / Reportes
/// (`backend/src/index.js`). Sin dependencias extra en `pubspec.yaml`.
class ProductionAuthClient {
  final String baseUrl;
  final Duration timeout;

  const ProductionAuthClient({
    required this.baseUrl,
    this.timeout = const Duration(seconds: 8),
  });

  /// Validación local inmediata antes de enviar al servidor (el servidor vuelve a validar).
  static bool isValidEmail(String email) {
    final clean = email.trim().toLowerCase();
    return RegExp(r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$')
        .hasMatch(clean);
  }

  /// Devuelve la lista de requisitos faltantes para una contraseña segura.
  static List<String> passwordIssues(String password) {
    final issues = <String>[];
    if (password.length < 10) issues.add('mínimo 10 caracteres');
    if (!RegExp(r'[A-Z]').hasMatch(password)) issues.add('una mayúscula');
    if (!RegExp(r'[a-z]').hasMatch(password)) issues.add('una minúscula');
    if (!RegExp(r'[0-9]').hasMatch(password)) issues.add('un número');
    if (!RegExp(r'[^A-Za-z0-9]').hasMatch(password)) issues.add('un símbolo');
    return issues;
  }

  Future<Map<String, dynamic>> _post(String path, Map<String, dynamic> body) async {
    final client = HttpClient()..connectionTimeout = timeout;
    try {
      final uri = Uri.parse('$baseUrl$path');
      final req = await client.postUrl(uri);
      req.headers.contentType = ContentType.json;
      req.write(jsonEncode(body));
      final res = await req.close().timeout(timeout);
      final raw = await res.transform(utf8.decoder).join();
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      decoded['statusCode'] = res.statusCode;
      return decoded;
    } finally {
      client.close(force: true);
    }
  }

  Future<Map<String, dynamic>> register({
    required String email,
    required String password,
    required String displayName,
  }) =>
      _post('/v1/auth/register', {
        'email': email.trim(),
        'password': password,
        'displayName': displayName.trim(),
      });

  Future<Map<String, dynamic>> verifyEmail(String token) =>
      _post('/v1/auth/verify-email', {'token': token});

  Future<Map<String, dynamic>> resendVerificationEmail(String email) =>
      _post('/v1/auth/resend-verification', {'email': email.trim()});

  Future<Map<String, dynamic>> login({
    required String email,
    required String password,
    required String deviceId,
    String platform = 'android',
  }) =>
      _post('/v1/auth/login', {
        'email': email.trim(),
        'password': password,
        'device': {'deviceId': deviceId, 'platform': platform},
      });

  Future<Map<String, dynamic>> requestEmailChange({
    required String userId,
    required String currentPassword,
    required String newEmail,
  }) =>
      _post('/v1/auth/change-email/request', {
        'userId': userId,
        'currentPassword': currentPassword,
        'newEmail': newEmail.trim(),
      });

  Future<Map<String, dynamic>> submitMatchReport({
    required String matchId,
    required String reporterId,
    required String reportedId,
    required String category,
    String description = '',
    List<Map<String, dynamic>> serverLogs = const [],
  }) =>
      _post('/v1/reports', {
        'matchId': matchId,
        'reporterId': reporterId,
        'reportedId': reportedId,
        'category': category,
        'description': description,
        'serverLogs': serverLogs,
      });
}
