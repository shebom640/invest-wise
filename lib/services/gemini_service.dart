import 'dart:convert';
import 'package:http/http.dart' as http;

class GeminiService {
  static const String apiKey = 'AIzaSyC6BNMR_2EVeni3j0yFZbLRWTWJLJLpaS8';
  static const String endpoint =
      'https://generativelanguage.googleapis.com/v1beta/models/gemini-2.0-flash:generateContent?key=$apiKey';

  static Future<String> getRecommendation(String prompt) async {
    final response = await http.post(
      Uri.parse(endpoint),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'contents': [
          {
            'parts': [
              {'text': prompt}
            ]
          }
        ]
      }),
    );

    final decoded = json.decode(response.body);
    return decoded['candidates']?[0]['content']?['parts']?[0]['text'] ??
        'No recommendation found.';
  }
}
