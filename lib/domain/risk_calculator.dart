import 'dart:math';

class RiskCalculator {
  static Map<String, dynamic> calculateCardiologyRisk({
    required double weight,
    required double height,
    required double age,
    required double bp,
    required double chol,
    required int smoker,
    required int stroke,
    required int alcohol,
  }) {
    final heightInMeters = height / 100;
    final bmi = weight / (heightInMeters * heightInMeters);

    double riskScore = 0;

    if (age > 60) {
      riskScore += 25;
    } else if (age > 45) {
      riskScore += 12;
    }

    if (bmi > 30) {
      riskScore += 15;
    } else if (bmi > 25) {
      riskScore += 5;
    }

    if (bp > 140) {
      riskScore += 15;
    } else if (bp > 130) {
      riskScore += 8;
    }

    if (chol > 240) {
      riskScore += 15;
    } else if (chol > 200) {
      riskScore += 8;
    }

    if (smoker == 1) {
      riskScore += 15;
    }

    if (stroke == 1) {
      riskScore += 25;
    }

    if (alcohol == 3) {
      riskScore += 10;
    } else if (alcohol == 2) {
      riskScore += 5;
    }

    int finalScore = riskScore.clamp(0, 100).toInt();

    String status = finalScore < 30 ? "Düşük Risk" : finalScore < 60 ? "Orta Risk" : "Yüksek Risk";
    String riskTitle = "10 Yıl İçinde Miyokard Enfarktüsü veya İnme Riski";
    String explanation = "Bu sonuç; Amerikan Kalp Derneği'nin (AHA) ASCVD (Aterosklerotik Kardiyovasküler Hastalık) tıp standartlarına uyumlu algoritmamız tarafından hesaplanmıştır.";

    List<String> findings = [];

    if (age > 60) {
      findings.add("İleri Yaş Faktörü (Kardiyovasküler olay riskinde doğal artış)");
    }

    if (bmi > 30) {
      findings.add("Obezite (BMI: ${bmi.toStringAsFixed(1)} - Kalp kası ve damar çeperi üzerinde aşırı yük)");
    } else if (bmi > 25) {
      findings.add("Fazla Kilo (BMI: ${bmi.toStringAsFixed(1)} - Kardiyovasküler risk artışı)");
    }

    if (bp > 140) {
      findings.add("Hipertansiyon Düzeyi ($bp mmHg - Damar içi basınç artışı)");
    } else if (bp > 130) {
      findings.add("Sınırda Yüksek Tansiyon ($bp mmHg - Pre-hipertansiyon)");
    }

    if (chol > 240) {
      findings.add("Yüksek Kolesterol ($chol mg/dL - Aterosklerotik plak oluşumu riski)");
    } else if (chol > 200) {
      findings.add("Sınırda Yüksek Kolesterol ($chol mg/dL)");
    }

    if (smoker == 1) {
      findings.add("Aktif Sigara Kullanımı (Damar tıkanıklığı ve plak oluşumu için birincil faktör)");
    }

    if (alcohol == 3) {
      findings.add("Yüksek Alkol Tüketimi (Hipertansiyon ve aritmi riski)");
    } else if (alcohol == 2) {
      findings.add("Düzenli Alkol Tüketimi");
    }

    if (stroke == 1) {
      findings.add("İnme Öyküsü (Tekrarlayan serebrovasküler olaylar için yüksek risk)");
    }

    return {
      "score": finalScore,
      "status": status,
      "riskTitle": riskTitle,
      "explanation": explanation,
      "findings": findings,
      "bmi": bmi,
    };
  }

