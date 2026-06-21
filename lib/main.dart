import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'services/database_helper.dart';
import 'services/sync_service.dart';
import 'screens/immunology_screen.dart';
import 'screens/immunology_history_screen.dart';
import 'screens/diabetes_screen.dart';
import 'screens/diabetes_history_screen.dart';
import 'screens/cardiology_screen.dart';
import 'screens/cardiology_history_screen.dart';
import 'screens/liver_screen.dart';
import 'screens/liver_history_screen.dart';
import 'screens/kidney_screen.dart';
import 'screens/kidney_history_screen.dart';
import 'screens/diet_screen.dart';
import 'screens/login_screen.dart';
import 'screens/splash_screen.dart';
import 'screens/how_it_works_screen.dart';
import 'screens/profile_screen.dart';

final ValueNotifier<ThemeMode> appThemeNotifier = ValueNotifier(ThemeMode.light);

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final prefs = await SharedPreferences.getInstance();

  final isDark = prefs.getBool('isDarkMode') ?? false;
  appThemeNotifier.value = isDark ? ThemeMode.dark : ThemeMode.light;

  final isLoggedIn = prefs.getBool('isLoggedIn') ?? false;
  if (isLoggedIn) {
    SyncService.currentUserName = prefs.getString('userName') ?? 'Kayıtlı Kullanıcı';
    SyncService.currentUserEmail = prefs.getString('userEmail') ?? '';
  }

  runApp(const HealthAIApp());
}

class HealthAIApp extends StatelessWidget {
  const HealthAIApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: appThemeNotifier,
      builder: (_, ThemeMode currentMode, __) {
        return MaterialApp(
          title: 'HealthAI',
          debugShowCheckedModeBanner: false,
          themeMode: currentMode,
          theme: ThemeData(
            useMaterial3: true,
            colorScheme: ColorScheme.fromSeed(
              seedColor: const Color(0xFF4F46E5),
              brightness: Brightness.light,
            ),
            scaffoldBackgroundColor: const Color(0xFFF8FAFC),
          ),
          darkTheme: ThemeData(
            useMaterial3: true,
            colorScheme: ColorScheme.fromSeed(
              seedColor: const Color(0xFF4F46E5),
              brightness: Brightness.dark,
            ),
            scaffoldBackgroundColor: const Color(0xFF0F172A),
          ),
          home: const SplashScreen(),
        );
      },
    );
  }
}

class MainDashboard extends StatefulWidget {
  const MainDashboard({super.key});

  @override
  State<MainDashboard> createState() => _MainDashboardState();
}

class _MainDashboardState extends State<MainDashboard> {
  List<Map<String, dynamic>> _recentAnalyses = [];

  @override
  void initState() {
    super.initState();
    _loadAnalyses();
  }

