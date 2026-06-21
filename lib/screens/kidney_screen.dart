import 'package:flutter/material.dart';
import '../main.dart';
import '../services/ai_service.dart';
import '../services/sync_service.dart';
import '../domain/risk_calculator.dart';
import '../data/history_repository.dart';
import '../data/history_dao.dart';

class KidneyScreen extends StatefulWidget {
  const KidneyScreen({super.key});

  @override
  State<KidneyScreen> createState() => _KidneyScreenState();
}

class _KidneyScreenState extends State<KidneyScreen> {
  final _formKey = GlobalKey<FormState>();
  final _ageController = TextEditingController();
  final _gfrController = TextEditingController();
  final _acrController = TextEditingController();
  final _scController = TextEditingController();
  final _buController = TextEditingController();
  final _uaController = TextEditingController();

  String _gender = 'Erkek';
  int _proteinuria = 0;

  Map<String, dynamic>? _analysisResult;
  late final HistoryRepository _repository;

  @override
  void initState() {
    super.initState();
    _repository = HistoryRepository(HistoryDao());
  }

  @override
  void dispose() {
    _ageController.dispose();
    _gfrController.dispose();
    _acrController.dispose();
    _scController.dispose();
    _buController.dispose();
    _uaController.dispose();
    super.dispose();
  }

  void _calculateRisk() async {
    FocusManager.instance.primaryFocus?.unfocus();

    final age = double.tryParse(_ageController.text) ?? 0;
    final gfr = double.tryParse(_gfrController.text.replaceAll(',', '.')) ?? 0;
    final sc = double.tryParse(_scController.text.replaceAll(',', '.')) ?? 0;

    if (age <= 0 || gfr <= 0 || sc <= 0) {
      return;
    }

    final acrInput = _acrController.text.trim();
    final buInput = _buController.text.trim();
    final uaInput = _uaController.text.trim();

    final acr = acrInput.isEmpty ? 5.0 : (double.tryParse(acrInput.replaceAll(',', '.')) ?? 5.0);
    final bu = buInput.isEmpty ? 14.0 : (double.tryParse(buInput.replaceAll(',', '.')) ?? 14.0);
    final ua = uaInput.isEmpty ? 4.5 : (double.tryParse(uaInput.replaceAll(',', '.')) ?? 4.5);

    List<double> inputData = [
      age,
      80.0,
      1.020,
      _proteinuria.toDouble(),
      0.0,
      0.0,
      0.0,
      0.0,
      0.0,
      120.0,
      bu,
      sc,
      140.0,
      4.5,
      14.0,
      40.0,
      8000.0,
      4.5,
      0.0,
      0.0,
      0.0,
      1.0,
      0.0,
      0.0
    ];

    double aiPrediction = await AiService.predict('bobrek', inputData);
    double aiRawScore = aiPrediction * 100;
    double aiScore = (aiRawScore - 20) * 1.25;

    if (aiScore < 0) {
      aiScore = 0;
    }
    aiScore = aiScore.clamp(0, 100).toDouble();

    final result = RiskCalculator.calculateKidneyRisk(
      age: age,
      gfr: gfr,
      sc: sc,
      acr: acr,
      bu: bu,
      ua: ua,
      proteinuria: _proteinuria,
      gender: _gender,
      aiScore: aiScore,
    );

    if (!mounted) {
      return;
    }

    setState(() {
      _analysisResult = result;
    });

    String dbData = 'Yas:${age.toInt()}, Cinsiyet:$_gender, GFR:$gfr, ACR:$acr, SC:$sc, BU:$bu, UA:$ua, PROT:$_proteinuria';

    await _repository.saveAnalysis({
      'UserID': 1,
      'Modul': 'kidney',
      'ModulName': 'Böbrek Analizi',
      'RiskSkoru': result['score'],
      'SonucDurumu': result['status'],
      'Tarih': DateTime.now().toString().substring(0, 16),
      'Slug': 'kidney',
      'GirdiVerisi': dbData,
      'is_synced': 0
    });

    await SyncService.sendData({
      'UserID': 1,
      'Modul': 'kidney',
      'ModulName': 'Böbrek Analizi',
      'RiskSkoru': result['score'],
      'SonucDurumu': result['status'],
      'Tarih': DateTime.now().toString().substring(0, 16),
      'Slug': 'kidney',
      'GirdiVerisi': dbData
    });
  }

