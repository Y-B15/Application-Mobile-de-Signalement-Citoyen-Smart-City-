import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:http/http.dart' as http;

/// Envoi des photos vers Cloudinary (offre gratuite, sans carte bancaire).
/// Fichier : lib/core/services/photo_uploader.dart
///
/// Renseignez les deux valeurs ci-dessous (voir étape 9 du guide).
class PhotoUploader {
  PhotoUploader._();

  /// « Cloud name » affiché sur le tableau de bord Cloudinary.
  static const String cloudName = 'tlbucpry';

  /// Nom de l'upload preset créé en mode « Unsigned ».
  static const String uploadPreset = 'cityalert_unsigned';

  static bool get configured => cloudName != 'YOUR_CLOUD_NAME';

  /// Compresse la photo (1280 px, JPEG 75 %) puis l'envoie.
  /// Retourne l'URL https de l'image, ou null si Cloudinary n'est pas configuré.
  /// Lève une exception si l'envoi échoue (le formulaire affiche alors une erreur).
  static Future<String?> upload(String path) async {
    if (!configured) {
      debugPrint('PhotoUploader: cloudName non configuré, photo ignorée.');
      return null;
    }

    Uint8List? bytes;
    try {
      bytes = await FlutterImageCompress.compressWithFile(
        path,
        minWidth: 1280,
        minHeight: 1280,
        quality: 75,
      );
    } catch (e) {
      debugPrint('Compression impossible, envoi de l’original: $e');
    }
    bytes ??= await File(path).readAsBytes();

    final request = http.MultipartRequest(
      'POST',
      Uri.parse('https://api.cloudinary.com/v1_1/$cloudName/image/upload'),
    )
      ..fields['upload_preset'] = uploadPreset
      ..files.add(http.MultipartFile.fromBytes('file', bytes, filename: 'report.jpg'));

    final streamed = await request.send().timeout(const Duration(seconds: 45));
    final res = await http.Response.fromStream(streamed);
    if (res.statusCode != 200) {
      throw HttpException('Upload photo échoué (${res.statusCode}): ${res.body}');
    }
    final url = (jsonDecode(res.body) as Map<String, dynamic>)['secure_url'];
    return url is String ? url : null;
  }
}
