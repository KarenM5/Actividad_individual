import 'dart:io' show Platform;
import 'package:flutter/material.dart';
import 'package:sensors_plus/sensors_plus.dart';
import 'package:geolocator/geolocator.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:google_fonts/google_fonts.dart';

void main() {
  runApp(const SensorApp());
}

class SensorApp extends StatefulWidget {
  const SensorApp({super.key});

  @override
  State<SensorApp> createState() => _SensorAppState();
}

class _SensorAppState extends State<SensorApp> {
  String _accelData = "Sin datos";
  String _gyroData = "Sin datos";
  String _location = "Deshabilitado";
  List<String> _bluetoothDevices = ["Deshabilitado"];
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _loadSensors();
  }

  Future<void> _loadSensors() async {
    setState(() => _loading = true);

    // Acelerómetro
    accelerometerEvents.listen((event) {
      setState(() {
        _accelData =
            "x: ${event.x.toStringAsFixed(2)}, y: ${event.y.toStringAsFixed(2)}, z: ${event.z.toStringAsFixed(2)}";
      });
    });

    // Giroscopio
    gyroscopeEvents.listen((event) {
      setState(() {
        _gyroData =
            "x: ${event.x.toStringAsFixed(2)}, y: ${event.y.toStringAsFixed(2)}, z: ${event.z.toStringAsFixed(2)}";
      });
    });

    // GPS
    if (!kIsWeb) {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        setState(() => _location = "GPS deshabilitado");
      } else {
        LocationPermission permission = await Geolocator.checkPermission();
        if (permission == LocationPermission.denied) {
          permission = await Geolocator.requestPermission();
        }

        if (permission == LocationPermission.denied ||
            permission == LocationPermission.deniedForever) {
          setState(() => _location = "Permisos de GPS denegados");
        } else {
          Position position = await Geolocator.getCurrentPosition();
          setState(() {
            _location =
                "Lat: ${position.latitude.toStringAsFixed(4)}, Lng: ${position.longitude.toStringAsFixed(4)}";
          });
        }
      }
    } else {
      setState(() => _location = "No disponible en Web");
    }

    // Bluetooth (actualizado para flutter_blue_plus 1.36.8)
    if (!kIsWeb && (Platform.isAndroid || Platform.isIOS)) {
      // Espera a que el adaptador esté encendido
      await FlutterBluePlus.adapterState.firstWhere(
        (state) => state == BluetoothAdapterState.on,
      );

      // Inicia el escaneo
      await FlutterBluePlus.startScan(timeout: const Duration(seconds: 4));

      // Escucha los resultados
      FlutterBluePlus.scanResults.listen((results) {
        setState(() {
          _bluetoothDevices = results.isEmpty
              ? ["Sin dispositivos cercanos"]
              : results
                    .map(
                      (r) => r.device.platformName.isNotEmpty
                          ? r.device.platformName
                          : r.device.remoteId.str,
                    )
                    .toList();
        });
      });

      // Espera y detiene el escaneo
      await Future.delayed(const Duration(seconds: 4));
      await FlutterBluePlus.stopScan();
    } else {
      setState(() => _bluetoothDevices = ["Deshabilitado (Web)"]);
    }
    setState(() => _loading = false);
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        textTheme: GoogleFonts.poppinsTextTheme(),
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.teal),
        useMaterial3: true,
      ),
      home: Scaffold(
        extendBodyBehindAppBar: true,
        appBar: AppBar(
          title: const Text("🌐 Sensores del dispositivo"),
          centerTitle: true,
          backgroundColor: Colors.transparent,
          elevation: 0,
        ),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: _loading ? null : _loadSensors,
          label: Row(
            children: [
              const Icon(Icons.refresh_rounded),
              const SizedBox(width: 6),
              Text(_loading ? "Actualizando..." : "Actualizar"),
            ],
          ),
          backgroundColor: Colors.teal,
        ),
        body: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [Color(0xFFB2DFDB), Color(0xFFE0F2F1)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
          child: _loading
              ? const Center(
                  child: CircularProgressIndicator(color: Colors.teal),
                )
              : ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    const SizedBox(height: 80),
                    _buildHeader(),
                    const SizedBox(height: 20),
                    SensorCard(
                      title: "Acelerómetro",
                      icon: Icons.sensors,
                      content: _accelData,
                      color: Colors.teal.shade400,
                      active: _accelData != "Sin datos",
                    ),
                    SensorCard(
                      title: "Giroscopio",
                      icon: Icons.rotate_90_degrees_ccw,
                      content: _gyroData,
                      color: Colors.green.shade400,
                      active: _gyroData != "Sin datos",
                    ),
                    SensorCard(
                      title: "GPS",
                      icon: Icons.location_on,
                      content: _location,
                      color: Colors.blue.shade400,
                      active: !_location.contains("Deshabilitado"),
                    ),
                    SensorCard(
                      title: "Bluetooth",
                      icon: Icons.bluetooth,
                      content: _bluetoothDevices.join("\n"),
                      color: Colors.indigo.shade400,
                      active: !_bluetoothDevices.first.contains(
                        "Deshabilitado",
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Column(
      children: [
        const Icon(Icons.smartphone, size: 80, color: Colors.teal),
        const SizedBox(height: 10),
        Text(
          "Centro de Sensores",
          style: GoogleFonts.poppins(
            fontSize: 26,
            fontWeight: FontWeight.bold,
            color: Colors.teal.shade800,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          "Visualiza y prueba los sensores de tu dispositivo",
          textAlign: TextAlign.center,
          style: GoogleFonts.poppins(fontSize: 15, color: Colors.grey.shade700),
        ),
      ],
    );
  }
}

class SensorCard extends StatelessWidget {
  final String title;
  final String content;
  final IconData icon;
  final Color color;
  final bool active;

  const SensorCard({
    super.key,
    required this.title,
    required this.content,
    required this.icon,
    required this.color,
    required this.active,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 500),
      curve: Curves.easeInOut,
      child: Card(
        elevation: 5,
        color: Colors.white.withOpacity(0.95),
        margin: const EdgeInsets.symmetric(vertical: 10),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: Padding(
          padding: const EdgeInsets.all(18.0),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, size: 45, color: active ? color : Colors.grey),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: GoogleFonts.poppins(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: active ? color : Colors.grey,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      content,
                      style: GoogleFonts.poppins(
                        fontSize: 15,
                        color: active ? Colors.black87 : Colors.grey.shade600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
