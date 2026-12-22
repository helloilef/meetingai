import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import 'settings.dart';

class Api {
  /// Upload an audio file, get the transcript text back.
  static Future<String> transcribe(File audio, String lang) async {
    final base = await Settings.serverUrl();
    final req = http.MultipartRequest('POST', Uri.parse('$base/transcribe'));
    req.fields['language'] = lang;
    req.files.add(await http.MultipartFile.fromPath('file', audio.path));

    final streamed = await req.send().timeout(const Duration(minutes: 5));
    final res = await http.Response.fromStream(streamed);
    if (res.statusCode != 200) {
      throw Exception('Server error ${res.statusCode}: ${res.body}');
    }
    return jsonDecode(utf8.decode(res.bodyBytes))['transcript'] as String;
  }

  /// Send the transcript, get summary / decisions / tasks / minutes back.
  static Future<Map<String, dynamic>> analyze(String transcript, String lang) async {
    final base = await Settings.serverUrl();
    final res = await http
        .post(
          Uri.parse('$base/analyze'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({'transcript': transcript, 'language': lang}),
        )
        .timeout(const Duration(minutes: 2));
    if (res.statusCode != 200) {
      throw Exception('Server error ${res.statusCode}: ${res.body}');
    }
    return jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
  }
}
