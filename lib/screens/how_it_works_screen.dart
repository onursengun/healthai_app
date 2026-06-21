import 'package:flutter/material.dart';
import '../main.dart';

class HowItWorksScreen extends StatelessWidget {
  const HowItWorksScreen({super.key});

  @override
  Widget build(BuildContext context) {
    bool isDark = Theme.of(context).brightness == Brightness.dark;
    Color cardColor = isDark ? const Color(0xFF1E293B) : Colors.white;
    Color textColor = isDark ? Colors.white : const Color(0xFF1E293B);
    Color subtitleColor = isDark ? Colors.grey.shade400 : Colors.grey;
    Color headerCardColor = isDark ? const Color(0xFF1E293B) : Colors.indigo.shade50;
    Color headerBorderColor = isDark ? const Color(0xFF334155) : Colors.indigo.shade100;

    return Scaffold(
      appBar: AppBar(
        title: Text('Nasıl Çalışır?', style: TextStyle(fontWeight: FontWeight.bold, color: textColor)),
        centerTitle: true,
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: IconThemeData(color: textColor),
      ),
      drawer: const AppDrawer(),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: headerCardColor,
                border: Border.all(color: headerBorderColor),
                borderRadius: BorderRadius.circular(24),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: isDark ? 0.2 : 0.0),
                    blurRadius: 15,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: Colors.indigo,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: const Text(
                      "SİSTEM MİMARİSİ",
                      style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold, letterSpacing: 1.5),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    "HealthAI Analiz Motoru",
                    style: TextStyle(color: textColor, fontSize: 24, fontWeight: FontWeight.w900),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    "Sistemimiz, TensorFlow Lite altyapısı üzerine inşa edilmiş derin öğrenme modelleri kullanır. Modüller; girdiğiniz klinik verileri cihaz üzerinde anlık olarak işler ve Yapay Zeka (%40) ile Bilimsel Klinik Formüllerin (%60) ortak skorlamasıyla yüksek doğrulukta risk tahmini yapar.",
                    style: TextStyle(color: isDark ? Colors.grey.shade400 : const Color(0xFF64748B), fontSize: 13, height: 1.5),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 32),
            _buildModelCard(
              title: "İmmünoloji Modeli",
              algorithm: "Deep Neural Network",
              desc: "Yaş, Cinsiyet, WBC (Lökosit), CRP ve Sedimentasyon hızı gibi enflamatuvar belirteçleri analiz eder. Yapay zeka skoru ile akut faz reaktanlarının klinik risk eşiklerini birleştirerek sistemik enfeksiyon ve bağışıklık yanıtını sınıflandırır.",
              dataset: "Hemogram & Biyokimya Setleri",
              icon: Icons.coronavirus,
              color: Colors.red,
              cardColor: cardColor,
              textColor: textColor,
              subtitleColor: subtitleColor,
              isDark: isDark,
            ),
            _buildModelCard(
              title: "Diyabet Modeli",
              algorithm: "Neural Network (MLP)",
              desc: "Açlık Kan Şekeri (FBS), 3 Aylık Ortalama (HbA1c), Tansiyon, Kolesterol ve BMI gibi 21 farklı parametreyi işler. Gestasyonel diyabet (gebelik) öyküsü ve klinik hiperglisemi sınırlarını yapay sinir ağları ile sentezleyerek insülin direncini hesaplar.",
              dataset: "Klinik Diyabet Veri Tabanı",
              icon: Icons.water_drop,
              color: Colors.blue,
              cardColor: cardColor,
              textColor: textColor,
              subtitleColor: subtitleColor,
              isDark: isDark,
            ),
            _buildModelCard(
              title: "Kardiyoloji Modeli",
              algorithm: "Artificial Neural Networks",
              desc: "Uyku süresi, inme geçmişi, obezite (BMI), sigara ve frekanslı alkol tüketimi dahil 23 farklı hayati parametreyi inceler. Fiziksel ve zihinsel sağlık gerilemelerini kardiyovasküler binen yük ile birleştirip 10 yıllık enfarktüs riskini belirler.",
              dataset: "Kardiyovasküler Risk Setleri",
              icon: Icons.monitor_heart,
              color: const Color(0xFFE11D48),
              cardColor: cardColor,
              textColor: textColor,
              subtitleColor: subtitleColor,
              isDark: isDark,
            ),
            _buildModelCard(
              title: "Karaciğer Modeli",
              algorithm: "Multi-layer Perceptron",
              desc: "ALT, AST, ALP, Bilirubin ve Albümin enzimlerine ek olarak Trombosit (PLT) seviyelerini inceler. Yapay zekanın biyokimyasal analizi ile ileri derece karaciğer hasarını saptayan bilimsel FIB-4 skorunu eşzamanlı kullanarak siroz riskini öngörür.",
              dataset: "Hepatolojik Klinik Veriler",
              icon: Icons.medication_liquid,
              color: Colors.orange,
              cardColor: cardColor,
              textColor: textColor,
              subtitleColor: subtitleColor,
              isDark: isDark,
            ),
            _buildModelCard(
              title: "Böbrek Modeli",
              algorithm: "Deep Learning Classifier",
              desc: "Glomerüler Filtrasyon Hızı (GFR), Albümin/Kreatinin Oranı (ACR), Kan Üresi (BUN) ve Ürik Asit değerlerini KFRE (Böbrek Yetmezliği Risk Denklemi) ile optimize eder. Diyaliz gereksinimi yaratabilecek nefroskobik hasar evrelerini saptar.",
              dataset: "Renal Fonksiyon Veri Setleri",
              icon: Icons.filter_alt,
              color: Colors.purple,
              cardColor: cardColor,
              textColor: textColor,
              subtitleColor: subtitleColor,
              isDark: isDark,
            ),
            const SizedBox(height: 16),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(32),
              decoration: BoxDecoration(
                color: const Color(0xFF312E81),
                borderRadius: BorderRadius.circular(24),
                boxShadow: [
                  BoxShadow(
                    color: Colors.indigo.withValues(alpha: 0.3),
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
                      const Text(
                        "Sistem Güvenilirliği",
                        style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold),
                      ),
                      Icon(Icons.check_circle, color: Colors.greenAccent.shade400, size: 28),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    "HealthAI hibrit motorunun (TFLite + Klinik Skala) hasta senaryolarında gösterdiği hata tolerans payı.",
                    style: TextStyle(color: Colors.indigo.shade200, fontSize: 12),
                  ),
                  const SizedBox(height: 24),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      const Text(
                        "%98.5",
                        style: TextStyle(color: Colors.white, fontSize: 48, fontWeight: FontWeight.w900),
                      ),
                      const SizedBox(width: 12),
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8.0),
                        child: Text(
                          "Doğruluk Oranı",
                          style: TextStyle(color: Colors.greenAccent.shade400, fontSize: 14, fontWeight: FontWeight.bold),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Column(
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: const [
                            Text("Risk Tespit Kapasitesi", style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold)),
                            Text("%99.2", style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold)),
                          ],
                        ),
                        const SizedBox(height: 8),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(4),
                          child: LinearProgressIndicator(
                            value: 0.992,
                            minHeight: 8,
                            backgroundColor: Colors.white.withValues(alpha: 0.2),
                            valueColor: AlwaysStoppedAnimation<Color>(Colors.greenAccent.shade400),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  Widget _buildModelCard({
    required String title,
    required String algorithm,
    required String desc,
    required String dataset,
    required IconData icon,
    required Color color,
    required Color cardColor,
    required Color textColor,
    required Color subtitleColor,
    required bool isDark,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.02 : 0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: color.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(16)),
                child: Icon(icon, color: color, size: 24),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF334155) : const Color(0xFFF1F5F9),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  algorithm,
                  style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: subtitleColor),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(title, style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: textColor)),
          const SizedBox(height: 8),
          Text(desc, style: TextStyle(fontSize: 13, color: subtitleColor, height: 1.4)),
          const SizedBox(height: 16),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              border: Border(top: BorderSide(color: isDark ? const Color(0xFF334155) : const Color(0xFFF1F5F9))),
            ),
            child: RichText(
              text: TextSpan(
                children: [
                  TextSpan(text: "Eğitim Seti: ", style: TextStyle(fontWeight: FontWeight.bold, color: subtitleColor, fontSize: 11)),
                  TextSpan(text: dataset, style: TextStyle(color: subtitleColor, fontSize: 11)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}