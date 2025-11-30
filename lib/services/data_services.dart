import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class SensorData {
  final String waktu;
  final double suhu, tds, tinggi;
  final String pIsi, pKuras;

  SensorData({required this.waktu, required this.suhu, required this.tds, required this.tinggi, required this.pIsi, required this.pKuras});

  double get temperature => suhu;
  double get turbidity => tds;
  double get waterLevel => tinggi;
  bool get isSystemOn => (pIsi == "ON" || pKuras == "ON");

  factory SensorData.fromJson(Map<String, dynamic> json) {
    return SensorData(
      waktu: json['waktu']?.toString() ?? '',
      suhu: double.tryParse(json['suhu'].toString()) ?? 0.0,
      tds: double.tryParse(json['tds'].toString()) ?? 0.0,
      tinggi: double.tryParse(json['tinggi_air'].toString()) ?? 0.0,
      pIsi: json['status_pompa_isi'] ?? 'OFF',
      pKuras: json['status_pompa_kuras'] ?? 'OFF',
    );
  }
}

class DataService {
  Future<String> _getBaseUrl() async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    String ip = prefs.getString('server_ip') ?? '192.168.1.10'; // GANTI IP DISINI UTK DEFAULT
    return 'http://$ip/iWAQ/api.php';
  }

  Future<List<SensorData>> getHistory() async {
    try {
      String url = await _getBaseUrl();
      // TIMEOUT 3 DETIK (Anti Waiting Lama)
      final response = await http.get(Uri.parse(url)).timeout(
        const Duration(seconds: 3),
        onTimeout: () => http.Response('Error: Timeout', 408),
      );

      if (response.statusCode == 200) {
        List<dynamic> listJson = jsonDecode(response.body);
        return listJson.map((e) => SensorData.fromJson(e)).toList();
      } else {
        return [];
      }
    } catch (e) {
      return [];
    }
  }
}