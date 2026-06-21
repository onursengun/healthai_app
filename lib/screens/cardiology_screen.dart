import 'package:flutter/material.dart';
import '../main.dart';
import '../services/sync_service.dart';
import '../domain/risk_calculator.dart';
import '../data/history_repository.dart';
import '../data/history_dao.dart';

class CardiologyScreen extends StatefulWidget {
  const CardiologyScreen({super.key});

  @override
  State<CardiologyScreen> createState() => _CardiologyScreenState();
}

class _CardiologyScreenState extends State<CardiologyScreen> {
  final _formKey = GlobalKey<FormState>();
  final _weightController = TextEditingController();
  final _heightController = TextEditingController();
  final _ageController = TextEditingController();
  final _bpController = TextEditingController();
  final _cholController = TextEditingController();

  String _sex = 'Male';
  int _smoker = 0;
  int _alcohol = 0;
  int _stroke = 0;

  Map<String, dynamic>? _analysisResult;
  late final HistoryRepository _repository;

  @override
  void initState() {
    super.initState();
    _repository = HistoryRepository(HistoryDao());
  }

  @override
  void dispose() {
    _weightController.dispose();
    _heightController.dispose();
    _ageController.dispose();
    _bpController.dispose();
    _cholController.dispose();
    super.dispose();
  }