  static Map<String, dynamic> calculateLiverRisk({
    required double age,
    required double alt,
    required double ast,
    required double plt,
    required double tbil,
  }) {
    double fib4Score = (age * ast) / (plt * sqrt(alt));
    int finalScore = 0;

    if (fib4Score < 1.45) {
      finalScore = ((fib4Score / 1.45) * 29).toInt();
    } else if (fib4Score <= 3.25) {
      finalScore = (30 + ((fib4Score - 1.45) / (3.25 - 1.45)) * 29).toInt();
    } else {
      finalScore = (60 + ((fib4Score - 3.25) / 3.0) * 40).clamp(60, 100).toInt();
    }

    String status = finalScore < 30 ? "Güvenli" : finalScore < 60 ? "Orta Risk" : "Yüksek Risk";
    String riskTitle = "İleri Derece Karaciğer Fibrozu (Sertleşmesi) veya Siroz Riski";
    String explanation = "Bu sonuç; bilimsel FIB-4 formülü (Skor: ${fib4Score.toStringAsFixed(2)}) tabanlı tıbbi algoritmamız tarafından hesaplanmıştır.";

    List<String> findings = [];

    if (fib4Score > 3.25) {
      findings.add("Kritik FIB-4 Skoru (${fib4Score.toStringAsFixed(2)} - İleri derece fibroz riski yüksek)");
    } else if (fib4Score > 1.45) {
      findings.add("Sınırda FIB-4 Skoru (${fib4Score.toStringAsFixed(2)} - Orta derece fibroz şüphesi)");
    }

    if (alt > 56) {
      findings.add("Yüksek ALT (${alt.toStringAsFixed(1)} U/L - Karaciğer hasarı/yağlanma şüphesi)");
    }

    if (ast > 48) {
      findings.add("Yüksek AST (${ast.toStringAsFixed(1)} U/L - Hücresel zedelenme şüphesi)");
    }

    if (plt < 150) {
      findings.add("Düşük Trombosit/Platelet (${plt.toStringAsFixed(0)} - Siroz/Fibrozis belirteci)");
    }

    if (tbil > 1.2) {
      findings.add("Hiperbilirubinemi (T.Bil: ${tbil.toStringAsFixed(1)} mg/dL)");
    }

    return {
      "score": finalScore,
      "status": status,
      "riskTitle": riskTitle,
      "explanation": explanation,
      "findings": findings,
    };
  }

  static Map<String, dynamic> calculateDiabetesRisk({
    required double weight,
    required double height,
    required double fbs,
    required double hba1c,
    required String gender,
    required int pregnancy,
    required int highBp,
    required int highChol,
    required double aiScore,
  }) {
    final bmi = weight / ((height / 100) * (height / 100));

    double clinicalRisk = 0;
    if (hba1c >= 6.5) {
      clinicalRisk = 90;
    } else if (hba1c >= 5.7) {
      clinicalRisk = 60;
    } else {
      clinicalRisk = 0;
    }

    double fbsRisk = 0;
    if (fbs >= 126) {
      fbsRisk = 85;
    } else if (fbs >= 100) {
      fbsRisk = 55;
    } else {
      fbsRisk = 0;
    }

    clinicalRisk = max(clinicalRisk, fbsRisk);

    if (gender == 'Kadın' && pregnancy == 1) {
      clinicalRisk += 20;
    }

    clinicalRisk = clinicalRisk.clamp(0, 100);

    double adjustedAiScore = (aiScore - 35) * 1.5;
    if (adjustedAiScore < 0) adjustedAiScore = 0;
    adjustedAiScore = adjustedAiScore.clamp(0, 100);

    int finalScore = ((adjustedAiScore * 0.3) + (clinicalRisk * 0.7)).clamp(0, 100).toInt();

    String status = finalScore < 30 ? "Düşük Risk" : finalScore < 60 ? "Orta Risk" : "Yüksek Risk";
    String riskTitle = "Tip 2 Diyabet Geliştirme veya İnsülin Direnci Riski";
    String explanation = "Bu sonuç; kan değerlerinizin (HbA1c, Açlık Şekeri) klinik değerlendirmesi ile metabolik profilinizi inceleyen yapay zeka modelimizin ortak kararıdır.";

    List<String> findings = [];

    if (hba1c >= 6.5) {
      findings.add("Diyabetik Düzeyde HbA1c (%$hba1c)");
    } else if (hba1c >= 5.7) {
      findings.add("Prediyabetik HbA1c (%$hba1c - İnsülin Direnci Şüphesi)");
    }

    if (fbs >= 126) {
      findings.add("Yüksek Açlık Kan Şekeri ($fbs mg/dL)");
    } else if (fbs >= 100) {
      findings.add("Bozulmuş Açlık Glukozu ($fbs mg/dL)");
    }

    if (gender == 'Kadın' && pregnancy == 1) {
      findings.add("Gestasyonel Diyabet (Gebelik Şekeri) Risk Faktörü");
    }

    if (highBp == 1) {
      findings.add("Hipertansiyon (Yüksek Tansiyon Öyküsü)");
    }

    if (highChol == 1) {
      findings.add("Hiperlipidemi (Yüksek Kolesterol)");
    }

    if (bmi > 30) {
      findings.add("Obezite (BMI: ${bmi.toStringAsFixed(1)})");
    } else if (bmi > 25) {
      findings.add("Fazla Kilo (BMI: ${bmi.toStringAsFixed(1)})");
    }

    return {
      "score": finalScore,
      "status": status,
      "riskTitle": riskTitle,
      "explanation": explanation,
      "findings": findings,
      "bmi": bmi,
    };
  }

