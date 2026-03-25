import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:image_picker/image_picker.dart';
import 'package:latlong2/latlong.dart';
import 'package:adet_finals/models/monster.dart';
import '../services/api_service.dart';

class EditMonsterPage extends StatefulWidget {
  final Monster monster;
  const EditMonsterPage({super.key, required this.monster});

  @override
  State<EditMonsterPage> createState() => _EditMonsterPageState();
}

class _EditMonsterPageState extends State<EditMonsterPage> {
  final _formKey = GlobalKey<FormState>();
  
  // Controllers
  late final TextEditingController _nameController;
  late final TextEditingController _typeController;
  late final TextEditingController _radiusController;
  final MapController _mapController = MapController();
  final ImagePicker _imagePicker = ImagePicker();

  // State
  late LatLng _selectedPoint;
  File? _selectedImage;
  String? _currentPictureUrl;
  bool _isLoading = false;
  String _loadingStatus = "";

  double get _radiusMeters => double.tryParse(_radiusController.text.trim()) ?? 100.0;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.monster.monsterName);
    _typeController = TextEditingController(text: widget.monster.monsterType);
    _radiusController = TextEditingController(text: widget.monster.spawnRadiusMeters.toStringAsFixed(2));
    _selectedPoint = LatLng(widget.monster.spawnLatitude, widget.monster.spawnLongitude);
    _currentPictureUrl = widget.monster.pictureUrl;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _typeController.dispose();
    _radiusController.dispose();
    super.dispose();
  }

  // --- Logic Methods ---

  void _setLoading(bool value, [String status = ""]) {
    setState(() {
      _isLoading = value;
      _loadingStatus = status;
    });
  }

  Future<void> _handleImage(ImageSource source) async {
    try {
      final picked = await _imagePicker.pickImage(source: source, imageQuality: 50);
      if (picked != null) {
        setState(() => _selectedImage = File(picked.path));
      }
    } catch (e) {
      _showError("Image Error: $e");
    }
  }

  Future<void> _updateMonster() async {
    if (!_formKey.currentState!.validate()) return;

    _setLoading(true, "Updating records...");
    try {
      String? finalUrl = _currentPictureUrl;
      
      if (_selectedImage != null) {
        _setLoading(true, "Uploading new image...");
        finalUrl = await ApiService.uploadMonsterImage(_selectedImage!);
      }

      final result = await ApiService.updateMonster(
        monsterId: widget.monster.monsterId,
        monsterName: _nameController.text.trim(),
        monsterType: _typeController.text.trim(),
        spawnLatitude: _selectedPoint.latitude,
        spawnLongitude: _selectedPoint.longitude,
        spawnRadiusMeters: _radiusMeters,
        pictureUrl: finalUrl,
      );

      if (result["success"] == true) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Monster updated!")));
        Navigator.pop(context, true);
      }
    } catch (e) {
      _showError("Update failed: $e");
    } finally {
      _setLoading(false);
    }
  }

  void _showError(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg), backgroundColor: Colors.redAccent));
  }

  // --- UI Components ---

  InputDecoration _fieldStyle(String label, IconData icon) {
    return InputDecoration(
      labelText: label,
      prefixIcon: Icon(icon),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      filled: true,
      fillColor: Colors.blueGrey.withOpacity(0.05),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Edit Monster Details")),
      body: Stack(
        children: [
          SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Form(
              key: _formKey,
              child: Column(
                children: [
                  TextFormField(controller: _nameController, decoration: _fieldStyle("Name", Icons.edit_note)),
                  const SizedBox(height: 15),
                  TextFormField(controller: _typeController, decoration: _fieldStyle("Class/Type", Icons.fingerprint)),
                  const SizedBox(height: 15),
                  TextFormField(
                    controller: _radiusController,
                    keyboardType: TextInputType.number,
                    decoration: _fieldStyle("Spawn Radius (m)", Icons.radar),
                    onChanged: (_) => setState(() {}),
                  ),
                  const SizedBox(height: 20),
                  
                  // Map Preview
                  ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: SizedBox(
                      height: 250,
                      child: FlutterMap(
                        mapController: _mapController,
                        options: MapOptions(
                          initialCenter: _selectedPoint,
                          initialZoom: 15,
                          onTap: (_, p) => setState(() => _selectedPoint = p),
                        ),
                        children: [
                          TileLayer(urlTemplate: "https://tile.openstreetmap.org/{z}/{x}/{y}.png"),
                          CircleLayer(circles: [
                            CircleMarker(
                              point: _selectedPoint, 
                              radius: _radiusMeters, 
                              useRadiusInMeter: true,
                              color: Colors.blue.withOpacity(0.1), 
                              borderColor: Colors.blue, 
                              borderStrokeWidth: 2,
                            )
                          ]),
                          MarkerLayer(markers: [
                            Marker(point: _selectedPoint, child: const Icon(Icons.location_on, color: Colors.red, size: 40)),
                          ]),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  
                  // Image Section
                  _buildImagePreview(),
                  
                  const SizedBox(height: 15),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => _handleImage(ImageSource.camera),
                          icon: const Icon(Icons.camera_alt),
                          label: const Text("New Photo"),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => _handleImage(ImageSource.gallery),
                          icon: const Icon(Icons.photo_library),
                          label: const Text("Gallery"),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 30),
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton(
                      onPressed: _isLoading ? null : _updateMonster,
                      style: ElevatedButton.styleFrom(shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                      child: const Text("CONFIRM CHANGES", style: TextStyle(fontWeight: FontWeight.bold)),
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (_isLoading) _buildLoadingOverlay(),
        ],
      ),
    );
  }

  Widget _buildImagePreview() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text("Monster Appearance", style: TextStyle(fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: _selectedImage != null
              ? Image.file(_selectedImage!, height: 180, width: double.infinity, fit: BoxFit.cover)
              : (_currentPictureUrl != null && _currentPictureUrl!.isNotEmpty)
                  ? Image.network(_currentPictureUrl!, height: 180, width: double.infinity, fit: BoxFit.cover)
                  : Container(height: 100, color: Colors.grey, child: const Center(child: Icon(Icons.image_not_supported))),
        ),
      ],
    );
  }

  Widget _buildLoadingOverlay() {
    return Container(
      color: Colors.black54,
      child: Center(
        child: Card(
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const CircularProgressIndicator(),
                const SizedBox(height: 16),
                Text(_loadingStatus),
              ],
            ),
          ),
        ),
      ),
    );
  }
}