  void _calculateRisk() async {
    FocusManager.instance.primaryFocus?.unfocus();

    final weight = double.tryParse(_weightController.text.replaceAll(',', '.')) ?? 0;
    final height = double.tryParse(_heightController.text.replaceAll(',', '.')) ?? 0;
    final age = double.tryParse(_ageController.text) ?? 0;
    final bp = double.tryParse(_bpController.text.replaceAll(',', '.')) ?? 0;
    final chol = double.tryParse(_cholController.text.replaceAll(',', '.')) ?? 0;

    if (weight <= 0 || height <= 0 || age <= 0 || bp <= 0 || chol <= 0) {
      return;
    }

    final result = RiskCalculator.calculateCardiologyRisk(
      weight: weight,
      height: height,
      age: age,
      bp: bp,
      chol: chol,
      smoker: _smoker,
      stroke: _stroke,
      alcohol: _alcohol,
    );

    if (!mounted) {
      return;
    }

    setState(() {
      _analysisResult = result;
    });

    final bmi = result['bmi'] as double;
    String dbData = 'BMI:${bmi.toStringAsFixed(1)}, W:$weight, H:$height, A:${age.toInt()}, S:$_sex, SM:$_smoker, ALC:$_alcohol, ST:$_stroke, BP:$bp, CHOL:$chol';

    await _repository.saveAnalysis({
      'UserID': 1,
      'Modul': 'cardiology',
      'ModulName': 'Kardiyoloji Analizi',
      'RiskSkoru': result['score'],
      'SonucDurumu': result['status'],
      'Tarih': DateTime.now().toString().substring(0, 16),
      'Slug': 'cardiology',
      'GirdiVerisi': dbData,
      'is_synced': 0
    });

    await SyncService.sendData({
      'UserID': 1,
      'Modul': 'cardiology',
      'ModulName': 'Kardiyoloji Analizi',
      'RiskSkoru': result['score'],
      'SonucDurumu': result['status'],
      'Tarih': DateTime.now().toString().substring(0, 16),
      'Slug': 'cardiology',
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
                Text(refText, style: const TextStyle(fontSize: 10, color: Color(0xFFE11D48), fontWeight: FontWeight.w500)),
              ],
            ],
          ),
        ),
        TextFormField(
          controller: controller,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          style: TextStyle(color: textColor),
          decoration: InputDecoration(
            prefixIcon: Icon(icon, color: const Color(0xFFE11D48).withValues(alpha: 0.6)),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: borderColor)),
            enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: borderColor)),
            focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: Color(0xFFE11D48), width: 2)),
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
              return 'Hatalı aralık';
            }
            return null;
          },
        ),
      ],
    );
  }

  Widget _buildDropdownField({
    required String label,
    required String refText,
    required IconData icon,
    required dynamic value,
    required List<DropdownMenuItem<dynamic>> items,
    required ValueChanged<dynamic> onChanged,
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
                Text(refText, style: const TextStyle(fontSize: 10, color: Color(0xFFE11D48), fontWeight: FontWeight.w500)),
              ],
            ],
          ),
        ),
        DropdownButtonFormField<dynamic>(
          initialValue: value,
          items: items,
          onChanged: onChanged,
          isExpanded: true,
          dropdownColor: cardColor,
          style: TextStyle(color: textColor),
          decoration: InputDecoration(
            prefixIcon: Icon(icon, color: const Color(0xFFE11D48).withValues(alpha: 0.6)),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: borderColor)),
            enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: borderColor)),
            focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: Color(0xFFE11D48), width: 2)),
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
        title: Text('Kardiyoloji Analizi', style: TextStyle(fontWeight: FontWeight.bold, color: textColor)),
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
                color: const Color(0xFFE11D48).withValues(alpha: 0.05),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFE11D48).withValues(alpha: 0.1)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.monitor_heart, color: Color(0xFFE11D48)),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      "Kardiyovasküler sisteminizi ve kalp krizi risk faktörlerinizi analiz etmek için tahlil sonuçlarınızı giriniz.",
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
                            label: 'Kilo (kg)',
                            refText: '',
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
                            refText: '',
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
                            refText: '',
                            icon: Icons.cake,
                            controller: _ageController,
                            minVal: 1,
                            maxVal: 120,
                            isDark: isDark,
                            inputBgColor: inputBgColor,
                            borderColor: borderColor,
                            textColor: textColor,
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: _buildDropdownField(
                            label: 'Cinsiyet',
                            refText: '',
                            icon: Icons.person,
                            value: _sex,
                            items: [
                              DropdownMenuItem(value: 'Male', child: Text('Erkek', style: TextStyle(color: textColor, fontSize: 13))),
                              DropdownMenuItem(value: 'Female', child: Text('Kadın', style: TextStyle(color: textColor, fontSize: 13))),
                            ],
                            onChanged: (val) {
                              if (val != null) {
                                setState(() => _sex = val.toString());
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
                            label: 'Sistolik Tansiyon',
                            refText: '(< 120)',
                            icon: Icons.monitor_heart,
                            controller: _bpController,
                            minVal: 70,
                            maxVal: 250,
                            isDark: isDark,
                            inputBgColor: inputBgColor,
                            borderColor: borderColor,
                            textColor: textColor,
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: _buildInputField(
                            label: 'Total Kolesterol',
                            refText: '(< 200)',
                            icon: Icons.bloodtype,
                            controller: _cholController,
                            minVal: 50,
                            maxVal: 500,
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
                          child: _buildDropdownField(
                            label: 'Sigara',
                            refText: '',
                            icon: Icons.smoking_rooms,
                            value: _smoker,
                            items: [
                              DropdownMenuItem(value: 0, child: Text('Hayır', style: TextStyle(color: textColor, fontSize: 13))),
                              DropdownMenuItem(value: 1, child: Text('Evet', style: TextStyle(color: textColor, fontSize: 13))),
                            ],
                            onChanged: (val) {
                              if (val != null) {
                                setState(() => _smoker = val as int);
                              }
                            },
                            isDark: isDark,
                            inputBgColor: inputBgColor,
                            borderColor: borderColor,
                            textColor: textColor,
                            cardColor: cardColor,
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: _buildDropdownField(
                            label: 'Alkol Tüketimi',
                            refText: '',
                            icon: Icons.local_bar,
                            value: _alcohol,
                            items: [
                              DropdownMenuItem(value: 0, child: Text('Hiç İçmem', style: TextStyle(color: textColor, fontSize: 13))),
                              DropdownMenuItem(value: 1, child: Text('Ayda 1-2 Defa', style: TextStyle(color: textColor, fontSize: 13))),
                              DropdownMenuItem(value: 2, child: Text('Haftada 1-2 Defa', style: TextStyle(color: textColor, fontSize: 13))),
                              DropdownMenuItem(value: 3, child: Text('Her Gün', style: TextStyle(color: textColor, fontSize: 13))),
                            ],
                            onChanged: (val) {
                              if (val != null) {
                                setState(() => _alcohol = val as int);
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
                    _buildDropdownField(
                      label: 'İnme Geçmişi',
                      refText: '',
                      icon: Icons.medical_services,
                      value: _stroke,
                      items: [
                        DropdownMenuItem(value: 0, child: Text('Yok', style: TextStyle(color: textColor, fontSize: 13))),
                        DropdownMenuItem(value: 1, child: Text('Var', style: TextStyle(color: textColor, fontSize: 13))),
                      ],
                      onChanged: (val) {
                        if (val != null) {
                          setState(() => _stroke = val as int);
                        }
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
                        backgroundColor: const Color(0xFFE11D48),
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