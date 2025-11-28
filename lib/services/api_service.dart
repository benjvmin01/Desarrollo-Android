import 'dart:convert';
import 'dart:typed_data';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';

// ================= IMPORTANTE =================
// Verifica que esta sea tu URL actual de Ngrok (la de la pantalla negra)
String kApiBase = "https://destructible-disklike-keisha.ngrok-free.dev";
// ==============================================

class Denuncia {
  final int id;
  final String correo;
  final String descripcion;
  final String imageUrl;
  final double? lat;
  final double? lng;

  Denuncia({
    required this.id,
    required this.correo,
    required this.descripcion,
    required this.imageUrl,
    this.lat,
    this.lng,
  });

  factory Denuncia.fromJson(Map<String, dynamic> j) {
    var ubi = j['ubicacion'] ?? {};
    return Denuncia(
      id: j['id'],
      correo: j['correo'],
      descripcion: j['descripcion'],
      imageUrl: j['image_url'] ?? '',
      // Hice esto un poco más seguro para evitar errores numéricos
      lat: ubi['lat'] != null ? (ubi['lat'] as num).toDouble() : null,
      lng: ubi['lng'] != null ? (ubi['lng'] as num).toDouble() : null,
    );
  }
}

class ApiService {
  // 1. DEFINIMOS LAS CABECERAS (HEADERS) AQUÍ
  // Esto incluye el "truco" para que Ngrok no muestre la pantalla de advertencia
  static const Map<String, String> _headers = {
    "Content-Type": "application/json",
    "ngrok-skip-browser-warning": "true",
  };

  // 2. LISTAR DENUNCIAS
  static Future<List<Denuncia>> listDenuncias() async {
    final r = await http.get(
      Uri.parse("$kApiBase/api/denuncias"),
      headers: _headers, // Usamos los headers aquí
    );

    if (r.statusCode != 200) {
      throw Exception("Error API (${r.statusCode}): ${r.body}");
    }

    final data = jsonDecode(r.body) as List;
    return data.map((e) => Denuncia.fromJson(e)).toList();
  }

  // 3. CREAR DENUNCIA
  static Future<void> createDenuncia({
    required String correo,
    required String descripcion,
    required XFile photo,
    required double lat,
    required double lng,
  }) async {
    Uint8List bytes = await photo.readAsBytes();
    String base64Image = base64Encode(bytes);

    final payload = {
      "correo": correo,
      "descripcion": descripcion,
      "foto": base64Image,
      "ubicacion": {"lat": lat, "lng": lng},
    };

    final r = await http.post(
      Uri.parse("$kApiBase/api/denuncias"),
      headers: _headers, // Usamos los headers aquí también
      body: jsonEncode(payload),
    );

    if (r.statusCode != 201) {
      throw Exception("Error creando: ${r.body}");
    }
  }

  // 4. ELIMINAR DENUNCIA (NUEVO)
  static Future<bool> deleteDenuncia(int id) async {
    try {
      final r = await http.delete(
        Uri.parse("$kApiBase/api/denuncias/$id"),
        headers: _headers, // Usamos los headers aquí también
      );

      if (r.statusCode == 200) {
        return true; // Se borró bien
      } else {
        print("Error borrando: ${r.body}");
        return false; // Hubo error
      }
    } catch (e) {
      print("Error de conexión al borrar: $e");
      return false;
    }
  }
}