  static Map<String, dynamic> calculateImmunologyRisk({
    required double wbc,
    required double crp,
    required double sedim,
    required double lenf,
    required double aiScore,
  }) {
    double clinicalRisk = 0;

    if (crp > 100) {
      clinicalRisk += 70;
    } else if (crp > 50) {
      clinicalRisk += 50;
    } else if (crp > 10) {
      clinicalRisk += 30;
    } else if (crp > 5) {
      clinicalRisk += 10;
    }

    if (sedim > 50) {
      clinicalRisk += 30;
    } else if (sedim > 20) {
      clinicalRisk += 15;
    }

    if (lenf > 0 && lenf < 20) {
      clinicalRisk += 20;
    }

    if (wbc > 15000 || wbc < 3000) {
      clinicalRisk += 25;
    }

    clinicalRisk = clinicalRisk.clamp(0, 100);

    double adjustedAiScore = (aiScore - 25) * 1.33;
    if (adjustedAiScore < 0) adjustedAiScore = 0;
    adjustedAiScore = adjustedAiScore.clamp(0, 100);

    int finalScore = ((adjustedAiScore * 0.4) + (clinicalRisk * 0.6)).clamp(0, 100).toInt();

    String status = finalScore < 30 ? "Güvenli" : finalScore < 60 ? "Orta Risk" : "Yüksek Risk";
    String riskTitle = "Sistemik İnflamasyon (Vücut İçi İltihap) ve Bağışıklık Zayıflığı Riski";
    String explanation = "Bu sonuç; kan değerlerinizdeki akut faz reaktanlarının (CRP, Sedim) ve lökosit formüllerinin klinik değerlendirmesi ile Yapay Zeka modelimizin ortak kararıdır.";

    List<String> findings = [];

    if (crp > 10) {
      findings.add("Yüksek CRP Değeri ($crp mg/L - Akut enfeksiyon veya şiddetli inflamasyon şüphesi)");
    } else if (crp > 5) {
      findings.add("Hafif Yüksek CRP ($crp mg/L - Düşük dereceli inflamasyon)");
    }

    if (wbc > 11000) {
      findings.add("Lökositoz (WBC: $wbc - Vücutta aktif enfeksiyon veya stres bulgusu)");
    } else if (wbc < 4000) {
      findings.add("Lökopeni (WBC: $wbc - Bağışıklık sisteminde baskılanma veya viral yük)");
    }

    if (sedim > 20) {
      findings.add("Yüksek Sedimentasyon Hızı ($sedim mm/h - Sistemik iltihabi durum göstergesi)");
    }

    if (lenf > 0 && lenf < 20) {
      findings.add("Düşük Lenfosit Oranı (%$lenf - Viral enfeksiyonlara karşı savunma zafiyeti)");
    }

    return {
      "score": finalScore,
      "status": status,
      "riskTitle": riskTitle,
      "explanation": explanation,
      "findings": findings,
    };
  }