  void _loadAnalyses() async {
    final data = await DatabaseHelper.instance.queryAllRows('analysis_history');
    setState(() {
      _recentAnalyses = data.where((row) => row['Slug'] != 'diet').toList().reversed.toList();
    });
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
              await DatabaseHelper.instance.deleteAnalysis(id);
              _loadAnalyses();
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
        content: const Text("Diyet dışındaki tüm tıbbi analiz geçmişinizi silmek istediğinize emin misiniz? Bu işlem geri alınamaz."),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("İptal", style: TextStyle(color: Colors.grey, fontWeight: FontWeight.bold)),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(context);
              await DatabaseHelper.instance.clearAllAnalyses();
              _loadAnalyses();
            },
            child: const Text("Tümünü Sil", style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    bool isDark = Theme.of(context).brightness == Brightness.dark;
    Color textColor = isDark ? Colors.white : const Color(0xFF1E293B);
    Color cardColor = isDark ? const Color(0xFF1E293B) : Colors.white;
    Color borderColor = isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0);
    Color subtitleColor = isDark ? const Color(0xFF94A3B8) : Colors.grey;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          'HealthAI Panel',
          style: TextStyle(fontWeight: FontWeight.bold, color: textColor),
        ),
        centerTitle: true,
        elevation: 0,
        backgroundColor: Colors.transparent,
        iconTheme: IconThemeData(color: textColor),
      ),
      drawer: const AppDrawer(),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              "Tıbbi Analiz Modülleri",
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                color: textColor,
              ),
            ),
            const SizedBox(height: 16),
            GridView.count(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisCount: 2,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              children: [
                ModuleTile(
                  title: "İmmünoloji",
                  icon: Icons.coronavirus,
                  color: Colors.red,
                  onTapAction: () async {
                    await Navigator.push(context, MaterialPageRoute(builder: (context) => const ImmunologyScreen()));
                    _loadAnalyses();
                  },
                ),
                ModuleTile(
                  title: "Diyabet",
                  icon: Icons.water_drop,
                  color: Colors.blue,
                  onTapAction: () async {
                    await Navigator.push(context, MaterialPageRoute(builder: (context) => const DiabetesScreen()));
                    _loadAnalyses();
                  },
                ),
                ModuleTile(
                  title: "Kardiyoloji",
                  icon: Icons.monitor_heart,
                  color: const Color(0xFFE11D48),
                  onTapAction: () async {
                    await Navigator.push(context, MaterialPageRoute(builder: (context) => const CardiologyScreen()));
                    _loadAnalyses();
                  },
                ),
                ModuleTile(
                  title: "Karaciğer",
                  icon: Icons.medication_liquid,
                  color: Colors.orange,
                  onTapAction: () async {
                    await Navigator.push(context, MaterialPageRoute(builder: (context) => const LiverScreen()));
                    if (!context.mounted) return;
                    _loadAnalyses();
                  },
                ),
                ModuleTile(
                  title: "Böbrek",
                  icon: Icons.filter_alt,
                  color: Colors.purple,
                  onTapAction: () async {
                    await Navigator.push(context, MaterialPageRoute(builder: (context) => const KidneyScreen()));
                    if (!context.mounted) return;
                    _loadAnalyses();
                  },
                ),
                ModuleTile(
                  title: "Diyet & Beslenme",
                  icon: Icons.restaurant,
                  color: Colors.green,
                  onTapAction: () async {
                    await Navigator.push(context, MaterialPageRoute(builder: (context) => const DietScreen()));
                    if (!context.mounted) return;
                    _loadAnalyses();
                  },
                ),
              ],
            ),
            const SizedBox(height: 24),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  "Son Analizler",
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: textColor,
                  ),
                ),
                if (_recentAnalyses.isNotEmpty)
                  TextButton.icon(
                    onPressed: _showClearAllDialog,
                    icon: const Icon(Icons.delete_sweep, color: Colors.red, size: 20),
                    label: const Text(
                      "Tümünü Sil",
                      style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold),
                    ),
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      backgroundColor: Colors.red.withValues(alpha: 0.1),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            if (_recentAnalyses.isEmpty)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: cardColor,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: borderColor),
                  boxShadow: [
                    BoxShadow(color: Colors.black.withValues(alpha: 0.02), blurRadius: 10, offset: const Offset(0, 4)),
                  ],
                ),
                child: Column(
                  children: [
                    Icon(Icons.history, size: 40, color: subtitleColor),
                    const SizedBox(height: 8),
                    Text("Henüz bir analiz kaydı bulunmuyor.", style: TextStyle(color: subtitleColor)),
                  ],
                ),
              )
            else
              ListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: _recentAnalyses.length,
                itemBuilder: (context, index) {
                  final item = _recentAnalyses[index];
                  Color statusColor = item['SonucDurumu'] == 'Güvenli' || item['SonucDurumu'] == 'Düşük Risk'
                      ? Colors.green
                      : (item['SonucDurumu'] == 'Orta Risk' ? Colors.orange : Colors.red);

                  return Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    decoration: BoxDecoration(
                      color: cardColor,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: borderColor),
                    ),
                    child: InkWell(
                      onTap: () {
                        if (item['Slug'] == 'immunology') {
                          Navigator.push(context, MaterialPageRoute(builder: (context) => ImmunologyHistoryScreen(autoLoadRecordId: item['ID']))).then((_) => _loadAnalyses());
                        } else if (item['Slug'] == 'diabetes') {
                          Navigator.push(context, MaterialPageRoute(builder: (context) => DiabetesHistoryScreen(autoLoadRecordId: item['ID']))).then((_) => _loadAnalyses());
                        } else if (item['Slug'] == 'cardiology') {
                          Navigator.push(context, MaterialPageRoute(builder: (context) => CardiologyHistoryScreen(autoLoadRecordId: item['ID']))).then((_) => _loadAnalyses());
                        } else if (item['Slug'] == 'liver') {
                          Navigator.push(context, MaterialPageRoute(builder: (context) => LiverHistoryScreen(autoLoadRecordId: item['ID']))).then((_) => _loadAnalyses());
                        } else if (item['Slug'] == 'kidney') {
                          Navigator.push(context, MaterialPageRoute(builder: (context) => KidneyHistoryScreen(autoLoadRecordId: item['ID']))).then((_) => _loadAnalyses());
                        }
                      },
                      borderRadius: BorderRadius.circular(12),
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: statusColor.withValues(alpha: 0.1),
                          child: Icon(Icons.science, color: statusColor),
                        ),
                        title: Text(item['ModulName'], style: TextStyle(fontWeight: FontWeight.bold, color: textColor)),
                        subtitle: Text(item['Tarih'], style: TextStyle(color: subtitleColor)),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Text("%${item['RiskSkoru']}", style: TextStyle(fontWeight: FontWeight.bold, color: statusColor, fontSize: 16)),
                                Text(item['SonucDurumu'], style: TextStyle(color: statusColor, fontSize: 12)),
                              ],
                            ),
                            const SizedBox(width: 8),
                            IconButton(
                              icon: const Icon(Icons.delete_outline, color: Colors.red),
                              onPressed: () => _showDeleteDialog(item['ID']),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
          ],
        ),
      ),
    );
  }
}

