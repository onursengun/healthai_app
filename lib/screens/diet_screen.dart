import 'package:flutter/material.dart';
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../main.dart';
import '../services/sync_service.dart';
import '../domain/risk_calculator.dart';
import '../data/history_repository.dart';
import '../data/history_dao.dart';

class DietScreen extends StatefulWidget {
  const DietScreen({super.key});

  @override
  State<DietScreen> createState() => _DietScreenState();
}

class _DietScreenState extends State<DietScreen> with SingleTickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  final _weightController = TextEditingController();
  final _heightController = TextEditingController();
  final _ageController = TextEditingController();
  final PageController _pageController = PageController();

  late TabController _tabController;
  String _gender = 'Male';
  String _activity = 'low';
  String _goal = 'lose';
  String _dietType = 'mediterranean';

  Map<String, dynamic>? _analysisResult;
  List<Map<String, dynamic>> _dietHistory = [];
  List<int> _bookmarkedIds = [];
  String _sortBy = 'date_desc';

  late final HistoryRepository _repository;

  @override
  void initState() {
    super.initState();
    _repository = HistoryRepository(HistoryDao());
    _tabController = TabController(length: 2, vsync: this);
    _loadBookmarksAndHistory();
  }

  @override
  void dispose() {
    _weightController.dispose();
    _heightController.dispose();
    _ageController.dispose();
    _tabController.dispose();
    _pageController.dispose();
    super.dispose();
  }

  void _loadBookmarksAndHistory() async {
    final prefs = await SharedPreferences.getInstance();
    final String? bookmarksStr = prefs.getString('diet_bookmarks');
    if (bookmarksStr != null) {
      _bookmarkedIds = List<int>.from(json.decode(bookmarksStr));
    }
    _loadHistory();
  }

  Future<void> _saveBookmarks() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('diet_bookmarks', json.encode(_bookmarkedIds));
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
    final data = await _repository.fetchBySlug('diet');
    setState(() {
      _dietHistory = data;
      _sortHistory();
    });
  }

  void _sortHistory() {
    List<Map<String, dynamic>> bookmarked = [];
    List<Map<String, dynamic>> unbookmarked = [];

    for (var item in _dietHistory) {
      if (_bookmarkedIds.contains(item['ID'])) {
        bookmarked.add(item);
      } else {
        unbookmarked.add(item);
      }
    }

    bookmarked.sort((a, b) => _bookmarkedIds.indexOf(a['ID']).compareTo(_bookmarkedIds.indexOf(b['ID'])));

    if (_sortBy == 'date_desc') {
      unbookmarked.sort((a, b) => b['Tarih'].toString().compareTo(a['Tarih'].toString()));
    } else if (_sortBy == 'date_asc') {
      unbookmarked.sort((a, b) => a['Tarih'].toString().compareTo(b['Tarih'].toString()));
    } else if (_sortBy == 'cal_desc') {
      unbookmarked.sort((a, b) => (b['RiskSkoru'] as int).compareTo(a['RiskSkoru'] as int));
    } else if (_sortBy == 'cal_asc') {
      unbookmarked.sort((a, b) => (a['RiskSkoru'] as int).compareTo(b['RiskSkoru'] as int));
    }

    setState(() {
      _dietHistory = [...bookmarked, ...unbookmarked];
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
        content: const Text("Bu diyet programını silmek istediğinize emin misiniz?"),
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
        content: const Text("Kayıtlı tüm diyet geçmişinizi silmek istediğinize emin misiniz?"),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("İptal", style: TextStyle(color: Colors.grey, fontWeight: FontWeight.bold)),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(context);
              await _repository.clearBySlug('diet');
              _bookmarkedIds.clear();
              await _saveBookmarks();
              _loadHistory();
            },
            child: const Text("Tümünü Sil", style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  void _applyHistory(Map<String, dynamic> record) {
    Map<String, String> params = {};
    List<String> parts = record['GirdiVerisi'].toString().split(',');
    for (String part in parts) {
      if (part.contains(':')) {
        List<String> kv = part.split(':');
        params[kv[0].trim()] = kv[1].trim();
      }
    }

    String act = params['ACT'] ?? 'low';
    if (act == 'sedentary' || act == 'light') act = 'low';
    if (act == 'moderate') act = 'medium';
    if (act == 'active') act = 'high';

    String dType = params['TYPE'] ?? 'mediterranean';
    if (dType == 'classic') dType = 'mediterranean';
    if (dType == 'vegetarian') dType = 'dash';
    if (dType == 'vegan') dType = 'dairy';

    setState(() {
      _weightController.text = params['W'] ?? '';
      _heightController.text = params['H'] ?? '';
      _ageController.text = params['A'] ?? '';
      _gender = params['G'] ?? 'Male';
      _activity = act;
      _goal = params['GOAL'] ?? 'lose';
      _dietType = dType;
      _tabController.animateTo(0);
    });

    _calculateDietPlan(saveToDb: false);
  }

  void _calculateDietPlan({bool saveToDb = true}) async {
    FocusManager.instance.primaryFocus?.unfocus();

    final weight = double.tryParse(_weightController.text.replaceAll(',', '.')) ?? 0;
    final height = double.tryParse(_heightController.text.replaceAll(',', '.')) ?? 0;
    final age = int.tryParse(_ageController.text) ?? 0;

    if (weight <= 0 || height <= 0 || age <= 0) {
      return;
    }

    final result = RiskCalculator.calculateDietPlan(
      weight: weight,
      height: height,
      age: age,
      gender: _gender,
      activity: _activity,
      goal: _goal,
      dietType: _dietType,
    );

    if (!mounted) return;

    setState(() {
      _analysisResult = result;
    });

    if (saveToDb) {
      String dbData = 'W:$weight, H:$height, A:$age, G:$_gender, ACT:$_activity, GOAL:$_goal, TYPE:$_dietType';
      await _repository.saveAnalysis({
        'UserID': 1,
        'Modul': 'diet',
        'ModulName': 'Beslenme Programı',
        'RiskSkoru': result['score'],
        'SonucDurumu': result['status'],
        'Tarih': DateTime.now().toString().substring(0, 16),
        'Slug': 'diet',
        'GirdiVerisi': dbData,
        'is_synced': 0
      });
      _loadHistory();

      await SyncService.sendData({
        'UserID': 1,
        'Modul': 'diet',
        'ModulName': 'Beslenme Programı',
        'RiskSkoru': result['score'],
        'SonucDurumu': result['status'],
        'Tarih': DateTime.now().toString().substring(0, 16),
        'Slug': 'diet',
        'GirdiVerisi': dbData
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    bool isDark = Theme.of(context).brightness == Brightness.dark;
    Color textColor = isDark ? Colors.white : const Color(0xFF1E293B);
    Color cardColor = isDark ? const Color(0xFF1E293B) : Colors.white;
    Color borderColor = isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0);
    Color inputBgColor = isDark ? const Color(0xFF334155) : const Color(0xFFF8FAFC);

    return Scaffold(
      appBar: AppBar(
        title: Text('Diyet & Beslenme', style: TextStyle(fontWeight: FontWeight.bold, color: textColor)),
        centerTitle: true,
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: IconThemeData(color: textColor),
        bottom: TabBar(
          controller: _tabController,
          labelColor: Colors.green,
          unselectedLabelColor: Colors.grey,
          indicatorColor: Colors.green,
          tabs: const [
            Tab(text: "Plan Oluştur"),
            Tab(text: "Geçmişim"),
          ],
        ),
      ),
      drawer: const AppDrawer(),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildNewPlanView(isDark, cardColor, textColor, borderColor, inputBgColor),
          _buildHistoryView(isDark, cardColor, textColor, borderColor),
        ],
      ),
    );
  }

  Widget _buildNewPlanView(bool isDark, Color cardColor, Color textColor, Color borderColor, Color inputBgColor) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20.0),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            margin: const EdgeInsets.only(bottom: 24),
            decoration: BoxDecoration(
              color: Colors.green.withValues(alpha: 0.05),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.green.withValues(alpha: 0.1)),
            ),
            child: Row(
              children: [
                const Icon(Icons.restaurant, color: Colors.green),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    "Kişisel verilerinize ve klinik hedefinize uygun özel 7 günlük beslenme planınızı oluşturun.",
                    style: TextStyle(color: isDark ? Colors.grey.shade300 : const Color(0xFF334155), fontSize: 13),
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: cardColor,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: borderColor),
              boxShadow: [
                BoxShadow(color: Colors.black.withValues(alpha: 0.03), blurRadius: 20, offset: const Offset(0, 10)),
              ],
            ),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: _buildInputField(
                          label: 'Kilo (kg)',
                          icon: Icons.monitor_weight_outlined,
                          controller: _weightController,
                          minVal: 30,
                          maxVal: 300,
                          isDark: isDark,
                          inputBgColor: inputBgColor,
                          borderColor: borderColor,
                          textColor: textColor,
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: _buildInputField(
                          label: 'Boy (cm)',
                          icon: Icons.height,
                          controller: _heightController,
                          minVal: 50,
                          maxVal: 250,
                          isDark: isDark,
                          inputBgColor: inputBgColor,
                          borderColor: borderColor,
                          textColor: textColor,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      Expanded(
                        child: _buildInputField(
                          label: 'Yaş',
                          icon: Icons.cake,
                          controller: _ageController,
                          minVal: 10,
                          maxVal: 100,
                          isDark: isDark,
                          inputBgColor: inputBgColor,
                          borderColor: borderColor,
                          textColor: textColor,
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: _buildDropdownField<String>(
                          label: 'Cinsiyet',
                          icon: Icons.person,
                          value: _gender,
                          items: [
                            DropdownMenuItem(value: 'Male', child: Text('Erkek', style: TextStyle(color: textColor, fontSize: 13))),
                            DropdownMenuItem(value: 'Female', child: Text('Kadın', style: TextStyle(color: textColor, fontSize: 13))),
                          ],
                          onChanged: (val) {
                            if (val != null) setState(() => _gender = val);
                          },
                          isDark: isDark,
                          inputBgColor: inputBgColor,
                          borderColor: borderColor,
                          textColor: textColor,
                          cardColor: cardColor,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  _buildDropdownField<String>(
                    label: 'Aktivite Düzeyi',
                    icon: Icons.directions_run,
                    value: _activity,
                    items: [
                      DropdownMenuItem(value: 'low', child: Text('Sedanter (Haftada <3 gün)', style: TextStyle(color: textColor, fontSize: 13))),
                      DropdownMenuItem(value: 'medium', child: Text('Aktif (Haftada 3-5 gün)', style: TextStyle(color: textColor, fontSize: 13))),
                      DropdownMenuItem(value: 'high', child: Text('Çok Aktif (Haftada >5 gün)', style: TextStyle(color: textColor, fontSize: 13))),
                    ],
                    onChanged: (val) {
                      if (val != null) setState(() => _activity = val);
                    },
                    isDark: isDark,
                    inputBgColor: inputBgColor,
                    borderColor: borderColor,
                    textColor: textColor,
                    cardColor: cardColor,
                  ),
                  const SizedBox(height: 20),
                  _buildDropdownField<String>(
                    label: 'Hedefiniz',
                    icon: Icons.flag,
                    value: _goal,
                    items: [
                      DropdownMenuItem(value: 'lose', child: Text('Kilo Vermek 📉', style: TextStyle(color: textColor, fontSize: 13))),
                      DropdownMenuItem(value: 'maintain', child: Text('Formu Korumak ⚖️', style: TextStyle(color: textColor, fontSize: 13))),
                      DropdownMenuItem(value: 'gain', child: Text('Kilo Almak 💪', style: TextStyle(color: textColor, fontSize: 13))),
                    ],
                    onChanged: (val) {
                      if (val != null) setState(() => _goal = val);
                    },
                    isDark: isDark,
                    inputBgColor: inputBgColor,
                    borderColor: borderColor,
                    textColor: textColor,
                    cardColor: cardColor,
                  ),
                  const SizedBox(height: 20),
                  _buildDropdownField<String>(
                    label: 'Diyet Modeli (Tıbbi)',
                    icon: Icons.restaurant_menu,
                    value: _dietType,
                    items: [
                      DropdownMenuItem(value: 'mediterranean', child: Text('Akdeniz Diyeti (Kalp Dostu)', style: TextStyle(color: textColor, fontSize: 13))),
                      DropdownMenuItem(value: 'dash', child: Text('DASH Diyeti (Tansiyon)', style: TextStyle(color: textColor, fontSize: 13))),
                      DropdownMenuItem(value: 'dairy', child: Text('Süt/Protein Ağırlıklı', style: TextStyle(color: textColor, fontSize: 13))),
                    ],
                    onChanged: (val) {
                      if (val != null) setState(() => _dietType = val);
                    },
                    isDark: isDark,
                    inputBgColor: inputBgColor,
                    borderColor: borderColor,
                    textColor: textColor,
                    cardColor: cardColor,
                  ),
                  const SizedBox(height: 32),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.green.shade600,
                      padding: const EdgeInsets.symmetric(vertical: 18),
                      elevation: 0,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                    onPressed: () {
                      if (_formKey.currentState!.validate()) {
                        _calculateDietPlan(saveToDb: true);
                      }
                    },
                    child: const Text(
                      'PLAN OLUŞTUR',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white, letterSpacing: 0.5),
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (_analysisResult != null) _buildResultSection(isDark, cardColor, textColor, borderColor, inputBgColor),
        ],
      ),
    );
  }

  Widget _buildResultSection(bool isDark, Color cardColor, Color textColor, Color borderColor, Color inputBgColor) {
    final score = _analysisResult!['score'] as int;
    final status = _analysisResult!['status'] as String;
    final explanation = _analysisResult!['explanation'] as String;
    final weeklyPlan = _analysisResult!['weekly_plan'] as Map<String, Map<String, String>>;

    return Container(
      margin: const EdgeInsets.only(top: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Colors.green.shade600,
              borderRadius: BorderRadius.circular(24),
              boxShadow: [
                BoxShadow(
                  color: Colors.green.withValues(alpha: 0.3),
                  blurRadius: 20,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text("Günlük Kalori Hedefi", style: TextStyle(color: Colors.white70, fontSize: 12, fontWeight: FontWeight.bold, letterSpacing: 1.5)),
                    const SizedBox(height: 8),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text("$score", style: const TextStyle(color: Colors.white, fontSize: 40, fontWeight: FontWeight.w900)),
                        const Padding(
                          padding: EdgeInsets.only(bottom: 6, left: 4),
                          child: Text("kcal", style: TextStyle(color: Colors.white70, fontSize: 16, fontWeight: FontWeight.bold)),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.2), borderRadius: BorderRadius.circular(8)),
                      child: Text("$status Modu Aktif", style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold)),
                    ),
                  ],
                ),
                Icon(Icons.local_fire_department, color: Colors.white.withValues(alpha: 0.2), size: 70),
              ],
            ),
          ),
          const SizedBox(height: 20),
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: cardColor,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: borderColor),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.medical_information, color: Colors.green, size: 20),
                    const SizedBox(width: 8),
                    Text("Diyetisyen Notu", style: TextStyle(fontWeight: FontWeight.bold, color: textColor)),
                  ],
                ),
                const SizedBox(height: 12),
                Text(explanation, style: TextStyle(fontSize: 14, color: isDark ? Colors.grey.shade400 : const Color(0xFF475569), height: 1.5)),
              ],
            ),
          ),
          const SizedBox(height: 24),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text("📅 Haftalık Beslenme Programı", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: textColor)),
              Row(
                children: [
                  IconButton(
                    onPressed: () {
                      _pageController.previousPage(duration: const Duration(milliseconds: 300), curve: Curves.easeInOut);
                    },
                    icon: const Icon(Icons.arrow_back_ios, size: 16),
                    color: textColor,
                  ),
                  IconButton(
                    onPressed: () {
                      _pageController.nextPage(duration: const Duration(milliseconds: 300), curve: Curves.easeInOut);
                    },
                    icon: const Icon(Icons.arrow_forward_ios, size: 16),
                    color: textColor,
                  ),
                ],
              )
            ],
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: 380,
            child: PageView.builder(
              controller: _pageController,
              itemCount: weeklyPlan.keys.length,
              itemBuilder: (context, index) {
                String day = weeklyPlan.keys.elementAt(index);
                Map<String, String> meals = weeklyPlan[day]!;
                return Container(
                  margin: const EdgeInsets.symmetric(horizontal: 4),
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: cardColor,
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: borderColor),
                    boxShadow: [
                      BoxShadow(color: Colors.black.withValues(alpha: 0.02), blurRadius: 10, offset: const Offset(0, 4)),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(day, style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: isDark ? Colors.green.shade400 : Colors.green.shade700)),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(color: Colors.green.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(8)),
                            child: Text("Gün ${index + 1}", style: TextStyle(color: isDark ? Colors.green.shade400 : Colors.green.shade700, fontSize: 12, fontWeight: FontWeight.bold)),
                          ),
                        ],
                      ),
                      Padding(padding: const EdgeInsets.symmetric(vertical: 12), child: Divider(color: borderColor)),
                      _buildMealItem("Kahvaltı", meals['kahvalti']!, Icons.wb_sunny, Colors.amber, textColor),
                      const SizedBox(height: 12),
                      _buildMealItem("Öğle", meals['ogle']!, Icons.wb_cloudy, Colors.orange, textColor),
                      const SizedBox(height: 12),
                      _buildMealItem("Akşam", meals['aksam']!, Icons.nights_stay, Colors.indigo, textColor),
                      const SizedBox(height: 16),
                      Container(
                        padding: const EdgeInsets.all(12),
                        width: double.infinity,
                        decoration: BoxDecoration(color: inputBgColor, borderRadius: BorderRadius.circular(12), border: Border.all(color: borderColor)),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                const Icon(Icons.apple, color: Colors.red, size: 14),
                                const SizedBox(width: 4),
                                Text("ARA ÖĞÜN", style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: isDark ? Colors.grey.shade400 : Colors.grey)),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(meals['ara']!, style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: textColor)),
                          ],
                        ),
                      )
                    ],
                  ),
                );
              },
            ),
          )
        ],
      ),
    );
  }

  Widget _buildHistoryView(bool isDark, Color cardColor, Color textColor, Color borderColor) {
    if (_dietHistory.isEmpty) {
      return Center(
        child: Text("Henüz kayıtlı bir diyet planınız bulunmuyor.", style: TextStyle(color: isDark ? Colors.grey.shade400 : Colors.grey)),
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
                    value: _sortBy,
                    underline: const SizedBox(),
                    dropdownColor: cardColor,
                    style: const TextStyle(color: Colors.green, fontWeight: FontWeight.bold),
                    items: const [
                      DropdownMenuItem(value: 'date_desc', child: Text("Yeniden Eskiye")),
                      DropdownMenuItem(value: 'date_asc', child: Text("Eskiden Yeniye")),
                      DropdownMenuItem(value: 'cal_asc', child: Text("Düşük Kalori")),
                      DropdownMenuItem(value: 'cal_desc', child: Text("Yüksek Kalori")),
                    ],
                    onChanged: (val) {
                      if (val != null) {
                        setState(() {
                          _sortBy = val;
                          _sortHistory();
                        });
                      }
                    },
                  ),
                  if (_dietHistory.isNotEmpty)
                    IconButton(
                      icon: const Icon(Icons.delete_sweep, color: Colors.red),
                      onPressed: _showClearAllDialog,
                    ),
                ],
              )
            ],
          ),
        ),
        Expanded(
          child: Theme(
            data: ThemeData(canvasColor: Colors.transparent),
            child: ReorderableListView.builder(
              itemCount: _dietHistory.length,
              onReorder: _onReorderBookmarks,
              itemBuilder: (context, index) {
                final item = _dietHistory[index];
                final bool isBookmarked = _bookmarkedIds.contains(item['ID']);

                return Container(
                  key: ValueKey(item['ID']),
                  margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  decoration: BoxDecoration(
                    color: isBookmarked ? Colors.amber.withValues(alpha: 0.1) : cardColor,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: isBookmarked ? Colors.amber.withValues(alpha: 0.5) : borderColor),
                  ),
                  child: ListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    leading: IconButton(
                      icon: Icon(
                        isBookmarked ? Icons.star : Icons.star_border,
                        color: isBookmarked ? Colors.amber : Colors.grey,
                      ),
                      onPressed: () => _toggleBookmark(item['ID']),
                    ),
                    title: Text(item['Tarih'], style: TextStyle(fontWeight: FontWeight.bold, color: textColor)),
                    subtitle: Text("${item['SonucDurumu']} - ${item['RiskSkoru']} kcal", style: TextStyle(color: isDark ? Colors.grey.shade400 : Colors.grey)),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          icon: const Icon(Icons.delete_outline, color: Colors.red),
                          onPressed: () => _showDeleteDialog(item['ID']),
                        ),
                        if (isBookmarked) const Icon(Icons.drag_handle, color: Colors.grey),
                      ],
                    ),
                    onTap: () {
                      _applyHistory(item);
                    },
                  ),
                );
              },
            ),
          ),
        )
      ],
    );
  }

  Widget _buildMealItem(String title, String desc, IconData icon, Color color, Color textColor) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, color: color, size: 14),
            const SizedBox(width: 6),
            Text(title.toUpperCase(), style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.grey)),
          ],
        ),
        const SizedBox(height: 4),
        Text(desc, style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: textColor)),
      ],
    );
  }

  Widget _buildInputField({
    required String label,
    required IconData icon,
    required TextEditingController controller,
    required double minVal,
    required double maxVal,
    required bool isDark,
    required Color inputBgColor,
    required Color borderColor,
    required Color textColor,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 8),
          child: Text(label.toUpperCase(), style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: isDark ? Colors.grey.shade400 : Colors.grey)),
        ),
        TextFormField(
          controller: controller,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          style: TextStyle(color: textColor),
          decoration: InputDecoration(
            prefixIcon: Icon(icon, color: Colors.green.withValues(alpha: 0.6)),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: borderColor)),
            enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: borderColor)),
            focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: Colors.green.shade600, width: 2)),
            filled: true,
            fillColor: inputBgColor,
          ),
          validator: (value) {
            if (value == null || value.isEmpty) {
              return 'Boş olamaz';
            }
            final number = double.tryParse(value.replaceAll(',', '.'));
            if (number == null) {
              return 'Geçersiz';
            }
            if (number < minVal || number > maxVal) {
              return 'Hata';
            }
            return null;
          },
        ),
      ],
    );
  }

  Widget _buildDropdownField<T>({
    required String label,
    required IconData icon,
    required T value,
    required List<DropdownMenuItem<T>> items,
    required ValueChanged<T?> onChanged,
    required bool isDark,
    required Color inputBgColor,
    required Color borderColor,
    required Color textColor,
    required Color cardColor,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 8),
          child: Text(label.toUpperCase(), style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: isDark ? Colors.grey.shade400 : Colors.grey)),
        ),
        DropdownButtonFormField<T>(
          initialValue: value,
          items: items,
          onChanged: onChanged,
          isExpanded: true,
          dropdownColor: cardColor,
          style: TextStyle(color: textColor),
          decoration: InputDecoration(
            prefixIcon: Icon(icon, color: Colors.green.withValues(alpha: 0.6)),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: borderColor)),
            enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: borderColor)),
            focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: Colors.green.shade600, width: 2)),
            filled: true,
            fillColor: inputBgColor,
          ),
        ),
      ],
    );
  }
}