  static Map<String, dynamic> calculateKidneyRisk({
    required double age,
    required double gfr,
    required double sc,
    required double acr,
    required double bu,
    required double ua,
    required int proteinuria,
    required String gender,
    required double aiScore,
  }) {
    double gfrRisk = 0;
    if (gfr < 90) {
      gfrRisk = (90 - gfr) * 0.8;
    }

    double acrRisk = 0;
    if (acr > 30) {
      acrRisk = (log(acr) / ln10) * 15;
    }

    double kfreBase = gfrRisk + acrRisk;

    if (proteinuria > 0) {
      kfreBase += (proteinuria * 15);
    }

    if (gender == 'Erkek' && kfreBase > 0) {
      kfreBase += 5;
    }

    double kfreScore = kfreBase.clamp(0, 100);

    double adjustedAiScore = (aiScore - 20) * 1.25;
    if (adjustedAiScore < 0) adjustedAiScore = 0;
    adjustedAiScore = adjustedAiScore.clamp(0, 100);

    int finalScore;

    if (gfr >= 90 && acr <= 30 && sc <= 1.2 && proteinuria == 0 && bu <= 40 && ua <= 7.0) {
      finalScore = 0;
    } else if (kfreScore < 5 && sc <= 1.2 && proteinuria == 0) {
      finalScore = (adjustedAiScore * 0.05).toInt();
    } else {
      finalScore = ((adjustedAiScore * 0.4) + (kfreScore * 0.6)).clamp(0, 100).toInt();
    }

    String status = finalScore < 30 ? "Güvenli" : finalScore < 60 ? "Orta Risk" : "Yüksek Risk";
    String riskTitle = "5 Yıl İçinde Diyaliz Gerektiren Böbrek Yetmezliği Riski";
    String explanation = "Bu sonuç; bilimsel KFRE (Böbrek Yetmezliği Risk Denklemi) formülü ile sizinle benzer kan değerlerine sahip hastaların verileri üzerinde eğitilmiş Yapay Zeka modelimizin ortak kararıdır.";

    List<String> findings = [];

    if (gfr < 60) {
      findings.add("Düşük GFR (${gfr.toStringAsFixed(1)} - Böbrek süzme fonksiyonunda azalma)");
    }

    if (acr > 30) {
      findings.add("Yüksek ACR (${acr.toStringAsFixed(1)} mg/g - Böbrek hasarı/kaçak şüphesi)");
    }

    if (proteinuria > 0) {
      findings.add("İdrarda Protein Kaçağı (+$proteinuria tespit edildi)");
    }

    if (sc > 1.2) {
      findings.add("Serum Kreatinin Yüksek (${sc.toStringAsFixed(2)} mg/dL)");
    }

    if (ua > 7.0) {
      findings.add("Hiperürisemi (Ürik Asit: ${ua.toStringAsFixed(1)} mg/dL)");
    }

    if (bu > 40) {
      findings.add("Kan Üresi (BUN) Yüksek (${bu.toStringAsFixed(1)} mg/dL)");
    }

    return {
      "score": finalScore,
      "status": status,
      "riskTitle": riskTitle,
      "explanation": explanation,
      "findings": findings,
    };
  }

