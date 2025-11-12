import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'models.dart';
import 'cache.dart';

class WeatherApi {
  WeatherApi({http.Client? client})
      : _client = client ?? http.Client();

  final http.Client _client;
  final _cache = SimpleCache<Weather>(const Duration(minutes: 2));

  String get _apiKey {
    final key = dotenv.env['OWM_API_KEY'];
    if (key == null || key.isEmpty) {
      throw StateError('Falta OWM_API_KEY en .env');
    }
    return key;
  }

  Uri _buildUri(String city) {
    return Uri.https('api.openweathermap.org', '/data/2.5/weather', {
      'q': city,
      'appid': _apiKey,
      'units': 'metric',
      'lang': 'es',
    });
  }

  Future<Weather> fetchWeather(String city) async {
    final cacheKey = city.toLowerCase().trim();
    final cached = _cache.get(cacheKey);
    if (cached != null) return cached;

    final uri = _buildUri(city);
    final resp = await _getWithRetry(uri);

    if (resp.statusCode == 200) {
      final data = json.decode(resp.body) as Map<String, dynamic>;
      final w = Weather.fromJson(data);
      _cache.set(cacheKey, w);
      return w;
    }

    if (resp.statusCode == 401) {
      throw WeatherException('No autorizado. Verifica tu API key.');
    }
    if (resp.statusCode == 404) {
      throw WeatherException('Ciudad no encontrada.');
    }
    if (resp.statusCode == 429) {
      throw WeatherException('Límite de peticiones excedido (429). Intenta más tarde.');
    }

    throw WeatherException('Error ${resp.statusCode}: ${resp.reasonPhrase ?? 'Solicitud fallida'}');
  }

  Future<http.Response> _getWithRetry(Uri uri) async {
    const maxAttempts = 3;
    int attempt = 0;
    Duration backoff(int n) => Duration(milliseconds: 300 * (1 << n));

    while (true) {
      attempt++;
      try {
        final response = await _client.get(uri).timeout(const Duration(seconds: 8));

        if (response.statusCode == 429 && attempt < maxAttempts) {
          // Respeta Retry-After si existe; si no, usa backoff exponencial.
          final retryAfter = response.headers['retry-after'];
          Duration wait = backoff(attempt);
          if (retryAfter != null) {
            final seconds = int.tryParse(retryAfter);
            if (seconds != null) {
              wait = Duration(seconds: seconds);
            }
          }
          if (kDebugMode) {
            print('429 recibido. Reintentando en ${wait.inMilliseconds}ms...');
          }
          await Future.delayed(wait);
          continue;
        }

        // Reintentos para 5xx
        if (response.statusCode >= 500 && attempt < maxAttempts) {
          await Future.delayed(backoff(attempt));
          continue;
        }

        return response;
      } on TimeoutException {
        if (attempt >= maxAttempts) rethrow;
        await Future.delayed(backoff(attempt));
      } on http.ClientException {
        if (attempt >= maxAttempts) rethrow;
        await Future.delayed(backoff(attempt));
      }
    }
  }
}

class WeatherException implements Exception {
  final String message;
  WeatherException(this.message);
  @override
  String toString() => message;
}