  Widget _buildResultCard(bool isDark, Color cardColor, Color textColor, Color borderColor) {
    final score = _analysisResult!['score'] as int;
    final status = _analysisResult!['status'] as String;
    final riskTitle = _analysisResult!['riskTitle'] as String;
    final explanation = _analysisResult!['explanation'] as String;
    final findings = _analysisResult!['findings'] as List<String>;

    Color statusColor = Colors.green;
    if (score >= 60) {
      statusColor = Colors.red;
    } else if (score >= 30) {
      statusColor = Colors.orange;
    }

    return Container(
      margin: const EdgeInsets.only(top: 24),
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: statusColor.withValues(alpha: 0.3), width: 2),
        boxShadow: [
          BoxShadow(
            color: statusColor.withValues(alpha: 0.1),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                "AI Analiz Sonucu",
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: textColor),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  status,
                  style: TextStyle(color: statusColor, fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: statusColor.withValues(alpha: 0.05),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: statusColor.withValues(alpha: 0.1)),
            ),
            child: Row(
              children: [
                Icon(Icons.info_outline, color: statusColor, size: 20),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    riskTitle,
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: textColor),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          Center(
            child: Stack(
              alignment: Alignment.center,
              children: [
                SizedBox(
                  width: 100,
                  height: 100,
                  child: CircularProgressIndicator(
                    value: score / 100,
                    strokeWidth: 8,
                    backgroundColor: isDark ? const Color(0xFF334155) : Colors.grey.shade200,
                    color: statusColor,
                  ),
                ),
                Text(
                  "%$score",
                  style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: statusColor),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          Text(
            explanation,
            style: TextStyle(fontSize: 13, color: isDark ? Colors.grey.shade400 : const Color(0xFF475569), height: 1.5),
          ),
          if (findings.isNotEmpty) ...[
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 16),
              child: Divider(color: borderColor),
            ),
            Text(
              "Tıbbi Tespitler (Neden Yüksek Çıktı?):",
              style: TextStyle(fontWeight: FontWeight.bold, color: textColor, fontSize: 13),
            ),
            const SizedBox(height: 12),
            ...findings.map((f) => Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Icon(Icons.circle, size: 10, color: statusColor),
                  ),
                  const SizedBox(width: 8),
                  Expanded(child: Text(f, style: TextStyle(fontSize: 13, color: isDark ? Colors.grey.shade300 : const Color(0xFF334155)))),
                ],
              ),
            )),
          ],
        ],
      ),
    );
  }

  Widget _buildInputField({
    required String label,
    required String refText,
    required IconData icon,
    required TextEditingController controller,
    required double minVal,
    required double maxVal,
    required bool isDark,
    required Color inputBgColor,
    required Color borderColor,
    required Color textColor,
    bool isRequired = true,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 8),
          child: Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                label.toUpperCase(),
                style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: isDark ? Colors.grey.shade400 : Colors.grey),
              ),
              if (refText.isNotEmpty) ...[
                const SizedBox(width: 4),
                Text(refText, style: TextStyle(fontSize: 10, color: Colors.purple.shade700, fontWeight: FontWeight.w500)),
              ],
            ],
          ),
        ),
        TextFormField(
          controller: controller,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          style: TextStyle(color: textColor),
          decoration: InputDecoration(
            prefixIcon: Icon(icon, color: Colors.purple.withValues(alpha: 0.6)),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: borderColor)),
            enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: borderColor)),
            focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: Colors.purple.shade600, width: 2)),
            filled: true,
            fillColor: inputBgColor,
          ),
          validator: (value) {
            if (isRequired && (value == null || value.isEmpty)) {
              return 'Boş olamaz';
            }
            if (value != null && value.isNotEmpty) {
              final number = double.tryParse(value.replaceAll(',', '.'));
              if (number == null) {
                return 'Geçersiz';
              }
              if (number < minVal || number > maxVal) {
                return 'Hatalı aralık';
              }
            }
            return null;
          },
        ),
      ],
    );
  }

  Widget _buildDropdownField<T>({
    required String label,
    required String refText,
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
          child: Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                label.toUpperCase(),
                style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: isDark ? Colors.grey.shade400 : Colors.grey),
              ),
              if (refText.isNotEmpty) ...[
                const SizedBox(width: 4),
                Text(refText, style: TextStyle(fontSize: 10, color: Colors.purple.shade700, fontWeight: FontWeight.w500)),
              ],
            ],
          ),
        ),
        DropdownButtonFormField<T>(
          initialValue: value,
          items: items,
          onChanged: onChanged,
          isExpanded: true,
          dropdownColor: cardColor,
          style: TextStyle(color: textColor),
          decoration: InputDecoration(
            prefixIcon: Icon(icon, color: Colors.purple.withValues(alpha: 0.6)),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: borderColor)),
            enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: borderColor)),
            focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: Colors.purple.shade600, width: 2)),
            filled: true,
            fillColor: inputBgColor,
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    bool isDark = Theme.of(context).brightness == Brightness.dark;
    Color cardColor = isDark ? const Color(0xFF1E293B) : Colors.white;
    Color inputBgColor = isDark ? const Color(0xFF334155) : const Color(0xFFF8FAFC);
    Color textColor = isDark ? Colors.white : const Color(0xFF1E293B);
    Color borderColor = isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0);

    return Scaffold(
      appBar: AppBar(
        title: Text('Böbrek Analizi', style: TextStyle(fontWeight: FontWeight.bold, color: textColor)),
        centerTitle: true,
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: IconThemeData(color: textColor),
      ),
      drawer: const AppDrawer(),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              margin: const EdgeInsets.only(bottom: 24),
              decoration: BoxDecoration(
                color: Colors.purple.withValues(alpha: 0.05),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.purple.withValues(alpha: 0.1)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.filter_alt, color: Colors.purple),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      "KFRE (Böbrek Yetmezliği Risk Denklemi) ve süzme değerlerinizi analiz etmek için tahlil sonuçlarınızı giriniz.",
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
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.03),
                    blurRadius: 20,
                    offset: const Offset(0, 10),
                  ),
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
                            label: 'Yaş',
                            refText: '',
                            icon: Icons.cake,
                            controller: _ageController,
                            minVal: 18,
                            maxVal: 120,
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
                            refText: '',
                            icon: Icons.person,
                            value: _gender,
                            items: [
                              DropdownMenuItem(value: 'Erkek', child: Text('Erkek', style: TextStyle(color: textColor))),
                              DropdownMenuItem(value: 'Kadın', child: Text('Kadın', style: TextStyle(color: textColor))),
                            ],
                            onChanged: (val) {
                              if (val != null) {
                                setState(() {
                                  _gender = val;
                                });
                              }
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
                    Row(
                      children: [
                        Expanded(
                          child: _buildInputField(
                            label: 'GFR Değeri',
                            refText: '(> 90)',
                            icon: Icons.speed,
                            controller: _gfrController,
                            minVal: 1,
                            maxVal: 200,
                            isDark: isDark,
                            inputBgColor: inputBgColor,
                            borderColor: borderColor,
                            textColor: textColor,
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: _buildInputField(
                            label: 'ACR (Oran)',
                            refText: '(< 30 mg/g)',
                            icon: Icons.water_drop,
                            controller: _acrController,
                            minVal: 0,
                            maxVal: 5000,
                            isDark: isDark,
                            inputBgColor: inputBgColor,
                            borderColor: borderColor,
                            textColor: textColor,
                            isRequired: false,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    Row(
                      children: [
                        Expanded(
                          child: _buildInputField(
                            label: 'Kreatinin',
                            refText: '(0.6 - 1.2)',
                            icon: Icons.science_outlined,
                            controller: _scController,
                            minVal: 0,
                            maxVal: 20,
                            isDark: isDark,
                            inputBgColor: inputBgColor,
                            borderColor: borderColor,
                            textColor: textColor,
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: _buildInputField(
                            label: 'Kan Üresi',
                            refText: '(10 - 50)',
                            icon: Icons.opacity,
                            controller: _buController,
                            minVal: 0,
                            maxVal: 300,
                            isDark: isDark,
                            inputBgColor: inputBgColor,
                            borderColor: borderColor,
                            textColor: textColor,
                            isRequired: false,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    Row(
                      children: [
                        Expanded(
                          child: _buildInputField(
                            label: 'Ürik Asit',
                            refText: '(< 7.0)',
                            icon: Icons.bloodtype,
                            controller: _uaController,
                            minVal: 0,
                            maxVal: 20,
                            isDark: isDark,
                            inputBgColor: inputBgColor,
                            borderColor: borderColor,
                            textColor: textColor,
                            isRequired: false,
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: _buildDropdownField<int>(
                            label: 'Proteinüri',
                            refText: '(Kaçak)',
                            icon: Icons.biotech,
                            value: _proteinuria,
                            items: [
                              DropdownMenuItem(value: 0, child: Text('Negatif (0)', style: TextStyle(color: textColor, fontSize: 13))),
                              DropdownMenuItem(value: 1, child: Text('1+ Pozitif', style: TextStyle(color: textColor, fontSize: 13))),
                              DropdownMenuItem(value: 2, child: Text('2+ Pozitif', style: TextStyle(color: textColor, fontSize: 13))),
                              DropdownMenuItem(value: 3, child: Text('3+ Pozitif', style: TextStyle(color: textColor, fontSize: 13))),
                            ],
                            onChanged: (val) {
                              if (val != null) {
                                setState(() {
                                  _proteinuria = val;
                                });
                              }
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
                    const SizedBox(height: 32),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.purple.shade600,
                        padding: const EdgeInsets.symmetric(vertical: 18),
                        elevation: 0,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                      onPressed: () {
                        if (_formKey.currentState!.validate()) {
                          _calculateRisk();
                        }
                      },
                      child: const Text(
                        'AI Analizini Başlat',
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white, letterSpacing: 0.5),
                      ),
                    ),
                    if (_analysisResult != null) _buildResultCard(isDark, cardColor, textColor, borderColor),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}