import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:mqtt_client/mqtt_client.dart';
import 'package:mqtt_client/mqtt_server_client.dart';
import 'package:flutter/foundation.dart';

enum MqttConnectionStateApp { disconnected, connecting, connected, error }

class MqttService {
  // =============================================================
  // KONFIGURASI - PASTIKAN BENAR!
  // =============================================================
  final String _host = '46c07ead35344b0f922afcf0c3256f02.s1.eu.hivemq.cloud';
  final int _port = 8883; 
  
  // ⚠️ PENTING: Cek ulang username & password di HiveMQ Console
  final String _user = 'iwaq_connect';
  final String _pass = 'Iwaq_admin1';
  // =============================================================

  MqttServerClient? _client;

  final StreamController<Map<String, dynamic>> _dataController = StreamController.broadcast();
  Stream<Map<String, dynamic>> get dataStream => _dataController.stream;

  final ValueNotifier<MqttConnectionStateApp> connectionState = 
      ValueNotifier(MqttConnectionStateApp.disconnected);

  Map<String, dynamic> _lastData = {};
  Map<String, dynamic> getLastData() => _lastData;

  bool _isConnecting = false;

  Future<void> connect() async {
    if (_client?.connectionStatus?.state == MqttConnectionState.connected) return;
    if (_isConnecting) return;

    _isConnecting = true;
    connectionState.value = MqttConnectionStateApp.connecting;

    String id = 'iwaq_flutter_${DateTime.now().millisecondsSinceEpoch}';

    _client = MqttServerClient(_host, id);
    _client!.port = _port;
    
    // ========================================
    // SOLUSI 1: SSL/TLS Configuration
    // ========================================
    _client!.secure = true;
    
    // Buat SecurityContext baru dengan konfigurasi lengkap
    final context = SecurityContext(withTrustedRoots: true);
    
    // PENTING: Set protocols yang didukung
    context.setAlpnProtocols(['mqtt'], false);
    
    _client!.securityContext = context;
    _client!.onBadCertificate = (dynamic cert) => true;
    
    // ========================================
    // SOLUSI 2: Connection Settings
    // ========================================
    _client!.connectTimeoutPeriod = 15000; // 15 detik (lebih lama untuk EU server)
    _client!.keepAlivePeriod = 20; // 20 detik
    _client!.logging(on: kDebugMode);
    _client!.autoReconnect = false; // Matikan dulu untuk debugging
    _client!.setProtocolV311();
    
    _client!.onConnected = () {
      print('✅ MQTT: BERHASIL TERHUBUNG!');
      connectionState.value = MqttConnectionStateApp.connected;
      _isConnecting = false;
      _subscribe();
    };

    _client!.onDisconnected = () {
      print('❌ MQTT: Koneksi terputus');
      print('   Status: ${_client?.connectionStatus?.state}');
      print('   Return Code: ${_client?.connectionStatus?.returnCode}');
      connectionState.value = MqttConnectionStateApp.disconnected;
      _isConnecting = false;
    };

    // ========================================
    // SOLUSI 4: Connection Message Sederhana
    // ========================================
    final msg = MqttConnectMessage()
        .withClientIdentifier(id)
        .withWillQos(MqttQos.atMostOnce)
        .startClean()
        .keepAliveFor(20)
        .authenticateAs(_user, _pass); // Pindahkan ke akhir

    _client!.connectionMessage = msg;

    try {
      print('🚀 Menghubungkan ke $_host:$_port...');
      print('   Client ID: $id');
      print('   Username: $_user');
      
      await _client!.connect();
      
      if (_client?.connectionStatus?.state != MqttConnectionState.connected) {
        final rc = _client?.connectionStatus?.returnCode;
        throw Exception('Koneksi gagal. Return Code: $rc');
      }
      
    } on NoConnectionException catch (e) {
      print('💥 NoConnectionException: ${e.toString()}');
      print('   Kemungkinan: Kredensial salah atau firewall block');
      _handleConnectionError();
      
    } on SocketException catch (e) {
      print('💥 SocketException: ${e.message}');
      print('   Kemungkinan: Network error atau server unreachable');
      _handleConnectionError();
      
    } catch (e) {
      print('💥 Error tidak diketahui: $e');
      _handleConnectionError();
    }
  }

  void _handleConnectionError() {
    if (_client != null) {
      _client!.disconnect();
    }
    connectionState.value = MqttConnectionStateApp.error;
    _isConnecting = false;
  }

  void _subscribe() {
    const topic = 'iwaq/sensor';
    
    try {
      _client!.subscribe(topic, MqttQos.atMostOnce);
      print('📥 Subscribed: $topic');
      
      _client!.updates!.listen((event) {
        final rec = event[0].payload as MqttPublishMessage;
        final String payload = MqttPublishPayload.bytesToStringAsString(rec.payload.message);

        try {
          final data = jsonDecode(payload);
          _lastData = data;
          _dataController.add(data);
          print('📨 Data: $payload');
        } catch (e) {
          print('⚠️ Parse error: $e');
        }
      });
    } catch (e) {
      print('⚠️ Subscribe error: $e');
    }
  }

  void publish(String topic, String message) {
    if (_client?.connectionStatus?.state == MqttConnectionState.connected) {
      final builder = MqttClientPayloadBuilder();
      builder.addString(message);
      _client!.publishMessage(topic, MqttQos.atLeastOnce, builder.payload!);
      print("📤 Published: $message");
    } else {
      print("⚠️ Not connected");
      if (!_isConnecting) connect();
    }
  }
  
  void disconnect() {
    _client?.disconnect();
  }
  
  bool isConnected() {
    return _client?.connectionStatus?.state == MqttConnectionState.connected;
  }
  
  Future<void> reconnect() async {
    disconnect();
    await Future.delayed(Duration(seconds: 2));
    await connect();
  }
  
  void dispose() {
    _dataController.close();
    disconnect();
  }
}