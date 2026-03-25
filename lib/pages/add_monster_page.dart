import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:image_picker/image_picker.dart';
import 'package:latlong2/latlong.dart';
import '../services/api_service.dart';

class AddMonsterPage extends StatefulWidget {
  const AddMonsterPage({super.key});

  @override
  State<AddMonsterPage> createState() => _AddMonsterPageState();
}

class _AddMonsterPageState extends State<AddMonsterPage> {
  final _formKey = GlobalKey<FormState>();
  
  // Controllers
  final _nameController = TextEditingController();
  final _typeController = TextEditingController();
  final _radiusController = TextEditingController(text: '100');
  final _mapController = MapController();
  final _imagePicker = ImagePicker();

  // State
  LatLng _selectedPoint = const LatLng(15.144985, 120.588702);
  File? _selectedImage;
  bool _isLoading = false;
  String _loadingMessage = "";

  double get _radiusMeters => double.tryParse(_radiusController.text.trim()) ?? 100.0;

  @override
  void initState() {
    super.initState();
    _setInitialLocation();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _typeController.dispose();
    _radiusController.dispose();
    super.dispose();
  }

  // --- Logic Methods ---

  void _updateLoading(bool value, [String message = ""]) {
    if (!mounted) return;
    
    setState(() {
      _isLoading = value;
      _loadingMessage = message;
    });
  }

  Future<void> _setInitialLocation() async {
    _updateLoading(true, "Getting location...");
    try {
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }

      final position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );
      
      final currentPoint = LatLng(position.latitude, position.longitude);
      if (!mounted) return;

      setState(() => _selectedPoint = currentPoint);
      _mapController.move(currentPoint, 16);
    } catch (e) {
      _showSnackBar("Location error: $e");
    } finally {
      _updateLoading(false);
    }
  }

  Future<void> _handleImage(ImageSource source) async {
    try {
      final picked = await _imagePicker.pickImage(
        source: source,
        imageQuality: 50,
      );
      if (picked != null) {
        setState(() => _selectedImage = File(picked.path));
      }
    } catch (e) {
      _showSnackBar("Image error: $e");
    }
  }

  Future<void> _saveMonster() async {
    if (!_formKey.currentState!.validate()) return;

    _updateLoading(true, "Saving monster...");
    try {
      String? imageUrl;
      if (_selectedImage != null) {
        _updateLoading(true, "Uploading image...");
        imageUrl = await ApiService.uploadMonsterImage(_selectedImage!);
      }

      final result = await ApiService.addMonster(
        monsterName: _nameController.text.trim(),
        monsterType: _typeController.text.trim(),
        spawnLatitude: _selectedPoint.latitude,
        spawnLongitude: _selectedPoint.longitude,
        spawnRadiusMeters: _radiusMeters,
        pictureUrl: imageUrl,
      );

      if (result["success"] == true) {
        _showSnackBar("Monster added successfully!");
        _resetForm();
      } else {
        _showSnackBar(result["message"] ?? "Failed to save");
      }
    } catch (e) {
      _showSnackBar("Error: $e");
    } finally {
      _updateLoading(false);
    }
  }

  void _resetForm() {
    _nameController.clear();
    _typeController.clear();
    _radiusController.text = '100';
    setState(() => _selectedImage = null);
    _setInitialLocation();
  }

  void _showSnackBar(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  // --- UI Components ---

  InputDecoration _inputStyle(String label, IconData icon) {
    return InputDecoration(
      labelText: label,
      prefixIcon: Icon(icon),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      filled: true,
      fillColor: Colors.grey[50],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Create Monster"),
        centerTitle: true,
        actions: [
          IconButton(
            onPressed: _isLoading ? null : _setInitialLocation,
            icon: const Icon(Icons.my_location),
          ),
        ],
      ),
      body: Stack(
        children: [
          SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextFormField(
                    controller: _nameController,
                    decoration: _inputStyle("Monster Name", Icons.pets),
                    validator: (v) => v!.isEmpty ? "Required" : null,
                  ),
                  const SizedBox(height: 15),
                  TextFormField(
                    controller: _typeController,
                    decoration: _inputStyle("Monster Type", Icons.category),
                    validator: (v) => v!.isEmpty ? "Required" : null,
                  ),
                  const SizedBox(height: 15),
                  TextFormField(
                    controller: _radiusController,
                    keyboardType: TextInputType.number,
                    decoration: _inputStyle("Spawn Radius (m)", Icons.radar),
                    onChanged: (_) => setState(() {}),
                  ),
                  const SizedBox(height: 25),
                  
                  // Map Section
                  const Text("Spawn Location", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                  const SizedBox(height: 10),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(15),
                    child: Container(
                      height: 300,
                      decoration: BoxDecoration(border: Border.all(color: Colors.grey.shade300)),
                      child: FlutterMap(
                        mapController: _mapController,
                        options: MapOptions(
                          initialCenter: _selectedPoint,
                          initialZoom: 15,
                          onTap: (_, point) => setState(() => _selectedPoint = point),
                        ),
                        children: [
                          TileLayer(
                            urlTemplate: "https://tile.openstreetmap.org/{z}/{x}/{y}.png",
                            // Use a unique name to avoid being blocked by OSM servers
                            userAgentPackageName: 'com.mypocketmonster.adet_finals',
                          ),
                          // Standard attribution required by OpenStreetMap
                          const RichAttributionWidget(
                            attributions: [
                              TextSourceAttribution(
                                '© OpenStreetMap contributors',
                                // Note: You may need to import 'package:url_launcher/url_launcher.dart'
                              ),
                            ],
                          ),
                          CircleLayer(
                            circles: [
                              CircleMarker(
                                point: _selectedPoint,
                                radius: _radiusMeters,
                                useRadiusInMeter: true,
                                color: Colors.blue.withOpacity(0.15),
                                borderColor: Colors.blue,
                                borderStrokeWidth: 2,
                              ),
                            ],
                          ),
                          MarkerLayer(
                            markers: [
                              Marker(
                                point: _selectedPoint,
                                width: 40,
                                height: 40,
                                child: const Icon(Icons.location_on, color: Colors.red, size: 40),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  
                  // Image Preview
                  if (_selectedImage != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 15),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: Image.file(_selectedImage!, height: 200, width: double.infinity, fit: BoxFit.cover),
                      ),
                    ),

                  // Buttons
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: _isLoading ? null : () => _handleImage(ImageSource.camera),
                          icon: const Icon(Icons.camera_alt),
                          label: const Text("Camera"),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: _isLoading ? null : () => _handleImage(ImageSource.gallery),
                          icon: const Icon(Icons.photo_library),
                          label: const Text("Gallery"),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    height: 55,
                    child: FilledButton(
                      onPressed: _isLoading ? null : _saveMonster,
                      child: const Text("SAVE MONSTER", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                    ),
                  ),
                ],
              ),
            ),
          ),
          
          // Loading Overlay
          if (_isLoading)
            Container(
              color: Colors.black45,
              child: Center(
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(20.0),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const CircularProgressIndicator(),
                        const SizedBox(height: 15),
                        Text(_loadingMessage),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}