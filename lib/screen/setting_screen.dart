import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:project_iwaq/services/mqtt_services.dart';
import 'dart:async';

class SettingScreen extends StatefulWidget {
  const SettingScreen({super.key});

  @override
  State<SettingScreen> createState() => _SettingScreenState();
}

class _SettingScreenState extends State<SettingScreen> {
  final Color primaryColor = const Color(0xFF1E88E5);

  // State Lokal (Kontrol Jari)
  bool _switchMasuk = false;
  bool _switchKeluar = false;
  double _sliderTds = 600;
  double _sliderWadah = 13.5;

  // State Server (Laporan Alat)
  String _statusMasukServer = "...";
  String _statusKeluarServer = "...";
  String _statusTdsServer = "...";
  String _statusWadahServer = "...";

  StreamSubscription? _mqttSubscription;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final mqttService = Provider.of<MqttService>(context, listen: false);
      
      if (mqttService.getLastData().isNotEmpty) {
        _syncData(mqttService.getLastData());
      }

      _mqttSubscription = mqttService.dataStream.listen((data) {
        if (mounted) {
          setState(() {
            _statusMasukServer = (data['p_isi'] == 'ON') ? "Aktif" : "Mati";
            _statusKeluarServer = (data['p_kuras'] == 'ON') ? "Aktif" : "Mati";
            _statusTdsServer = "${data['set_tds'] ?? '...'}";
            _statusWadahServer = "${data['set_wadah'] ?? '...'}";
          });
        }
      });
    });
  }

  void _syncData(Map<String, dynamic> data) {
    setState(() {
      if (data.containsKey('p_isi')) _switchMasuk = (data['p_isi'] == 'ON');
      if (data.containsKey('p_kuras')) _switchKeluar = (data['p_kuras'] == 'ON');
      if (data.containsKey('set_tds')) _sliderTds = double.tryParse(data['set_tds'].toString()) ?? 600;
      if (data.containsKey('set_wadah')) _sliderWadah = double.tryParse(data['set_wadah'].toString()) ?? 13.5;
      
      _statusMasukServer = _switchMasuk ? "Aktif" : "Mati";
      _statusKeluarServer = _switchKeluar ? "Aktif" : "Mati";
      _statusTdsServer = "$_sliderTds";
      _statusWadahServer = "$_sliderWadah";
    });
  }

  @override
  void dispose() {
    _mqttSubscription?.cancel();
    super.dispose();
  }

  void _sendCommand(String cmd) {
    Provider.of<MqttService>(context, listen: false).publish('iwaq/kontrol', cmd);
  }

  void _sendSetting(String type, String val) {
    Provider.of<MqttService>(context, listen: false).publish('iwaq/setting', 'SET_$type:$val');
  }

  // --- UI ---
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7F9FC),
      appBar: AppBar(
        title: const Text("Pengaturan Sistem", style: TextStyle(color: Colors.black87, fontWeight: FontWeight.bold)),
        backgroundColor: Colors.white,
        elevation: 1,
        iconTheme: const IconThemeData(color: Colors.black87),
        actions: [
          IconButton(icon: const Icon(Icons.refresh, color: Colors.green), onPressed: () => _sendCommand("SIM_NORMAL")),
          IconButton(icon: const Icon(Icons.warning, color: Colors.red), onPressed: () => _sendCommand("SIM_KERUH"))
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _btn("MODE OTOMATIS (AUTO)", Colors.blue, () {
              _sendCommand("AUTO");
              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Mode Auto Aktif")));
            }),
            const SizedBox(height: 20),
            const Text("Kontrol Manual", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.black54)),
            
            _switchCard("Pompa Masuk", _statusMasukServer, _switchMasuk, Icons.input_rounded, (val) {
              setState(() => _switchMasuk = val);
              _sendCommand(val ? "ISI_ON" : "ISI_OFF");
            }),
            const SizedBox(height: 15),
            _switchCard("Pompa Keluar", _statusKeluarServer, _switchKeluar, Icons.output_rounded, (val) {
              setState(() => _switchKeluar = val);
              _sendCommand(val ? "KURAS_ON" : "KURAS_OFF");
            }),

            const SizedBox(height: 30),
            const Text("Kalibrasi", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.black54)),

            _sliderCard("Batas Kekeruhan", "$_statusTdsServer ppm", _sliderTds, 0, 1000, "NTU", (val) => setState(() => _sliderTds = val), (val) {
              _confirm("Simpan Batas TDS?", "Ubah ke ${val.toInt()} ppm?", () => _sendSetting("TDS", val.toInt().toString()));
            }),
            const SizedBox(height: 15),
            _sliderCard("Tinggi Wadah", "$_statusWadahServer cm", _sliderWadah, 0, 50, "cm", (val) => setState(() => _sliderWadah = val), (val) {
              _confirm("Simpan Tinggi?", "Ubah ke ${val.toStringAsFixed(1)} cm?", () => _sendSetting("TINGGI", val.toStringAsFixed(1)));
            }),
          ],
        ),
      ),
    );
  }

  Widget _btn(String label, Color bg, VoidCallback onTap) {
    return SizedBox(width: double.infinity, child: ElevatedButton(style: ElevatedButton.styleFrom(backgroundColor: bg, padding: const EdgeInsets.all(15)), onPressed: onTap, child: Text(label, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold))));
  }

  Widget _switchCard(String label, String status, bool val, IconData icon, Function(bool) onChange) {
    return Container(
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
      padding: const EdgeInsets.all(15),
      child: Row(children: [
        Icon(icon, color: val ? primaryColor : Colors.grey),
        const SizedBox(width: 15),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(label, style: const TextStyle(fontWeight: FontWeight.bold)),
          Text("Alat: $status", style: TextStyle(fontSize: 12, color: status == "Aktif" ? Colors.green : Colors.grey))
        ])),
        Switch(value: val, onChanged: onChange, activeColor: primaryColor)
      ]),
    );
  }

  Widget _sliderCard(String title, String serverVal, double val, double min, double max, String unit, Function(double) onChange, Function(double) onEnd) {
    return Container(
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
      padding: const EdgeInsets.all(20),
      child: Column(children: [
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
          Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
            Text("${val.toInt()} $unit", style: TextStyle(fontWeight: FontWeight.bold, color: primaryColor)),
            Text("Alat: $serverVal", style: const TextStyle(fontSize: 10, color: Colors.grey))
          ])
        ]),
        Slider(value: val, min: min, max: max, divisions: 100, activeColor: primaryColor, onChanged: onChange, onChangeEnd: onEnd)
      ]),
    );
  }

  void _confirm(String title, String msg, VoidCallback onYes) {
    showDialog(context: context, builder: (ctx) => AlertDialog(title: Text(title), content: Text(msg), actions: [
      TextButton(onPressed: () => Navigator.pop(ctx), child: const Text("Batal")),
      ElevatedButton(onPressed: () { Navigator.pop(ctx); onYes(); }, child: const Text("Simpan"))
    ]));
  }
}