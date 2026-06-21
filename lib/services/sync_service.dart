import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:flutter/foundation.dart';

class SyncService {
  static const String serverUrl = 'https://onurtech.pythonanywhere.com/api/sync';

  static String currentUserName = 'Misafir Kullanıcı';
  static String currentUserEmail = 'Giriş Yapılmadı';

  static Future<void> sendData(Map<String, dynamic> data) async {
    try {
      final Map<String, dynamic> payload = Map.of(data);
      payload['UserName'] = currentUserName;
      payload['UserEmail'] = currentUserEmail;

      await http.post(
        Uri.parse(serverUrl),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(payload),
      );
    } catch (e) {
      debugPrint(e.toString());
    }
  }
}