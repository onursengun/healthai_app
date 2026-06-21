import 'package:flutter/material.dart';
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../main.dart';
import '../data/history_repository.dart';
import '../data/history_dao.dart';

class LiverHistoryScreen extends StatefulWidget {
  final int? autoLoadRecordId;
  const LiverHistoryScreen({super.key, this.autoLoadRecordId});
  @override
  State<LiverHistoryScreen> createState() => _LiverHistoryScreenState();
}

class _LiverHistoryScreenState extends State<LiverHistoryScreen> {
  List<Map<String, dynamic>> _historyData = [];
  List<int> _bookmarkedIds = [];
  int _selectedTabIndex = 0;
  Map<String, dynamic>? _selectedRecord;
  String _sortFilter = 'Yeniden Eskiye';
  late final HistoryRepository _repository;

  @override
  void initState() {
    super.initState();
    _repository = HistoryRepository(HistoryDao());
    _loadBookmarksAndHistory();
  }

  void _loadBookmarksAndHistory() async {
    final prefs = await SharedPreferences.getInstance();
    final String? bookmarksStr = prefs.getString('liver_bookmarks');
    if (bookmarksStr != null) {
      _bookmarkedIds = List<int>.from(json.decode(bookmarksStr));
    }
    _loadHistory();
  }

