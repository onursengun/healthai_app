import '../services/database_helper.dart';

class HistoryDao {
  final String tableName = 'analysis_history';

  Future<int> insertAnalysis(Map<String, dynamic> data) async {
    return await DatabaseHelper.instance.insert(tableName, data);
  }

  Future<List<Map<String, dynamic>>> getAllAnalyses() async {
    return await DatabaseHelper.instance.queryAllRows(tableName);
  }

  Future<List<Map<String, dynamic>>> getAnalysesBySlug(String slug) async {
    final allData = await DatabaseHelper.instance.queryAllRows(tableName);
    return allData.where((row) => row['Slug'] == slug).toList();
  }

  Future<int> deleteAnalysis(int id) async {
    return await DatabaseHelper.instance.deleteAnalysis(id);
  }

  Future<void> clearAllBySlug(String slug) async {
    final allData = await DatabaseHelper.instance.queryAllRows(tableName);
    for (var row in allData) {
      if (row['Slug'] == slug) {
        await DatabaseHelper.instance.deleteAnalysis(row['ID'] as int);
      }
    }
  }
}