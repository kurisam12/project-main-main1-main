import 'package:flutter/material.dart';
import 'package:project_iwaq/services/mqtt_services.dart';
import 'package:provider/provider.dart';
import 'package:fl_chart/fl_chart.dart';
import 'dart:async';

class DetailScreen extends StatefulWidget {
  final String sensorType;
  const DetailScreen({super.key, required this.sensorType});

  @override
  State<DetailScreen> createState() => _DetailScreenState();
}

class _DetailScreenState extends State<DetailScreen> {
  // List untuk menyimpan titik grafik realtime
  List<FlSpot> spots = [];
  double xValue = 0;
  StreamSubscription? _subscription;

  // Konfigurasi Tampilan
  String title = "";
  String unit = "";
  Color color = Colors.blue;
  IconData icon = Icons.device_unknown;

  @override
  void initState() {
    super.initState();
    _setupSensorConfig();
    
    // Listen ke stream MQTT untuk mengisi grafik
    final mqttService = Provider.of<MqttService>(context, listen: false);
    _subscription = mqttService.dataStream.listen((data) {
      if (mounted) {
        _updateChart(data);
      }
    });
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }

  void _setupSensorConfig() {
    switch (widget.sensorType) {
      case 'temperature':
        title = 'Suhu Air'; unit = '°C'; color = Colors.red; icon = Icons.thermostat_rounded;
        break;
      case 'turbidity':
        title = 'Kekeruhan'; unit = 'PPM'; color = Colors.amber[700]!; icon = Icons.opacity_rounded;
        break;
      case 'water_level':
        title = 'Ketinggian Air'; unit = 'cm'; color = const Color(0xFF1E88E5); icon = Icons.water_damage_rounded;
        break;
    }
  }

  void _updateChart(Map<String, dynamic> data) {
    double val = 0.0;
    try {
      if (widget.sensorType == 'temperature') val = double.parse(data['suhu'].toString());
      if (widget.sensorType == 'turbidity') val = double.parse(data['tds'].toString());
      if (widget.sensorType == 'water_level') val = double.parse(data['tinggi'].toString());
    } catch (e) {
      val = 0.0;
    }

    setState(() {
      // Tambah titik baru
      spots.add(FlSpot(xValue, val));
      xValue++;

      // Batasi grafik hanya menampilkan 20 titik terakhir (biar berjalan)
      if (spots.length > 20) {
        spots.removeAt(0);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    // Ambil nilai terakhir untuk ditampilkan angka besar
    double lastValue = spots.isNotEmpty ? spots.last.y : 0.0;

    return Scaffold(
      backgroundColor: const Color(0xFFF7F9FC),
      appBar: AppBar(
        title: Text(title),
        elevation: 1,
        backgroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          children: [
            // KARTU ANGKA BESAR
            Card(
              elevation: 5,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              child: Container(
                padding: const EdgeInsets.all(30),
                width: double.infinity,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(20),
                  gradient: LinearGradient(
                    colors: [color.withOpacity(0.1), Colors.white],
                    begin: Alignment.topCenter, end: Alignment.bottomCenter,
                  ),
                ),
                child: Column(
                  children: [
                    Icon(icon, size: 60, color: color),
                    const SizedBox(height: 10),
                    Text(title, style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: color)),
                    const SizedBox(height: 10),
                    Text("${lastValue.toStringAsFixed(1)} $unit", 
                      style: TextStyle(fontSize: 48, fontWeight: FontWeight.w900, color: color)
                    ),
                    const SizedBox(height: 5),
                    const Text('Update: Realtime (MQTT)', style: TextStyle(color: Colors.black54, fontSize: 12)),
                  ],
                ),
              ),
            ),
            
            const SizedBox(height: 30),
            Align(
              alignment: Alignment.centerLeft,
              child: Text("Grafik Realtime (Live)", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.grey[700])),
            ),
            const SizedBox(height: 15),

            // KARTU GRAFIK BERJALAN
            Container(
              height: 300,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 10, offset: Offset(0,5))]
              ),
              child: spots.isEmpty 
                ? const Center(child: Text("Menunggu Data..."))
                : LineChart(
                    LineChartData(
                      gridData: FlGridData(show: true, drawVerticalLine: false),
                      titlesData: FlTitlesData(show: false), // Sembunyikan angka axis biar bersih
                      borderData: FlBorderData(show: false),
                      minX: spots.first.x,
                      maxX: spots.last.x,
                      minY: 0, // Bisa disesuaikan agar grafik tidak nempel bawah
                      // maxY: sesuaikan jika perlu fixed scale
                      lineBarsData: [
                        LineChartBarData(
                          spots: spots,
                          isCurved: true,
                          color: color,
                          barWidth: 4,
                          isStrokeCapRound: true,
                          dotData: const FlDotData(show: true), // Tampilkan titik
                          belowBarData: BarAreaData(
                            show: true,
                            gradient: LinearGradient(
                              colors: [color.withOpacity(0.3), color.withOpacity(0.0)],
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                            ),
                          ),
                        ),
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