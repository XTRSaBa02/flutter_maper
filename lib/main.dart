import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:geolocator/geolocator.dart';

void main() => runApp(const MyApp());

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'แผนที่งงๆ',
      theme: ThemeData(useMaterial3: true, colorSchemeSeed: Colors.green),
      home: const MapScreen(),
    );
  }
}

class MapScreen extends StatefulWidget {
  const MapScreen({super.key});

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> {
  final MapController _mapController = MapController();
  LatLng _currentPosition = const LatLng(13.7563, 100.5018); // พิกัดเริ่มต้น กรุงเทพฯ
  double _accuracy = 0.0; // เก็บค่าความแม่นยำ (เมตร)
  bool _isCustomLayer = false; // สถานะการสลับ Layer แผนที่
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _determinePosition(); // เรียกฟังก์ชันดึงตำแหน่งเมื่อเริ่มแอป
  }

  /// ฟังก์ชันสำหรับตรวจสอบสิทธิ์และดึงตำแหน่งปัจจุบันพร้อมค่า Accuracy
  Future<void> _determinePosition() async {
    setState(() => _isLoading = true);
    
    bool serviceEnabled;
    LocationPermission permission;

    // 1. ตรวจสอบการเปิด GPS
    serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      setState(() => _isLoading = false);
      return;
    }

    // 2. ตรวจสอบสิทธิ์การเข้าถึงตำแหน่ง
    permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        setState(() => _isLoading = false);
        return;
      }
    }

    // 3. ดึงพิกัดปัจจุบัน
    Position position = await Geolocator.getCurrentPosition();
    
    setState(() {
      _currentPosition = LatLng(position.latitude, position.longitude);
      _accuracy = position.accuracy; // บันทึกค่า accuracy จากเซนเซอร์
      _isLoading = false;
    });

    // เลื่อนแผนที่ไปยังตำแหน่งที่ได้
    _mapController.move(_currentPosition, 16.0);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('แผนที่งงๆ'),
        actions: [
          // ปุ่มสลับรูปแบบแผนที่ (Custom Layer)
          IconButton(
            icon: Icon(_isCustomLayer ? Icons.map : Icons.layers),
            onPressed: () => setState(() => _isCustomLayer = !_isCustomLayer),
            tooltip: 'Change Map Layer',
          ),
        ],
      ),
      body: Stack(
        children: [
          FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter: _currentPosition,
              initialZoom: 15.0,
            ),
            children: [
              // ชั้นแผนที่: สลับระหว่าง Standard OSM กับ OpenTopoMap (แบบภูมิประเทศ)
              TileLayer(
                urlTemplate: _isCustomLayer
                    ? 'https://{s}.tile.opentopomap.org/{z}/{x}/{y}.png'
                    : 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'com.example.app',
              ),
              
              // ชั้นวงกลม: แสดงรัศมี Accuracy (สีฟ้าโปร่งแสง)
              CircleLayer(
                circles: [
                  CircleMarker(
                    point: _currentPosition,
                    radius: _accuracy, // ใช้ค่า accuracy ที่ได้จาก GPS (หน่วยเป็นเมตร)
                    useRadiusInMeter: true, // บังคับให้ขนาดวงกลมสัมพันธ์กับมาตราส่วนแผนที่
                    color: Colors.blue.withOpacity(0.2),
                    borderColor: Colors.blue.withOpacity(0.5),
                    borderStrokeWidth: 2,
                  ),
                ],
              ),

              // ชั้นหมุด: แสดงตำแหน่งผู้ใช้
              MarkerLayer(
                markers: [
                  Marker(
                    point: _currentPosition,
                    width: 80,
                    height: 80,
                    child: const Icon(
                      Icons.location_history,
                      color: Colors.red,
                      size: 40, 
                    ),
                  ),
                ],
              ),
            ],
          ),

          // ส่วนแสดงผลพิกัดข้อความ (Lat/Long) ด้านล่าง
          Align(
            alignment: Alignment.bottomCenter,
            child: Container(
              margin: const EdgeInsets.all(20),
              padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 20),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.9),
                borderRadius: BorderRadius.circular(15),
                boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 10)],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'พิกัด: ${_currentPosition.latitude.toStringAsFixed(6)}, ${_currentPosition.longitude.toStringAsFixed(6)}',
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                  ),
                  Text(
                    'ความแม่นยำ: +/- ${_accuracy.toStringAsFixed(1)} เมตร',
                    style: TextStyle(color: Colors.grey[700], fontSize: 14),
                  ),
                ],
              ),
            ),
          ),
          
          if (_isLoading)
            const Center(child: CircularProgressIndicator()),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _determinePosition,
        child: const Icon(Icons.my_location),
      ),
    );
  }
}