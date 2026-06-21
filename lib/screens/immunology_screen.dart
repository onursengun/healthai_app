import 'package:flutter/material.dart';
import '../main.dart';
import '../services/ai_service.dart';
import '../services/sync_service.dart';
import '../domain/risk_calculator.dart';
import '../data/history_repository.dart';
import '../data/history_dao.dart';

class ImmunologyScreen extends StatefulWidget {
  const ImmunologyScreen({super.key});

  @override
  State<ImmunologyScreen> createState() => _ImmunologyScreenState();
}

class _ImmunologyScreenState extends State<ImmunologyScreen> {
  final _formKey = GlobalKey<FormState>();
  final _wbcController = TextEditingController();
  final _crpController = TextEditingController();
  final _sedimController = TextEditingController();
  final _lenfController = TextEditingController();

  Map<String, dynamic>? _analysisResult;
  late final HistoryRepository _repository;

  @override
  void initState() {
    super.initState();
    _repository = HistoryRepository(HistoryDao());
  }

  @override
  void dispose() {
    _wbcController.dispose();
    _crpController.dispose();
    _sedimController.dispose();
    _lenfController.dispose();
    super.dispose();
  }

  void _calculateRisk() async {
    FocusManager.instance.primaryFocus?.unfocus();

    final wbc = double.tryParse(_wbcController.text.replaceAll(',', '.')) ?? 0;
    final crp = double.tryParse(_crpController.text.replaceAll(',', '.')) ?? 0;
    final sedim = double.tryParse(_sedimController.text.replaceAll(',', '.')) ?? 0;
    final lenf = double.tryParse(_lenfController.text.replaceAll(',', '.')) ?? 0;

    if (wbc <= 0) {
      return;
    }

    double modelWbc = wbc > 1000 ? wbc / 1000.0 : wbc;

    List<double> inputData = [
      modelWbc,
      37.0
    ];

    double prediction = await AiService.predict('immunology', inputData);
    double aiRawScore = prediction * 100;
    double aiScore = (aiRawScore - 20) * 1.25;

    if (aiScore < 0) {
      aiScore = 0;
    }
    aiScore = aiScore.clamp(0, 100).toDouble();

    final result = RiskCalculator.calculateImmunologyRisk(
      wbc: wbc,
      crp: crp,
      sedim: sedim,
      lenf: lenf,
      aiScore: aiScore,
    );

    if (!mounted) {
      return;
    }

    setState(() {
      _analysisResult = result;
    });

    String dbData = 'WBC: $wbc, CRP: $crp, SEDIM: $sedim, LENF: $lenf';

    await _repository.saveAnalysis({
      'UserID': 1,
      'Modul': 'immunology',
      'ModulName': 'İmmünoloji Analizi',
      'RiskSkoru': result['score'],
      'SonucDurumu': result['status'],
      'Tarih': DateTime.now().toString().substring(0, 16),
      'Slug': 'immunology',
      'GirdiVerisi': dbData,
      'is_synced': 0
    });

    await SyncService.sendData({
      'UserID': 1,
      'Modul': 'immunology',
      'ModulName': 'İmmünoloji Analizi',
      'RiskSkoru': result['score'],
      'SonucDurumu': result['status'],
      'Tarih': DateTime.now().toString().substring(0, 16),
      'Slug': 'immunology',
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
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: isDark ? Colors.grey.shade400 : Colors.grey),
              ),
              if (refText.isNotEmpty) ...[
                const SizedBox(width: 6),
                Text(refText, style: const TextStyle(fontSize: 11, color: Colors.indigo, fontWeight: FontWeight.w500)),
              ],
            ],
          ),
        ),
        TextFormField(
          controller: controller,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          style: TextStyle(color: textColor),
          decoration: InputDecoration(
            prefixIcon: Icon(icon, color: Colors.indigo.withValues(alpha: 0.6)),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: borderColor)),
            enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: borderColor)),
            focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: Colors.indigo, width: 2)),
            filled: true,
            fillColor: inputBgColor,
          ),
          validator: (value) {
            if (value == null || value.isEmpty) {
              return 'Boş bırakılamaz';
            }
            final number = double.tryParse(value.replaceAll(',', '.'));
            if (number == null) {
              return 'Geçerli bir sayı giriniz';
            }
            if (number < minVal || number > maxVal) {
              return 'Değer $minVal ile $maxVal arasında olmalıdır';
            }
            return null;
          },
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
        title: Text('İmmünoloji Analizi', style: TextStyle(fontWeight: FontWeight.bold, color: textColor)),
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
                color: Colors.red.withValues(alpha: 0.05),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.red.withValues(alpha: 0.1)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.coronavirus, color: Colors.red),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      "Sistemik inflamasyon ve bağışıklık sistemi durumunuzu analiz etmek için tahlil sonuçlarınızı giriniz.",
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
                    _buildInputField(
                      label: 'WBC (Lökosit Sayısı)',
                      refText: '(4.000 - 11.000)',
                      icon: Icons.biotech,
                      controller: _wbcController,
                      minVal: 0,
                      maxVal: 100000,
                      isDark: isDark,
                      inputBgColor: inputBgColor,
                      borderColor: borderColor,
                      textColor: textColor,
                    ),
                    const SizedBox(height: 20),
                    _buildInputField(
                      label: 'CRP (C-Reaktif Protein)',
                      refText: '(< 5 mg/L)',
                      icon: Icons.coronavirus_outlined,
                      controller: _crpController,
                      minVal: 0,
                      maxVal: 500,
                      isDark: isDark,
                      inputBgColor: inputBgColor,
                      borderColor: borderColor,
                      textColor: textColor,
                    ),
                    const SizedBox(height: 20),
                    _buildInputField(
                      label: 'Sedimentasyon',
                      refText: '(0 - 20 mm/h)',
                      icon: Icons.bloodtype_outlined,
                      controller: _sedimController,
                      minVal: 0,
                      maxVal: 150,
                      isDark: isDark,
                      inputBgColor: inputBgColor,
                      borderColor: borderColor,
                      textColor: textColor,
                    ),
                    const SizedBox(height: 20),
                    _buildInputField(
                      label: 'Lenfosit Oranı (%)',
                      refText: '(%20 - %40)',
                      icon: Icons.pie_chart_outline,
                      controller: _lenfController,
                      minVal: 0,
                      maxVal: 100,
                      isDark: isDark,
                      inputBgColor: inputBgColor,
                      borderColor: borderColor,
                      textColor: textColor,
                    ),
                    const SizedBox(height: 32),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.indigo,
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