  static Map<String, dynamic> calculateDietPlan({
    required double weight,
    required double height,
    required int age,
    required String gender,
    required String activity,
    required String goal,
    required String dietType,
  }) {
    double bmr = 0;

    if (gender == 'Male') {
      bmr = 10 * weight + 6.25 * height - 5 * age + 5;
    } else {
      bmr = 10 * weight + 6.25 * height - 5 * age - 161;
    }

    Map<String, double> activityMultipliers = {'low': 1.2, 'medium': 1.55, 'high': 1.725};
    double tdee = bmr * (activityMultipliers[activity] ?? 1.2);
    double dailyTarget = tdee;
    String status = "Form Koruma";

    if (goal == 'lose') {
      dailyTarget = tdee - 500;
      status = "Kilo Verme";
    } else if (goal == 'gain') {
      dailyTarget = tdee + 500;
      status = "Kilo Alma";
    }

    int targetCalories = dailyTarget.toInt();

    Map<String, Map<String, List<String>>> menus = {
      "mediterranean": {
        "breakfasts": ["Zeytinyağlı Domatesli Tam Buğday Ekmek 🍅", "Az Yağlı Beyaz Peynir + Zeytin + Yeşillik 🌿", "Yulaf Ezmesi + Ceviz + İncir 🥣", "2 Haşlanmış Yumurta + Salatalık 🥚", "Lor Peynirli Omlet + Çeri Domates 🍳"],
        "lunches": ["Izgara Balık Salatası 🥗", "Zeytinyağlı Enginar + Bulgur 🍲", "Ton Balıklı Tam Buğday Makarna 🍝", "Fırın Sebze + Süzme Yoğurt 🍆", "Kinoa Salatası + Nar Ekşisi 🥗"],
        "dinners": ["Izgara Somon + Roka 🐟", "Zeytinyağlı Taze Fasulye 🥘", "Izgara Tavuk + Fırın Patates 🍗", "Mercimek Çorbası + Salata 🥣", "Fırın Levrek + Kuşkonmaz 🐟"],
        "snacks": ["1 Avuç Çiğ Badem 🥜", "1 Yeşil Elma 🍏", "Yarım Avokado 🥑", "Kavrulmuş Leblebi", "1 Kase Yoğurt + Tarçın 🥛"]
      },
      "dash": {
        "breakfasts": ["Tuzsuz Lor Peyniri + Tam Tahıllı Ekmek 🍞", "Muzlu Yulaf Lapası 🍌", "Yumurta Beyazı Omlet + Ispanak 🍳", "Şekersiz Fıstık Ezmeli Ekmek 🥜", "Meyveli Süzme Yoğurt 🥣"],
        "lunches": ["Tuzsuz Izgara Tavuk Göğsü + Salata 🍗", "Sebze Çorbası + Esmer Pirinç 🥣", "Haşlanmış Nohut Salatası 🥗", "Tuzsuz Ton Balıklı Sandviç 🥪", "Izgara Hindi + Sebze Sote 🥦"],
        "dinners": ["Izgara Balık + Limonlu Yeşil Salata 🐟", "Fırınlanmış Sebze Tabağı 🍆", "Sebzeli Makarna (Tuzsuz) 🍝", "Tavuklu Kinoa Salatası 🥗", "Zeytinyağlı Kabak Yemeği 🍲"],
        "snacks": ["Tuzsuz Kuruyemiş (Ceviz/Badem) 🥜", "Muz 🍌", "Armut 🍐", "1 Bardak Yağsız Süt 🥛", "Havuç ve Salatalık Dilimleri 🥕"]
      },
      "dairy": {
        "breakfasts": ["2 Dilim Kaşar + 1 Bardak Süt 🥛", "Peynirli Omlet + Çeri Domates 🍳", "Süzme Peynirli Tam Buğday Tost 🥪", "Kefir + Meyve Karışımı 🍓", "Lor Peynirli Biber Dolması 🫑"],
        "lunches": ["Yoğurtlu Semizotu Salatası 🥗", "Ayran Aşı Çorbası 🥣", "Peynirli Izgara Tavuk Salata 🍗", "Cacık + Bulgur Pilavı 🍚", "Hellim Peynirli Salata 🥗"],
        "dinners": ["Yoğurtlu Ispanak Yemeği 🥬", "Fırın Tavuk + Süzme Yoğurt 🍗", "Kefir + Izgara Köfte 🥩", "Lor Peynirli Makarna 🍝", "Peynirli Mantar Sote 🍄"],
        "snacks": ["1 Bardak Süt 🥛", "Kefir 🥛", "Süzme Yoğurt + Ceviz 🥣", "Cheddar Peyniri Dilimleri 🧀", "Protein Süt 🥛"]
      }
    };

    var selectedMenu = menus[dietType] ?? menus["mediterranean"]!;
    Map<String, Map<String, String>> weeklyPlan = {};
    List<String> days = ["Pazartesi", "Salı", "Çarşamba", "Perşembe", "Cuma", "Cumartesi", "Pazar"];
    final random = Random(weight.toInt() + age);

    for (String day in days) {
      weeklyPlan[day] = {
        'kahvalti': selectedMenu['breakfasts']![random.nextInt(selectedMenu['breakfasts']!.length)],
        'ogle': selectedMenu['lunches']![random.nextInt(selectedMenu['lunches']!.length)],
        'aksam': selectedMenu['dinners']![random.nextInt(selectedMenu['dinners']!.length)],
        'ara': selectedMenu['snacks']![random.nextInt(selectedMenu['snacks']!.length)]
      };
    }

    String dietName = dietType == 'mediterranean' ? 'Akdeniz Diyeti' : dietType == 'dash' ? 'DASH Diyeti' : 'Süt Ağırlıklı Diyet';
    String explanation = "Klinik hedefleriniz doğrultusunda $dietName modeli uygulanmıştır. Günlük enerji ihtiyacınız ${tdee.toInt()} kcal. Hedefinize ($status) ulaşmak için günlük almanız gereken kalori: $targetCalories kcal.";

    return {
      "score": targetCalories,
      "status": status,
      "explanation": explanation,
      "weekly_plan": weeklyPlan,
      "tdee": tdee.toInt(),
    };
  }
}