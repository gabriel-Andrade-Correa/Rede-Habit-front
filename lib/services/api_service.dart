import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';

class ApiService {
  ApiService({required this.baseUrl});

  final String baseUrl;

  Future<T> _withNetworkGuard<T>(Future<T> Function() request) async {
    try {
      return await request();
    } on http.ClientException catch (e) {
      throw Exception(
        'Falha ao conectar na API ($baseUrl): ${e.message}. '
        'Verifique se o backend esta rodando e se API_BASE_URL esta correto.',
      );
    } on SocketException catch (e) {
      throw Exception(
        'Sem conexao com a API ($baseUrl): ${e.message}. '
        'Verifique rede, backend e API_BASE_URL.',
      );
    }
  }

  Map<String, String> _headers([String? token]) {
    return {
      'Content-Type': 'application/json',
      if (token != null) 'Authorization': 'Bearer $token',
    };
  }

  Future<Map<String, dynamic>> register({
    required String name,
    required String email,
    required String password,
  }) async {
    final response = await _withNetworkGuard(
      () => http.post(
        Uri.parse('$baseUrl/auth/register'),
        headers: _headers(),
        body: jsonEncode({
          'name': name,
          'email': email,
          'password': password,
        }),
      ),
    );

    return _decode(response);
  }

  Future<Map<String, dynamic>> login({
    required String email,
    required String password,
  }) async {
    final response = await _withNetworkGuard(
      () => http.post(
        Uri.parse('$baseUrl/auth/login'),
        headers: _headers(),
        body: jsonEncode({
          'email': email,
          'password': password,
        }),
      ),
    );

    return _decode(response);
  }

  Future<Map<String, dynamic>> getProfile(String token) async {
    final response = await _withNetworkGuard(
      () => http.get(
        Uri.parse('$baseUrl/me/profile'),
        headers: _headers(token),
      ),
    );

    return _decode(response);
  }

  Future<Map<String, dynamic>> getHabits(String token) async {
    final response = await _withNetworkGuard(
      () => http.get(
        Uri.parse('$baseUrl/habits'),
        headers: _headers(token),
      ),
    );

    return _decode(response);
  }

  Future<Map<String, dynamic>> createHabit({
    required String token,
    required String title,
    required String kind,
    double? targetValue,
    String? unit,
  }) async {
    final response = await _withNetworkGuard(
      () => http.post(
        Uri.parse('$baseUrl/habits'),
        headers: _headers(token),
        body: jsonEncode({
          'title': title,
          'frequency': 'daily',
          'kind': kind,
          'targetValue': targetValue,
          'unit': unit,
        }),
      ),
    );

    return _decode(response);
  }

  Future<Map<String, dynamic>> completeHabit({
    required String token,
    required String habitId,
    XFile? proofImage,
    String? mood,
    int? energy,
  }) async {
    if (proofImage != null) {
      final request = http.MultipartRequest(
        'POST',
        Uri.parse('$baseUrl/habits/$habitId/complete'),
      );
      request.headers['Authorization'] = 'Bearer $token';
      if (mood != null && mood.trim().isNotEmpty) {
        request.fields['mood'] = mood.trim();
      }
      if (energy != null) {
        request.fields['energy'] = '$energy';
      }
      request.files.add(
        http.MultipartFile.fromBytes(
          'proof',
          await proofImage.readAsBytes(),
          filename: _safeUploadFileName(proofImage),
        ),
      );

      final streamed = await _withNetworkGuard(request.send);
      final response = await http.Response.fromStream(streamed);
      return _decode(response);
    }

    final response = await _withNetworkGuard(
      () => http.post(
        Uri.parse('$baseUrl/habits/$habitId/complete'),
        headers: _headers(token),
        body: jsonEncode({
          if (mood != null && mood.trim().isNotEmpty) 'mood': mood.trim(),
          if (energy != null) 'energy': energy,
        }),
      ),
    );

    return _decode(response);
  }

  Future<void> deleteHabit({
    required String token,
    required String habitId,
  }) async {
    final response = await _withNetworkGuard(
      () => http.delete(
        Uri.parse('$baseUrl/habits/$habitId'),
        headers: _headers(token),
      ),
    );

    _decode(response);
  }

