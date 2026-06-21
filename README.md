# 🏥 HealthRisk AI (Klinik Risk Analizi)

Bu proje, **EFC304 Mobil Uygulama Tasarımı ve Geliştirme** dersi final projesi gereksinimlerine ve katı yazılım mimarisi kurallarına (SOLID) uygun olarak geliştirilmiş, üretim kalitesinde (production-ready) bir Flutter mobil uygulamasıdır. 

Uygulama, bireylerin karmaşık laboratuvar sonuçlarını ve fizyolojik parametrelerini kullanarak kişiselleştirilmiş tıbbi risk öngörüleri sunmayı, bu verileri çevrimdışı (offline) olarak güvenle saklamayı ve zamana bağlı değişimleri grafiklerle takip etmeyi amaçlamaktadır.

## 🏗️ Katmanlı Mimari ve Klasör Yapısı (Layered Architecture)

Proje, bağımlılıkları minimuma indirmek (loose coupling) ve sürdürülebilirlik sağlamak adına kesin sınırlarla ayrılmış Katmanlı Mimari yapısı üzerine kurulmuştur.

```text
lib/
├── data/                  # 1. VERİ KATMANI (DATA LAYER)
│   ├── database/          # SQLite veritabanı kurulumu (DatabaseHelper)
│   ├── models/            # Veri modelleri (AnalysisResult, UserProfile vb.)
│   ├── dao/               # SQL erişim sınıfları (HistoryDao vb.)
│   └── repositories/      # UI'a veri sağlayan soyutlama (HistoryRepository)
│
├── domain/                # 2. İŞ MANTIĞI KATMANI (DOMAIN LAYER)
│   └── logic/             # Risk formülleri, AI filtresi (RiskCalculator)
│
└── presentation/          # 3. SUNUM KATMANI (PRESENTATION LAYER)
    ├── widgets/           # Tekrar kullanılabilir UI (ResultCard, AppDrawer)
    └── screens/           # Uygulama modülleri (Cardiology, Diabetes, Stats vb.)
