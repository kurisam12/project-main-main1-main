import 'package:flutter/material.dart';
import 'package:project_iwaq/services/auth_services.dart';
import 'package:project_iwaq/services/mqtt_services.dart'; 
import 'package:provider/provider.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:project_iwaq/screen/detail_screen.dart';
import 'package:project_iwaq/screen/history_screen.dart';
import 'package:project_iwaq/screen/setting_screen.dart';

// --- Widget Kustom Sensor Card ---
class SensorCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String value; 
  final Color color;
  final VoidCallback onTap;

  const SensorCard({
    super.key,
    required this.icon,
    required this.title,
    required this.value,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: color.withOpacity(0.1),
              spreadRadius: 2,
              blurRadius: 10,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [color.withOpacity(0.2), color.withOpacity(0.05)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(icon, color: color, size: 24),
                ),
                Text("Detail >", style: TextStyle(fontSize: 10, color: Colors.grey[400]))
              ],
            ),
            const SizedBox(height: 10),
            Text(
              value, 
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
            Text(
              title,
              style: TextStyle(
                fontSize: 14,
                color: Colors.grey[600],
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _selectedIndex = 0;
  late PageController _pageController; 

  @override
  void initState() {
    super.initState();
    _pageController = PageController(initialPage: _selectedIndex);
    
    // Inisialisasi MQTT saat aplikasi dibuka
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final mqttService = Provider.of<MqttService>(context, listen: false);
      mqttService.connect();
    });
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _onItemTapped(int index) {
    setState(() {
      _selectedIndex = index;
    });
    _pageController.animateToPage(
      index,
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeInOut,
    );
  }

  void _onPageChanged(int index) {
    setState(() {
      _selectedIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7F9FC),
      
      body: PageView(
        controller: _pageController,
        onPageChanged: _onPageChanged,
        physics: const BouncingScrollPhysics(),
        children: const [
          HomeContent(),    // Index 0
          SettingScreen(),  // Index 1
          HistoryScreen(),  // Index 2
        ],
      ),

      bottomNavigationBar: BottomNavigationBar(
        backgroundColor: Colors.white,
        currentIndex: _selectedIndex, 
        onTap: _onItemTapped,        
        type: BottomNavigationBarType.fixed,
        selectedItemColor: const Color(0xFF1E88E5),
        unselectedItemColor: Colors.grey[400],
        showSelectedLabels: true, 
        showUnselectedLabels: true,
        elevation: 10,
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.home_outlined),
            activeIcon: Icon(Icons.home),
            label: 'Home',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.settings_outlined),
            activeIcon: Icon(Icons.settings),
            label: 'Setting',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.bar_chart_outlined),
            activeIcon: Icon(Icons.bar_chart),
            label: 'Riwayat',
          ),
        ],
      ),
    );
  }
}

class HomeContent extends StatelessWidget {
  const HomeContent({super.key});

