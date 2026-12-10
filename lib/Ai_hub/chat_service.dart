import 'dart:convert';
import 'package:http/http.dart' as http;
import 'api_config.dart';

class ChatService {
  Future<String> sendMessage(String message) async {
    final response = await http.post(
      Uri.parse("https://openrouter.ai/api/v1/chat/completions"),

      headers: {
        "Content-Type": "application/json",

        "Authorization": "Bearer ${ApiConfig.apiKey}",
      },

      body: jsonEncode({
        "model": "openai/gpt-3.5-turbo",

        "messages": [
          {"role": "user", "content": message},
        ],
      }),
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);

      return data["choices"][0]["message"]["content"];
    } else {
      return "API Error: ${response.statusCode}";
    }
  }
}
