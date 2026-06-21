import 'dart:convert';
import 'package:http/http.dart' as http;
import 'database_helper.dart';

class ApiService {
  static const String baseUrl = "http://10.0.2.2:5000";

  static Future<void> syncAnalysisData() async {
    final dbHelper = DatabaseHelper.instance;
    final unsyncedRecords = await dbHelper.queryUnsyncedRecords('analysis_history');

    for (var record in unsyncedRecords) {
      try {
        final response = await http.post(
          Uri.parse('$baseUrl/api/sync_mobile'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode(record),
        );

        if (response.statusCode == 200) {
          await dbHelper.markAsSynced('analysis_history', record['ID']);
        }
      } catch (e) {
        continue;
      }
    }
  }
}