  @override
  Widget build(BuildContext context) {
    final user = Provider.of<User?>(context);
    final authService = Provider.of<AuthService>(context, listen: false);
    final mqttService = Provider.of<MqttService>(context); 

    // Konfirmasi Logout
    void confirmLogout() {
      showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
          title: const Row(
            children: [
              Icon(Icons.logout, color: Colors.red),
              SizedBox(width: 10),
              Text("Konfirmasi Keluar"),
            ],
          ),
          content: const Text("Apakah Anda yakin ingin logout?"),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(), 
              child: const Text("Batal", style: TextStyle(color: Colors.grey)),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
              onPressed: () {
                Navigator.of(ctx).pop(); 
                mqttService.disconnect(); // Putus koneksi MQTT
                authService.signOut(); // Logout Firebase
              },
              child: const Text("Ya, Keluar", style: TextStyle(color: Colors.white)),
            ),
          ],
        ),
      );
    }

    Widget buildAppBar() {
      String displayName = user?.email?.split('@').first ?? 'User';
      displayName = displayName.substring(0, 1).toUpperCase() + displayName.substring(1);

      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                IconButton(
                  icon: const Icon(Icons.logout, size: 28, color: Colors.grey),
                  onPressed: confirmLogout, 
                  tooltip: "Logout Akun",
                ),
                Image.asset(
                  'assets/2.png',
                  height: 40,
                  width: 40,
                  errorBuilder: (context, error, stack) => const Icon(Icons.water_drop, size: 40, color: Color(0xFF1E88E5)),
                ),
              ],
            ),
            const SizedBox(height: 20),
            Text(
              'Hello $displayName',
              style: const TextStyle(fontSize: 30, fontWeight: FontWeight.bold),
            ),
            const Text(
              'Monitoring Kualitas Air Realtime',
              style: TextStyle(fontSize: 16, color: Colors.black54),
            ),
            const SizedBox(height: 20),
          ],
        ),
      );
    }

    void navigateToDetail(String type) {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => DetailScreen(sensorType: type)),
      );
    }

    return StreamBuilder<Map<String, dynamic>>(
      stream: mqttService.dataStream,
      initialData: const {
        "suhu": 0, "tds": 0, "tinggi": 0, 
        "p_isi": "OFF", "p_kuras": "OFF", "mode": "WAITING"
      },
      builder: (context, snapshot) {
        final data = snapshot.data ?? {};
        
        final double suhu = double.tryParse(data['suhu'].toString()) ?? 0.0;
        final double tds = double.tryParse(data['tds'].toString()) ?? 0.0;
        final double tinggi = double.tryParse(data['tinggi'].toString()) ?? 0.0;
        final String mode = data['mode'] ?? 'AUTO';
        
        final bool isSystemOn = mode == 'AUTO' || mode == 'SIMULASI';

        return SafeArea(
          // FITUR SWIPE TO REFRESH (Reconnect MQTT)
          child: RefreshIndicator(
            onRefresh: () async {
              print("User swipe refresh... Reconnecting MQTT");
              // Paksa konek ulang jika macet
              await mqttService.connect();
              // Tunggu sebentar untuk efek visual
              await Future.delayed(const Duration(seconds: 1));
            },
            color: const Color(0xFF1E88E5),
            child: SingleChildScrollView(
              // Physics ini WAJIB agar bisa di-swipe walau kontennya sedikit
              physics: const AlwaysScrollableScrollPhysics(), 
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  buildAppBar(),

                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                    child: Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: isSystemOn ? const Color(0xFFDCEAF5) : const Color(0xFFF0F0F0),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: isSystemOn ? const Color(0xFF1E88E5) : Colors.grey,
                        ),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Mode Operasi',
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                  color: isSystemOn ? const Color(0xFF1E88E5) : Colors.black87,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                mode, 
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  color: mode == 'SIMULASI' ? Colors.red : (isSystemOn ? const Color(0xFF1E88E5) : Colors.black54),
                                ),
                              ),
                            ],
                          ),
                          // Indikator Status Koneksi
                          ValueListenableBuilder<MqttConnectionStateApp>(
                            valueListenable: mqttService.connectionState,
                            builder: (context, state, child) {
                              Color iconColor;
                              IconData iconData;
                              
                              switch(state) {
                                case MqttConnectionStateApp.connected:
                                  iconColor = Colors.green;
                                  iconData = Icons.wifi;
                                  break;
                                case MqttConnectionStateApp.connecting:
                                  iconColor = Colors.orange;
                                  iconData = Icons.wifi_protected_setup;
                                  break;
                                default:
                                  iconColor = Colors.red;
                                  iconData = Icons.wifi_off;
                              }
                              
                              return Icon(iconData, color: iconColor, size: 30);
                            }
                          ),
                        ],
                      ),
                    ),
                  ),

                  const Padding(
                    padding: EdgeInsets.fromLTRB(20, 20, 20, 10),
                    child: Text(
                      'Data Realtime Sensor',
                      style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                    ),
                  ),

                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: GridView.count(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      crossAxisCount: 2,
                      crossAxisSpacing: 15,
                      mainAxisSpacing: 15,
                      childAspectRatio: 1.1,
                      children: [
                        SensorCard(
                          icon: Icons.thermostat_rounded,
                          title: 'Suhu Air',
                          value: "$suhu °C",
                          color: Colors.red,
                          onTap: () => navigateToDetail('temperature'),
                        ),
                        SensorCard(
                          icon: Icons.opacity_rounded,
                          title: 'Kekeruhan',
                          value: "$tds ppm",
                          color: Colors.amber[700]!,
                          onTap: () => navigateToDetail('turbidity'),
                        ),
                        SensorCard(
                          icon: Icons.water_damage_rounded,
                          title: 'Ketinggian Air',
                          value: "$tinggi cm",
                          color: const Color(0xFF1E88E5),
                          onTap: () => navigateToDetail('water_level'),
                        ),
                        Container(
                          padding: const EdgeInsets.all(15),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(20),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.grey.withOpacity(0.1),
                                spreadRadius: 2, blurRadius: 10, offset: const Offset(0, 5),
                              ),
                            ],
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text("Pompa Status", style: TextStyle(color: Colors.grey, fontWeight: FontWeight.bold)),
                              const SizedBox(height: 5),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  const Text("ISI:", style: TextStyle(color: Colors.black87)),
                                  Text(data['p_isi'] ?? 'OFF', style: TextStyle(fontWeight: FontWeight.bold, color: data['p_isi']=='ON'?Colors.green:Colors.red)),
                                ],
                              ),
                              const Divider(),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  const Text("KURAS:", style: TextStyle(color: Colors.black87)),
                                  Text(data['p_kuras'] ?? 'OFF', style: TextStyle(fontWeight: FontWeight.bold, color: data['p_kuras']=='ON'?Colors.green:Colors.red)),
                                ],
                              ),
                            ],
                          ),
                        )
                      ],
                    ),
                  ),

                  const SizedBox(height: 50),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}