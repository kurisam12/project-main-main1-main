import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:project_iwaq/services/data_services.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  late Future<List<SensorData>> _historyFuture;
  final PageController _pageController = PageController();
  int _currentPage = 0;

  // Filter Tanggal (Default: Hari Ini)
  DateTimeRange _selectedDateRange = DateTimeRange(
    start: DateTime.now(),
    end: DateTime.now(),
  );

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  void _refresh() {
    setState(() {
      _historyFuture = Provider.of<DataService>(context, listen: false).getHistory();
    });
  }

  // Fungsi Pilih Tanggal
  Future<void> _pickDateRange() async {
    final DateTime now = DateTime.now();
    final DateTimeRange? newRange = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2023),
      lastDate: now,
      initialDateRange: _selectedDateRange,
      builder: (context, child) {
        return Theme(
          data: ThemeData.light().copyWith(
            primaryColor: const Color(0xFF1E88E5),
            colorScheme: const ColorScheme.light(primary: Color(0xFF1E88E5)),
            buttonTheme: const ButtonThemeData(textTheme: ButtonTextTheme.primary),
          ),
          child: child!,
        );
      },
    );

    if (newRange != null) {
      setState(() {
        _selectedDateRange = newRange;
        _currentPage = 0;
        if (_pageController.hasClients) _pageController.jumpToPage(0);
      });
    }
  }

  String _formatDateRange() {
    final start = DateFormat('dd MMM').format(_selectedDateRange.start);
    final end = DateFormat('dd MMM').format(_selectedDateRange.end);
    if (start == end) return "Hari Ini ($start)";
    return "$start - $end";
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7F9FC),
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Riwayat Data', style: TextStyle(color: Colors.black87, fontWeight: FontWeight.bold, fontSize: 18)),
            Text(_formatDateRange(), style: const TextStyle(color: Colors.blue, fontSize: 12)),
          ],
        ),
        backgroundColor: Colors.white,
        elevation: 1,
        iconTheme: const IconThemeData(color: Colors.black87),
        actions: [
          IconButton(icon: const Icon(Icons.calendar_month), onPressed: _pickDateRange),
          IconButton(icon: const Icon(Icons.refresh), onPressed: _refresh),
        ],
      ),
      body: FutureBuilder<List<SensorData>>(
        future: _historyFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError || !snapshot.hasData || snapshot.data!.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.info_outline, color: Colors.grey, size: 50),
                  const SizedBox(height: 10),
                  Text(snapshot.hasError ? "Gagal Konek Laptop\n${snapshot.error}" : "Data Kosong"),
                  const SizedBox(height: 10),
                  ElevatedButton(onPressed: _refresh, child: const Text("Coba Lagi"))
                ],
              ),
            );
          }

          final allData = snapshot.data!;
          // Filter Lokal
          final filteredData = allData.where((item) {
            try {
              DateTime itemDate = DateTime.parse(item.waktu);
              DateTime date = DateTime(itemDate.year, itemDate.month, itemDate.day);
              DateTime start = DateTime(_selectedDateRange.start.year, _selectedDateRange.start.month, _selectedDateRange.start.day);
              DateTime end = DateTime(_selectedDateRange.end.year, _selectedDateRange.end.month, _selectedDateRange.end.day);
              return (date.isAtSameMomentAs(start) || date.isAfter(start)) && (date.isAtSameMomentAs(end) || date.isBefore(end));
            } catch (e) { return false; }
          }).toList();

          if (filteredData.isEmpty) return const Center(child: Text("Tidak ada data di tanggal ini."));

          // Pagination Logic (Per 10 Data)
          List<List<SensorData>> pages = [];
          for (var i = 0; i < filteredData.length; i += 10) {
            pages.add(filteredData.sublist(i, (i + 10 > filteredData.length) ? filteredData.length : i + 10));
          }

          return Column(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                color: Colors.white,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text("Total: ${filteredData.length}", style: const TextStyle(fontWeight: FontWeight.bold)),
                    Row(
                      children: const [
                        Icon(Icons.swap_vert, size: 16, color: Colors.grey),
                        Text(" Geser Atas/Bawah", style: TextStyle(fontSize: 12, color: Colors.grey)),
                      ],
                    ),
                    Text("${_currentPage + 1}/${pages.length}", style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.blue)),
                  ],
                ),
              ),
              Expanded(
                child: PageView.builder(
                  scrollDirection: Axis.vertical, // Scroll Vertikal agar tidak bentrok dengan Tab
                  controller: _pageController,
                  itemCount: pages.length,
                  onPageChanged: (i) => setState(() => _currentPage = i),
                  itemBuilder: (context, index) {
                    return _buildPageItem(pages[index], pages[index].reversed.toList());
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildPageItem(List<SensorData> listData, List<SensorData> chartData) {
    final tempSpots = chartData.asMap().entries.map((e) => FlSpot(e.key.toDouble(), e.value.temperature)).toList();
    final tdsSpots = chartData.asMap().entries.map((e) => FlSpot(e.key.toDouble(), e.value.turbidity)).toList();

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: listData.length,
            separatorBuilder: (ctx, i) => const Divider(height: 1),
            itemBuilder: (ctx, i) {
              final item = listData[i];
              return ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                title: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(item.waktu.split(' ').last, style: const TextStyle(fontWeight: FontWeight.bold)),
                    _valIcon(Icons.thermostat, "${item.temperature}°", Colors.red),
                    _valIcon(Icons.opacity, "${item.turbidity.toInt()}", Colors.amber),
                    _valIcon(Icons.water, "${item.waterLevel}", Colors.blue),
                  ],
                ),
                subtitle: Text("Pompa: ${item.isSystemOn ? 'ON' : 'OFF'}", style: TextStyle(color: item.isSystemOn ? Colors.green : Colors.grey)),
              );
            },
          ),
          const SizedBox(height: 20),
          const Text("Grafik Halaman Ini:", style: TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 10),
          _chart("Suhu", tempSpots, Colors.red),
          const SizedBox(height: 10),
          _chart("TDS", tdsSpots, Colors.amber),
          const SizedBox(height: 50),
        ],
      ),
    );
  }

  Widget _valIcon(IconData icon, String txt, Color c) => Row(children: [Icon(icon, size: 14, color: c), Text(txt, style: TextStyle(color: c, fontWeight: FontWeight.bold))]);

  Widget _chart(String title, List<FlSpot> spots, Color c) {
    return SizedBox(
      height: 100,
      child: LineChart(LineChartData(
        gridData: const FlGridData(show: false),
        titlesData: const FlTitlesData(show: false),
        borderData: FlBorderData(show: true, border: Border.all(color: Colors.grey.withOpacity(0.2))),
        lineBarsData: [LineChartBarData(spots: spots, isCurved: true, color: c, dotData: const FlDotData(show: true), barWidth: 2)],
      )),
    );
  }
}