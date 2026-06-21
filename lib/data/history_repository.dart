import 'history_dao.dart';

class HistoryRepository {
  final HistoryDao _dao;

  HistoryRepository(this._dao);

  Future<int> saveAnalysis(Map<String, dynamic> data) async {
    return await _dao.insertAnalysis(data);
  }

  Future<List<Map<String, dynamic>>> fetchAll() async {
    return await _dao.getAllAnalyses();
  }

  Future<List<Map<String, dynamic>>> fetchBySlug(String slug) async {
    return await _dao.getAnalysesBySlug(slug);
  }

  Future<int> removeAnalysis(int id) async {
    return await _dao.deleteAnalysis(id);
  }

  Future<void> clearBySlug(String slug) async {
    return await _dao.clearAllBySlug(slug);
  }
}