  Future<void> _saveBookmarks() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('liver_bookmarks', json.encode(_bookmarkedIds));
  }

  void _toggleBookmark(int id) {
    setState(() {
      if (_bookmarkedIds.contains(id)) {
        _bookmarkedIds.remove(id);
      } else {
        _bookmarkedIds.add(id);
      }
      _saveBookmarks();
      _sortHistory();
    });
  }

  void _loadHistory() async {
    final data = await _repository.fetchBySlug('liver');
    if (!mounted) return;
    setState(() {
      _historyData = data;
      _sortHistory();
    });
    if (widget.autoLoadRecordId != null && _selectedRecord == null) {
      try {
        final target = _historyData.firstWhere((element) => element['ID'] == widget.autoLoadRecordId);
        _selectRecord(target);
      } catch (e) {
        FocusManager.instance.primaryFocus?.unfocus();
      }
    }
  }

  void _sortHistory() {
    List<Map<String, dynamic>> bookmarked = [];
    List<Map<String, dynamic>> unbookmarked = [];
    for (var item in _historyData) {
      if (_bookmarkedIds.contains(item['ID'])) {
        bookmarked.add(item);
      } else {
        unbookmarked.add(item);
      }
    }
    bookmarked.sort((a, b) => _bookmarkedIds.indexOf(a['ID']).compareTo(_bookmarkedIds.indexOf(b['ID'])));
    if (_sortFilter == 'Yeniden Eskiye') {
      unbookmarked.sort((a, b) => b['Tarih'].toString().compareTo(a['Tarih'].toString()));
    } else if (_sortFilter == 'Eskiden Yeniye') {
      unbookmarked.sort((a, b) => a['Tarih'].toString().compareTo(b['Tarih'].toString()));
    } else if (_sortFilter == 'Yüksek Risk') {
      unbookmarked.sort((a, b) => (b['RiskSkoru'] as int).compareTo(a['RiskSkoru'] as int));
    } else if (_sortFilter == 'Düşük Risk') {
      unbookmarked.sort((a, b) => (a['RiskSkoru'] as int).compareTo(b['RiskSkoru'] as int));
    }
    setState(() {
      _historyData = [...bookmarked, ...unbookmarked];
    });
  }

  void _onReorderBookmarks(int oldIndex, int newIndex) {
    if (oldIndex < _bookmarkedIds.length && newIndex <= _bookmarkedIds.length) {
      setState(() {
        if (oldIndex < newIndex) {
          newIndex -= 1;
        }
        final int item = _bookmarkedIds.removeAt(oldIndex);
        _bookmarkedIds.insert(newIndex, item);
        _saveBookmarks();
        _sortHistory();
      });
    }
  }

  Future<void> _showDeleteDialog(int id) async {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Kaydı Sil"),
        content: const Text("Bu analiz kaydını silmek istediğinize emin misiniz?"),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("İptal", style: TextStyle(color: Colors.grey, fontWeight: FontWeight.bold)),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(context);
              await _repository.removeAnalysis(id);
              if (_bookmarkedIds.contains(id)) {
                _bookmarkedIds.remove(id);
                await _saveBookmarks();
              }
              if (_selectedRecord != null && _selectedRecord!['ID'] == id) {
                setState(() {
                  _selectedRecord = null;
                  _selectedTabIndex = 0;
                });
              }
              _loadHistory();
            },
            child: const Text("Sil", style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  Future<void> _showClearAllDialog() async {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Tümünü Sil"),
        content: const Text("Karaciğer modülüne ait tüm analiz geçmişinizi silmek istediğinize emin misiniz?"),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("İptal", style: TextStyle(color: Colors.grey, fontWeight: FontWeight.bold)),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(context);
              await _repository.clearBySlug('liver');
              _bookmarkedIds.clear();
              await _saveBookmarks();
              setState(() {
                _selectedRecord = null;
                _selectedTabIndex = 0;
              });
              _loadHistory();
            },
            child: const Text("Tümünü Sil", style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  void _selectRecord(Map<String, dynamic> record) {
    setState(() {
      _selectedRecord = record;
      _selectedTabIndex = 1;
    });
  }

  double _extractParamValue(String data, String param) {
    if (data.isEmpty) return 0.0;
    List<String> parts = data.split(',');
    for (String part in parts) {
      List<String> kv = part.split(':');
      if (kv.length == 2 && kv[0].trim() == param) {
        return double.tryParse(kv[1].trim()) ?? 0.0;
      }
    }
    return 0.0;
  }

  void _showChartDetails(Map<String, dynamic> item, int index, bool isDark, Color cardColor, Color textColor, Color borderColor, Color inputBgColor) {
    Map<String, String> parsedInputs = {};
    if (item['GirdiVerisi'] != null) {
      List<String> parts = item['GirdiVerisi'].split(',');
      for (String part in parts) {
        List<String> kv = part.split(':');
        if (kv.length == 2) {
          parsedInputs[kv[0].trim()] = kv[1].trim();
        }
      }
    }
    showDialog(
      context: context,
      builder: (context) {
        return Dialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          backgroundColor: cardColor,
          child: Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(color: cardColor, borderRadius: BorderRadius.circular(20)),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    const SizedBox(width: 36),
                    Expanded(
                      child: Text(
                        "Tahlil ${index + 1} Detayı",
                        textAlign: TextAlign.center,
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: textColor),
                      ),
                    ),
                    InkWell(
                      onTap: () => Navigator.pop(context),
                      child: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(color: Colors.red.withValues(alpha: 0.1), shape: BoxShape.circle),
                        child: const Icon(Icons.close, color: Colors.red, size: 20),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                ...parsedInputs.entries.map((e) {
                  Map<String, String> labelMap = {
                    'ALT': 'ALT Enzimi',
                    'AST': 'AST Enzimi',
                    'ALP': 'ALP Enzimi',
                    'TBIL': 'Total Bilirubin',
                    'ALB': 'Albümin',
                    'PLT': 'Platelet (PLT)',
                    'Yas': 'Yaş'
                  };
                  String displayLabel = labelMap[e.key] ?? e.key;
                  return Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: inputBgColor,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: borderColor),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(displayLabel, style: TextStyle(fontWeight: FontWeight.bold, color: isDark ? Colors.grey.shade300 : const Color(0xFF334155))),
                        Text(e.value, style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16, color: Colors.orange.shade700)),
                      ],
                    ),
                  );
                }),
                const SizedBox(height: 12),
                Text("Kayıt Tarihi: ${item['Tarih']}", style: TextStyle(fontSize: 12, color: isDark ? Colors.grey.shade400 : Colors.grey, fontWeight: FontWeight.w600)),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    bool isDark = Theme.of(context).brightness == Brightness.dark;
    Color cardColor = isDark ? const Color(0xFF1E293B) : Colors.white;
    Color inputBgColor = isDark ? const Color(0xFF334155) : const Color(0xFFF8FAFC);
    Color textColor = isDark ? Colors.white : const Color(0xFF1E293B);
    Color borderColor = isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0);
    Color subtitleColor = isDark ? Colors.grey.shade400 : Colors.grey;
    return Scaffold(
      appBar: AppBar(
        title: Text('Karaciğer Kayıtları', style: TextStyle(fontWeight: FontWeight.bold, color: textColor)),
        centerTitle: true,
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: IconThemeData(color: textColor),
      ),
      drawer: const AppDrawer(),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(20.0),
            child: Row(
              children: [
                Container(
                  width: 60, height: 60,
                  decoration: BoxDecoration(color: Colors.amber.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(16)),
                  child: Icon(Icons.medication_liquid, color: Colors.amber.shade600, size: 30),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text("Analiz Geçmişi", style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: textColor)),
                      Text("Enzim değerleri, FIB-4 ve analiz geçmişi", style: TextStyle(fontSize: 12, color: subtitleColor)),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Container(
            decoration: BoxDecoration(border: Border(bottom: BorderSide(color: borderColor))),
            child: Row(
              children: [
                _buildTabBtn("Analiz Listesi", 0, isDark),
                _buildTabBtn("Detaylı Analiz", 1, isDark),
                _buildTabBtn("Grafikler", 2, isDark),
              ],
            ),
          ),
          Expanded(child: _buildSelectedTabContent(isDark, cardColor, textColor, borderColor, inputBgColor, subtitleColor)),
        ],
      ),
    );
  }

  Widget _buildTabBtn(String title, int index, bool isDark) {
    bool isActive = _selectedTabIndex == index;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _selectedTabIndex = index),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 16),
          decoration: BoxDecoration(border: Border(bottom: BorderSide(color: isActive ? Colors.orange : Colors.transparent, width: 3))),
          child: Text(
            title,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13,
              fontWeight: isActive ? FontWeight.bold : FontWeight.w600,
              color: isActive ? Colors.orange.shade700 : (isDark ? Colors.grey.shade500 : Colors.grey),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSelectedTabContent(bool isDark, Color cardColor, Color textColor, Color borderColor, Color inputBgColor, Color subtitleColor) {
    if (_selectedTabIndex == 0) return _buildListView(isDark, cardColor, textColor, borderColor, inputBgColor, subtitleColor);
    if (_selectedTabIndex == 1) return SingleChildScrollView(padding: const EdgeInsets.all(20), child: _buildDetailView(isDark, cardColor, textColor, borderColor, inputBgColor, subtitleColor));
    return SingleChildScrollView(padding: const EdgeInsets.all(20), child: _buildChartsView(isDark, cardColor, textColor, borderColor, inputBgColor, subtitleColor));
  }

  Widget _buildListView(bool isDark, Color cardColor, Color textColor, Color borderColor, Color inputBgColor, Color subtitleColor) {
    if (_historyData.isEmpty) {
      return SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Container(
          width: double.infinity, padding: const EdgeInsets.all(40),
          decoration: BoxDecoration(color: cardColor, borderRadius: BorderRadius.circular(24), border: Border.all(color: borderColor)),
          child: Column(children: [Icon(Icons.folder_open, size: 60, color: subtitleColor), const SizedBox(height: 16), Text("Henüz kayıtlı analiz bulunmuyor.", style: TextStyle(color: subtitleColor))]),
        ),
      );
    }
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text("Sıralama:", style: TextStyle(fontWeight: FontWeight.bold, color: textColor)),
              Row(
                children: [
                  DropdownButton<String>(
                    value: _sortFilter, underline: const SizedBox(), dropdownColor: cardColor,
                    style: TextStyle(color: Colors.orange.shade700, fontWeight: FontWeight.bold),
                    items: const [
                      DropdownMenuItem(value: 'Yeniden Eskiye', child: Text("Yeniden Eskiye")),
                      DropdownMenuItem(value: 'Eskiden Yeniye', child: Text("Eskiden Yeniye")),
                      DropdownMenuItem(value: 'Yüksek Risk', child: Text("Yüksek Risk")),
                      DropdownMenuItem(value: 'Düşük Risk', child: Text("Düşük Risk")),
                    ],
                    onChanged: (val) { if (val != null) setState(() { _sortFilter = val; _sortHistory(); }); },
                  ),
                  IconButton(icon: const Icon(Icons.delete_sweep, color: Colors.red), onPressed: _showClearAllDialog),
                ],
              )
            ],
          ),
        ),
        Expanded(
          child: Theme(
            data: ThemeData(canvasColor: Colors.transparent),
            child: ReorderableListView.builder(
              itemCount: _historyData.length, onReorder: _onReorderBookmarks,
              itemBuilder: (context, index) {
                final item = _historyData[index];
                final score = item['RiskSkoru'] as int;
                final bool isBookmarked = _bookmarkedIds.contains(item['ID']);
                Color statusColor = score >= 60 ? Colors.red : score >= 30 ? Colors.orange : Colors.green;
                return Container(
                  key: ValueKey(item['ID']),
                  margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                  decoration: BoxDecoration(
                    color: isBookmarked ? Colors.amber.withValues(alpha: 0.05) : cardColor,
                    borderRadius: BorderRadius.circular(16), border: Border.all(color: isBookmarked ? Colors.amber.withValues(alpha: 0.3) : borderColor),
                  ),
                  child: ListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    leading: IconButton(icon: Icon(isBookmarked ? Icons.star : Icons.star_border, color: isBookmarked ? Colors.amber : Colors.grey), onPressed: () => _toggleBookmark(item['ID'])),
                    title: Text(item['Tarih'], style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: textColor)),
                    subtitle: Row(
                      children: [
                        Container(
                          width: 60, height: 6, margin: const EdgeInsets.only(right: 8, top: 4),
                          decoration: BoxDecoration(color: isDark ? const Color(0xFF334155) : Colors.grey.shade200, borderRadius: BorderRadius.circular(10)),
                          child: FractionallySizedBox(alignment: Alignment.centerLeft, widthFactor: (score / 100).clamp(0.0, 1.0), child: Container(decoration: BoxDecoration(color: statusColor, borderRadius: BorderRadius.circular(10)))),
                        ),
                        Padding(padding: const EdgeInsets.only(top: 4), child: Text("%$score", style: TextStyle(color: statusColor, fontWeight: FontWeight.bold, fontSize: 12))),
                      ],
                    ),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4), decoration: BoxDecoration(color: statusColor.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(8)), child: Text(item['SonucDurumu'], style: TextStyle(color: statusColor, fontSize: 10, fontWeight: FontWeight.bold))),
                        const SizedBox(width: 8),
                        InkWell(onTap: () => _selectRecord(item), child: Container(padding: const EdgeInsets.all(8), decoration: BoxDecoration(color: Colors.orange.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(8)), child: Icon(Icons.remove_red_eye, color: Colors.orange.shade700, size: 20))),
                        const SizedBox(width: 8),
                        InkWell(onTap: () => _showDeleteDialog(item['ID']), child: Container(padding: const EdgeInsets.all(8), decoration: BoxDecoration(color: Colors.red.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(8)), child: const Icon(Icons.delete, color: Colors.red, size: 20))),
                        if (isBookmarked) const Icon(Icons.drag_handle, color: Colors.grey),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        )
      ],
    );
  }

  Widget _buildDetailView(bool isDark, Color cardColor, Color textColor, Color borderColor, Color inputBgColor, Color subtitleColor) {
    if (_selectedRecord == null) return Container(width: double.infinity, padding: const EdgeInsets.all(40), decoration: BoxDecoration(color: cardColor, borderRadius: BorderRadius.circular(24), border: Border.all(color: borderColor)), child: Column(children: [Icon(Icons.touch_app, size: 60, color: subtitleColor), const SizedBox(height: 16), Text("Henüz Bir Kayıt Seçilmedi", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: textColor)), const SizedBox(height: 8), Text("Detayları görmek için listeden bir kaydın İncele butonuna basınız.", textAlign: TextAlign.center, style: TextStyle(color: subtitleColor))]));
    Map<String, String> parsedInputs = {};
    if (_selectedRecord!['GirdiVerisi'] != null) { List<String> parts = _selectedRecord!['GirdiVerisi'].split(','); for (String part in parts) { List<String> kv = part.split(':'); if (kv.length == 2) parsedInputs[kv[0].trim()] = kv[1].trim(); } }
    final alt = parsedInputs['ALT'] ?? '0'; final ast = parsedInputs['AST'] ?? '0'; final alp = parsedInputs['ALP'] ?? '0'; final tbil = parsedInputs['TBIL'] ?? parsedInputs['TB'] ?? '0'; final alb = parsedInputs['ALB'] ?? parsedInputs['AL'] ?? '0'; final plt = parsedInputs['PLT'] ?? '0'; final yas = parsedInputs['Yas'] ?? '0';
    final score = _selectedRecord!['RiskSkoru'] as int;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(24), decoration: BoxDecoration(color: cardColor, borderRadius: BorderRadius.circular(24), border: Border.all(color: borderColor)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text("Karaciğer Enzim ve FIB-4 Değerleri", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: textColor)),
            const SizedBox(height: 20),
            _buildValueBar("ALT (Alanin Aminotransferaz)", alt, (double.tryParse(alt) ?? 0) / 100, Colors.red, isDark, textColor),
            _buildValueBar("AST (Aspartat Aminotransferaz)", ast, (double.tryParse(ast) ?? 0) / 100, Colors.orange, isDark, textColor),
            _buildValueBar("ALP (Alkalen Fosfataz)", alp, (double.tryParse(alp) ?? 0) / 150, Colors.deepPurple, isDark, textColor),
            _buildValueBar("Platelet (PLT - Trombosit)", plt, (double.tryParse(plt) ?? 0) / 400, Colors.blue, isDark, textColor),
            _buildValueBar("Total Bilirubin", tbil, (double.tryParse(tbil) ?? 0) / 2, Colors.amber, isDark, textColor),
            _buildValueBar("Albümin", alb, (double.tryParse(alb) ?? 0) / 6, Colors.teal, isDark, textColor),
            _buildValueBar("Yaş Faktörü", yas, (double.tryParse(yas) ?? 0) / 100, Colors.blueGrey, isDark, textColor),
          ]),
        ),
        const SizedBox(height: 20),
        Container(
          width: double.infinity, padding: const EdgeInsets.all(24), decoration: BoxDecoration(color: const Color(0xFF1E1B4B), borderRadius: BorderRadius.circular(24)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text("AI SONUCU", style: TextStyle(color: Colors.white54, fontWeight: FontWeight.bold, letterSpacing: 2, fontSize: 12)),
            const SizedBox(height: 8),
            Text("%$score", style: const TextStyle(color: Colors.white, fontSize: 40, fontWeight: FontWeight.w900)),
            Text(_selectedRecord!['SonucDurumu'], style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
            const SizedBox(height: 16),
            Container(width: double.infinity, height: 4, decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(10)), child: FractionallySizedBox(alignment: Alignment.centerLeft, widthFactor: (score / 100).clamp(0.0, 1.0), child: Container(decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(10))))),
            const SizedBox(height: 16),
            Text("Tarih: ${_selectedRecord!['Tarih']}", style: const TextStyle(color: Colors.white54, fontSize: 13)),
          ]),
        ),
      ],
    );
  }

  Widget _buildValueBar(String title, String value, double ratio, Color color, bool isDark, Color textColor) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [Text(title, style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: isDark ? Colors.grey.shade300 : const Color(0xFF334155))), Text(value, style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: textColor))]),
        const SizedBox(height: 8),
        Container(width: double.infinity, height: 12, decoration: BoxDecoration(color: isDark ? const Color(0xFF334155) : Colors.grey.shade200, borderRadius: BorderRadius.circular(10)), child: FractionallySizedBox(alignment: Alignment.centerLeft, widthFactor: ratio.clamp(0.0, 1.0), child: Container(decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(10))))),
      ]),
    );
  }

  Widget _buildChartsView(bool isDark, Color cardColor, Color textColor, Color borderColor, Color inputBgColor, Color subtitleColor) {
    if (_historyData.isEmpty) return Center(child: Text("Grafik çizilecek yeterli veri yok.", style: TextStyle(color: subtitleColor)));
    final chartData = _historyData.reversed.toList();
    final List<Map<String, dynamic>> parameters = [
      {'title': 'Risk Skoru Eğilimi', 'key': 'RiskSkoru', 'max': 100.0, 'color': Colors.red.shade600},
      {'title': 'ALT Enzimi Değişimi', 'key': 'ALT', 'max': 100.0, 'color': Colors.orange.shade600},
      {'title': 'AST Enzimi Değişimi', 'key': 'AST', 'max': 100.0, 'color': Colors.amber.shade600},
      {'title': 'Platelet (PLT) Eğilimi', 'key': 'PLT', 'max': 400.0, 'color': Colors.blue.shade600},
      {'title': 'Total Bilirubin Değişimi', 'key': 'TBIL', 'max': 2.0, 'color': Colors.teal.shade600},
      {'title': 'Albümin Değişimi', 'key': 'ALB', 'max': 6.0, 'color': Colors.indigo.shade600},
    ];
    return Column(
      children: parameters.map((param) {
        return Container(
          margin: const EdgeInsets.only(bottom: 20), padding: const EdgeInsets.all(24), width: double.infinity,
          decoration: BoxDecoration(color: cardColor, borderRadius: BorderRadius.circular(24), border: Border.all(color: borderColor)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(param['title'], style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: textColor)),
            const SizedBox(height: 24),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: SizedBox(height: 220, child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: chartData.asMap().entries.map((entry) {
                int index = entry.key; var item = entry.value; double val = param['key'] == 'RiskSkoru' ? (item['RiskSkoru'] as int).toDouble() : _extractParamValue(item['GirdiVerisi'] as String? ?? '', param['key']);
                double ratio = (val / param['max']).clamp(0.0, 1.0); if (val > 0 && ratio < 0.05) ratio = 0.05;
                String displayVal = val.toStringAsFixed(val.truncateToDouble() == val ? 0 : 1);
                return GestureDetector(
                  onTap: () => _showChartDetails(item, index, isDark, cardColor, textColor, borderColor, inputBgColor),
                  child: Padding(padding: const EdgeInsets.only(right: 28.0), child: Column(mainAxisAlignment: MainAxisAlignment.end, children: [
                    Text(displayVal, style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: param['color'])),
                    const SizedBox(height: 4),
                    Container(width: 30, height: ratio * 150, decoration: BoxDecoration(color: param['color'], borderRadius: BorderRadius.circular(6))),
                    const SizedBox(height: 8),
                    Text("Tahlil ${index + 1}", style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: isDark ? Colors.grey.shade300 : Colors.black87)),
                    Text(item['Tarih'].toString().substring(0, 5), style: TextStyle(fontSize: 10, color: subtitleColor)),
                  ])),
                );
              }).toList())),
            ),
          ]),
        );
      }).toList(),
    );
  }
}