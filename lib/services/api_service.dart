// lib/services/api_service.dart
import 'dart:convert';
import 'dart:io';
import 'package:dio/dio.dart';
import 'package:flutter/widgets.dart';
import 'package:image_picker/image_picker.dart';
import 'user_session.dart';

/// Cambia según dónde corras el backend:
/// - Emulador Android: http://10.0.2.2:5000/api
/// - Dispositivo físico: http://<IP_PC>:5000/api
const String baseUrl = 'http://10.0.2.2:5000/api';

class ApiService {
  static final Dio _dio = Dio(BaseOptions(
    baseUrl: baseUrl,
    connectTimeout: const Duration(seconds: 15),
    receiveTimeout: const Duration(seconds: 15),
  ));

  static GlobalKey<NavigatorState>? navigatorKey;

  /// Inicializa interceptores (llamar en main.dart)
  static void init({GlobalKey<NavigatorState>? navKey}) {
    navigatorKey = navKey;
    _dio.interceptors.clear();
    _dio.interceptors.add(InterceptorsWrapper(
      onRequest: (options, handler) async {
        final token = await UserSession.getToken();
        if (token != null && token.isNotEmpty) {
          options.headers['Authorization'] = 'Bearer $token';
        }
        return handler.next(options);
      },
      onError: (err, handler) async {
        final status = err.response?.statusCode;
        if (status == 401) {
          // token inválido/expirado -> limpiar sesión y forzar login
          await UserSession.clearSession();
          try {
            navigatorKey?.currentState?.pushNamedAndRemoveUntil('/login', (r) => false);
          } catch (_) {}
        }
        return handler.next(err);
      },
    ));
  }

  /// LOGIN -> devuelve access_token (String)
  static Future<String> login({
    required String email,
    required String password,
  }) async {
    final Response res = await _dio.post('/login', data: {
      'email': email,
      'password': password,
    });

    if (res.statusCode == 200 && res.data != null && res.data['access_token'] != null) {
      return res.data['access_token'] as String;
    }

    // Lanzar excepción con info para que el login muestre mensajes correctos.
    throw Exception('Login failed (${res.statusCode}): ${res.statusMessage ?? res.data}');
  }

  /// LISTAR denuncias
  static Future<List<Denuncia>> listDenuncias() async {
    final res = await _dio.get('/denuncias');
    if (res.statusCode == 200 && res.data is List) {
      final data = res.data as List;
      return data.map((e) => Denuncia.fromJson(Map<String, dynamic>.from(e))).toList();
    }
    throw Exception('Error al listar denuncias');
  }

  /// CREATE denuncia -> convierte imagen a base64 y envía JSON
  static Future<bool> createDenuncia({
    required String correo,
    required String descripcion,
    required XFile photo,
    required double lat,
    required double lng,
  }) async {
    final bytes = await File(photo.path).readAsBytes();
    final b64 = base64Encode(bytes);
    final payload = {
      'correo': correo,
      'descripcion': descripcion,
      'ubicacion': {'lat': lat, 'lng': lng},
      'foto': 'data:image/jpeg;base64,$b64',
    };

    final res = await _dio.post('/denuncias', data: payload);
    return res.statusCode == 200 || res.statusCode == 201;
  }

  /// DELETE denuncia
  static Future<bool> deleteDenuncia(int id) async {
    final res = await _dio.delete('/denuncias/$id');
    return res.statusCode == 200 || res.statusCode == 204;
  }
}

/// Modelo Denuncia
class Denuncia {
  final int id;
  final String correo;
  final String descripcion;
  final String imageUrl;
  final double lat;
  final double lng;

  Denuncia({
    required this.id,
    required this.correo,
    required this.descripcion,
    required this.imageUrl,
    required this.lat,
    required this.lng,
  });

  factory Denuncia.fromJson(Map<String, dynamic> json) => Denuncia(
        id: json['id'],
        correo: json['correo'] ?? '',
        descripcion: json['descripcion'] ?? '',
        imageUrl: json['image_url'] ?? '',
        lat: (json['ubicacion']?['lat'] ?? 0.0).toDouble(),
        lng: (json['ubicacion']?['lng'] ?? 0.0).toDouble(),
      );
}