class AppDrawer extends StatelessWidget {
  const AppDrawer({super.key});

  @override
  Widget build(BuildContext context) {
    bool isDark = Theme.of(context).brightness == Brightness.dark;
    Color tileTextColor = isDark ? Colors.white : const Color(0xFF334155);
    Color bgColor = isDark ? const Color(0xFF0F172A) : Colors.white;

    return Drawer(
      backgroundColor: bgColor,
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          const DrawerHeader(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [Color(0xFF4F46E5), Color(0xFF3B82F6)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Icon(Icons.health_and_safety, color: Colors.white, size: 48),
                SizedBox(height: 10),
                Text('HealthAI', style: TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold)),
              ],
            ),
          ),
          ListTile(
            leading: Icon(isDark ? Icons.light_mode : Icons.dark_mode, color: Colors.amber),
            title: Text(isDark ? 'Aydınlık Tema' : 'Karanlık Tema', style: TextStyle(fontWeight: FontWeight.w600, color: tileTextColor)),
            onTap: () async {
              final newMode = isDark ? ThemeMode.light : ThemeMode.dark;
              appThemeNotifier.value = newMode;
              final prefs = await SharedPreferences.getInstance();
              await prefs.setBool('isDarkMode', newMode == ThemeMode.dark);
            },
          ),
          ListTile(
            leading: const Icon(Icons.psychology, color: Colors.teal),
            title: Text('Nasıl Çalışır?', style: TextStyle(fontWeight: FontWeight.w600, color: tileTextColor)),
            onTap: () {
              Navigator.pop(context);
              Navigator.push(context, MaterialPageRoute(builder: (context) => const HowItWorksScreen()));
            },
          ),
          const Divider(),
          ListTile(
            leading: Icon(Icons.dashboard_outlined, color: tileTextColor),
            title: Text('Ana Panel', style: TextStyle(fontWeight: FontWeight.w600, color: tileTextColor)),
            onTap: () {
              Navigator.pushAndRemoveUntil(
                context,
                MaterialPageRoute(builder: (context) => const MainDashboard()),
                    (route) => false,
              );
            },
          ),
          ListTile(
            leading: const Icon(Icons.person, color: Color(0xFF4F46E5)),
            title: Text('Profil ve Ayarlar', style: TextStyle(fontWeight: FontWeight.w600, color: tileTextColor)),
            onTap: () {
              Navigator.pop(context);
              Navigator.push(context, MaterialPageRoute(builder: (context) => const ProfileScreen()));
            },
          ),
          Padding(
            padding: const EdgeInsets.only(left: 16, top: 16, bottom: 8),
            child: Text(
              'KLİNİK ANALİZLER',
              style: TextStyle(fontSize: 10, fontWeight: FontWeight.w900, color: isDark ? Colors.grey.shade400 : Colors.grey, letterSpacing: 1.5),
            ),
          ),
          ListTile(
            leading: const Icon(Icons.coronavirus, color: Colors.red),
            title: Text('İmmünoloji', style: TextStyle(fontWeight: FontWeight.w600, color: tileTextColor)),
            onTap: () {
              Navigator.pop(context);
              Navigator.pushReplacement(context, MaterialPageRoute(builder: (context) => const ImmunologyScreen()));
            },
          ),
          ListTile(
            leading: const Icon(Icons.water_drop, color: Colors.blue),
            title: Text('Diyabet', style: TextStyle(fontWeight: FontWeight.w600, color: tileTextColor)),
            onTap: () {
              Navigator.pop(context);
              Navigator.pushReplacement(context, MaterialPageRoute(builder: (context) => const DiabetesScreen()));
            },
          ),
          ListTile(
            leading: const Icon(Icons.monitor_heart, color: Color(0xFFE11D48)),
            title: Text('Kardiyoloji', style: TextStyle(fontWeight: FontWeight.w600, color: tileTextColor)),
            onTap: () {
              Navigator.pop(context);
              Navigator.pushReplacement(context, MaterialPageRoute(builder: (context) => const CardiologyScreen()));
            },
          ),
          ListTile(
            leading: const Icon(Icons.medication_liquid, color: Colors.orange),
            title: Text('Karaciğer', style: TextStyle(fontWeight: FontWeight.w600, color: tileTextColor)),
            onTap: () {
              Navigator.pop(context);
              Navigator.pushReplacement(context, MaterialPageRoute(builder: (context) => const LiverScreen()));
            },
          ),
          ListTile(
            leading: const Icon(Icons.filter_alt, color: Colors.purple),
            title: Text('Böbrek', style: TextStyle(fontWeight: FontWeight.w600, color: tileTextColor)),
            onTap: () {
              Navigator.pop(context);
              Navigator.pushReplacement(context, MaterialPageRoute(builder: (context) => const KidneyScreen()));
            },
          ),
          ListTile(
            leading: const Icon(Icons.restaurant, color: Colors.green),
            title: Text('Diyet & Beslenme', style: TextStyle(fontWeight: FontWeight.w600, color: tileTextColor)),
            onTap: () {
              Navigator.pop(context);
              Navigator.pushReplacement(context, MaterialPageRoute(builder: (context) => const DietScreen()));
            },
          ),
          Padding(
            padding: const EdgeInsets.only(left: 16, top: 16, bottom: 8),
            child: Text(
              'KAYITLAR',
              style: TextStyle(fontSize: 10, fontWeight: FontWeight.w900, color: isDark ? Colors.grey.shade400 : Colors.grey, letterSpacing: 1.5),
            ),
          ),
          ListTile(
            leading: const Icon(Icons.coronavirus, color: Colors.red),
            title: Text('İmmünoloji Kayıtları', style: TextStyle(fontWeight: FontWeight.w600, color: tileTextColor)),
            onTap: () {
              Navigator.pop(context);
              Navigator.pushReplacement(context, MaterialPageRoute(builder: (context) => const ImmunologyHistoryScreen()));
            },
          ),
          ListTile(
            leading: const Icon(Icons.water_drop, color: Colors.blue),
            title: Text('Diyabet Kayıtları', style: TextStyle(fontWeight: FontWeight.w600, color: tileTextColor)),
            onTap: () {
              Navigator.pop(context);
              Navigator.pushReplacement(context, MaterialPageRoute(builder: (context) => const DiabetesHistoryScreen()));
            },
          ),
          ListTile(
            leading: const Icon(Icons.monitor_heart, color: Color(0xFFE11D48)),
            title: Text('Kardiyoloji Kayıtları', style: TextStyle(fontWeight: FontWeight.w600, color: tileTextColor)),
            onTap: () {
              Navigator.pop(context);
              Navigator.pushReplacement(context, MaterialPageRoute(builder: (context) => const CardiologyHistoryScreen()));
            },
          ),
          ListTile(
            leading: const Icon(Icons.medication_liquid, color: Colors.orange),
            title: Text('Karaciğer Kayıtları', style: TextStyle(fontWeight: FontWeight.w600, color: tileTextColor)),
            onTap: () {
              Navigator.pop(context);
              Navigator.pushReplacement(context, MaterialPageRoute(builder: (context) => const LiverHistoryScreen()));
            },
          ),
          ListTile(
            leading: const Icon(Icons.filter_alt, color: Colors.purple),
            title: Text('Böbrek Kayıtları', style: TextStyle(fontWeight: FontWeight.w600, color: tileTextColor)),
            onTap: () {
              Navigator.pop(context);
              Navigator.pushReplacement(context, MaterialPageRoute(builder: (context) => const KidneyHistoryScreen()));
            },
          ),
          const Divider(),
          Container(
            margin: const EdgeInsets.only(bottom: 20),
            child: ListTile(
              leading: const Icon(Icons.logout, color: Colors.red),
              title: const Text('Çıkış Yap', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.red)),
              onTap: () async {
                final prefs = await SharedPreferences.getInstance();
                await prefs.remove('isLoggedIn');
                await prefs.remove('userName');
                await prefs.remove('userEmail');

                if (!context.mounted) return;
                Navigator.pushAndRemoveUntil(
                  context,
                  MaterialPageRoute(builder: (context) => const LoginScreen()),
                      (route) => false,
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class ModuleTile extends StatelessWidget {
  final String title;
  final IconData icon;
  final Color color;
  final VoidCallback? onTapAction;

  const ModuleTile({
    super.key,
    required this.title,
    required this.icon,
    required this.color,
    this.onTapAction,
  });

  @override
  Widget build(BuildContext context) {
    bool isDark = Theme.of(context).brightness == Brightness.dark;

    return InkWell(
      onTap: onTapAction,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF1E293B) : Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0)),
          boxShadow: [
            BoxShadow(
              color: color.withValues(alpha: isDark ? 0.03 : 0.08),
              blurRadius: 15,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 36, color: color),
            ),
            const SizedBox(height: 12),
            Text(
              title,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 15,
                color: isDark ? Colors.white : const Color(0xFF334155),
              ),
            ),
          ],
        ),
      ),
    );
  }
}