  Future<Map<String, dynamic>> getFeed(
    String token, {
    String? cursor,
    int limit = 20,
  }) async {
    final params = <String, String>{
      'limit': '$limit',
      if (cursor != null && cursor.isNotEmpty) 'cursor': cursor,
    };

    final response = await _withNetworkGuard(
      () => http.get(
        Uri.parse('$baseUrl/feed').replace(queryParameters: params),
        headers: _headers(token),
      ),
    );

    return _decode(response);
  }

  Future<Map<String, dynamic>> getJourney({
    required String token,
    int days = 7,
  }) async {
    final response = await _withNetworkGuard(
      () => http.get(
        Uri.parse('$baseUrl/journey?days=$days'),
        headers: _headers(token),
      ),
    );
    return _decode(response);
  }

  Future<Map<String, dynamic>> getTodayMissions(String token) async {
    final response = await _withNetworkGuard(
      () => http.get(
        Uri.parse('$baseUrl/missions/today'),
        headers: _headers(token),
      ),
    );
    return _decode(response);
  }

  Future<Map<String, dynamic>> getPlan30Days(String token) async {
    final response = await _withNetworkGuard(
      () => http.get(
        Uri.parse('$baseUrl/plan/30days'),
        headers: _headers(token),
      ),
    );
    return _decode(response);
  }

  Future<Map<String, dynamic>> getDuelCandidates(String token) async {
    final response = await _withNetworkGuard(
      () => http.get(
        Uri.parse('$baseUrl/duel/candidates'),
        headers: _headers(token),
      ),
    );
    return _decode(response);
  }

  Future<Map<String, dynamic>> getWeeklyDuel({
    required String token,
    String? opponentId,
  }) async {
    final uri = opponentId == null || opponentId.isEmpty
        ? Uri.parse('$baseUrl/duel/weekly')
        : Uri.parse('$baseUrl/duel/weekly?opponentId=$opponentId');
    final response = await _withNetworkGuard(
      () => http.get(
        uri,
        headers: _headers(token),
      ),
    );
    return _decode(response);
  }

  Future<Map<String, dynamic>> toggleLike({
    required String token,
    required String eventId,
  }) async {
    final response = await _withNetworkGuard(
      () => http.post(
        Uri.parse('$baseUrl/feed/$eventId/like'),
        headers: _headers(token),
        body: jsonEncode({}),
      ),
    );

    return _decode(response);
  }

  Future<void> deleteFeedEvent({
    required String token,
    required String eventId,
  }) async {
    final response = await _withNetworkGuard(
      () => http.delete(
        Uri.parse('$baseUrl/feed/$eventId'),
        headers: _headers(token),
      ),
    );

    _decode(response);
  }

  Future<Map<String, dynamic>> uploadAvatar({
    required String token,
    required XFile image,
  }) async {
    final request = http.MultipartRequest(
      'POST',
      Uri.parse('$baseUrl/me/avatar'),
    );
    request.headers['Authorization'] = 'Bearer $token';
    request.files.add(
      http.MultipartFile.fromBytes(
        'avatar',
        await image.readAsBytes(),
        filename: _safeUploadFileName(image),
      ),
    );

    final streamed = await _withNetworkGuard(request.send);
    final response = await http.Response.fromStream(streamed);
    return _decode(response);
  }

  String _safeUploadFileName(XFile image) {
    final imageName = image.name.trim();
    if (imageName.contains('.') && imageName.split('.').last.isNotEmpty) {
      return imageName;
    }

    final pathName = image.path.trim();
    if (pathName.isNotEmpty) {
      final extracted = pathName.split(Platform.pathSeparator).last.trim();
      if (extracted.contains('.') && extracted.split('.').last.isNotEmpty) {
        return extracted;
      }
    }

    return 'avatar.jpg';
  }

  Map<String, dynamic> _decode(http.Response response) {
    Map<String, dynamic> body;
    if (response.body.isEmpty) {
      body = <String, dynamic>{};
    } else {
      try {
        body = jsonDecode(response.body) as Map<String, dynamic>;
      } catch (_) {
        body = <String, dynamic>{
          'error': 'Resposta invalida da API (${response.statusCode})',
          'raw': response.body,
        };
      }
    }

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return body;
    }

    final message = body['error']?.toString() ?? 'Erro inesperado';
    throw Exception(message);
  }
}
