import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:geolocator/geolocator.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:torch_light/torch_light.dart';
import 'package:adet_finals/models/monster.dart';
import 'package:adet_finals/pages/catch_monster_page.dart';
import '../services/api_service.dart';

class MapPage extends StatefulWidget {
  final String playerId;

  const MapPage({super.key, required this.playerId});

  @override
  State<MapPage> createState() => _MapPageState();
}

class _MapPageState extends State<MapPage> {
  final MapController _mapController = MapController();
  final AudioPlayer _audioPlayer = AudioPlayer();

  // --- GEOFENCE SETTINGS ---
  // Coordinates from your OSM image for Fiesta Communities Porac II-A
  final LatLng _zoneCenter = const LatLng(15.11497, 120.56081);
  final double _zoneRadius = 400.0; // Radius in meters to cover the subdivision

  List<Monster> _allMonsters = [];
  LatLng? _currentLocation;
  StreamSubscription<Position>? _positionStream;
  final Set<int> _detectedMonsterIds = {};
  final Set<int> _caughtMonsterIds = {};
  Monster? _nearbyTarget;

  @override
  void initState() {
    super.initState();
    _initScanner();
  }

  // Helper to check if player is inside the allowed subdivision
  bool _isPlayerInZone(LatLng playerLoc) {
    final distance = Geolocator.distanceBetween(
      playerLoc.latitude,
      playerLoc.longitude,
      _zoneCenter.latitude,
      _zoneCenter.longitude,
    );
    return distance <= _zoneRadius;
  }

  Future<void> _initScanner() async {
    try {
      final monsters = await ApiService.getMonsters();
      if (mounted) setState(() => _allMonsters = monsters);
    } catch (e) {
      debugPrint("API Error: $e");
    }

    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }

    try {
      Position startPos = await Geolocator.getCurrentPosition();
      final startLatLng = LatLng(startPos.latitude, startPos.longitude);

      if (mounted) {
        setState(() => _currentLocation = startLatLng);
        _mapController.move(startLatLng, 15);
      }
    } catch (e) {
      debugPrint("Initial Location Error: $e");
    }

    _positionStream = Geolocator.getPositionStream(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        distanceFilter: 5,
      ),
    ).listen((Position position) {
      final newPoint = LatLng(position.latitude, position.longitude);
      if (mounted) {
        setState(() => _currentLocation = newPoint);
        _checkNearbyMonsters(newPoint);
      }
    });
  }

  void _checkNearbyMonsters(LatLng userLoc) {
    // 1. Only allow monster detection if player is inside Fiesta Communities
    if (!_isPlayerInZone(userLoc)) {
      if (mounted) setState(() => _nearbyTarget = null);
      return;
    }

    Monster? foundInside;
    final availableMonsters = _allMonsters.where(
      (m) => !_caughtMonsterIds.contains(m.monsterId),
    );

    for (var monster in availableMonsters) {
      final distance = Geolocator.distanceBetween(
        userLoc.latitude,
        userLoc.longitude,
        monster.spawnLatitude,
        monster.spawnLongitude,
      );

      if (distance <= monster.spawnRadiusMeters) {
        foundInside = monster;
        if (!_detectedMonsterIds.contains(monster.monsterId)) {
          _triggerDetectionEffects(monster);
        }
      } else if (distance > monster.spawnRadiusMeters + 15) {
        _detectedMonsterIds.remove(monster.monsterId);
      }
    }

    if (mounted) setState(() => _nearbyTarget = foundInside);
  }

  Future<void> _triggerDetectionEffects(Monster monster) async {
    _detectedMonsterIds.add(monster.monsterId);
    try {
      await _audioPlayer.play(AssetSource('sounds/alarm.mp3'));
      await TorchLight.enableTorch();
      Timer(const Duration(seconds: 3), () async {
        try { await TorchLight.disableTorch(); } catch (_) {}
      });
    } catch (e) {
      debugPrint("Effects Error: $e");
    }
  }

  @override
  void dispose() {
    _positionStream?.cancel();
    _audioPlayer.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final activeMarkers = _allMonsters
        .where((m) => !_caughtMonsterIds.contains(m.monsterId))
        .toList();

    return Scaffold(
      appBar: AppBar(title: const Text("Fiesta Communities Radar")),
      body: Stack(
        children: [
          _currentLocation == null
              ? const Center(child: CircularProgressIndicator())
              : FlutterMap(
                  mapController: _mapController,
                  options: MapOptions(
                    initialCenter: _currentLocation!,
                    initialZoom: 15,
                  ),
                  children: [
                    // --- LAYER 1: GRAYSCALE MAP ---
                    ColorFiltered(
                      colorFilter: const ColorFilter.matrix([
                        0.2126, 0.7152, 0.0722, 0, 0,
                        0.2126, 0.7152, 0.0722, 0, 0,
                        0.2126, 0.7152, 0.0722, 0, 0,
                        0,      0,      0,      1, 0,
                      ]),
                      child: TileLayer(
                        urlTemplate: 'https://{s}.basemaps.cartocdn.com/rastertiles/voyager/{z}/{x}/{y}{r}.png',
                        subdomains: const ['a', 'b', 'c', 'd'],
                        userAgentPackageName: 'com.mypocketmonster.adet_finals',
                      ),
                    ),

                    // --- LAYER 2: THE COLORED ACTIVE ZONE ---
                    CircleLayer(
                      circles: [
                        CircleMarker(
                          point: _zoneCenter,
                          radius: _zoneRadius,
                          useRadiusInMeter: true,
                          color: Colors.green.withOpacity(0.15),
                          borderColor: Colors.green.withOpacity(0.5),
                          borderStrokeWidth: 3,
                        ),
                      ],
                    ),

                    // --- LAYER 3: COLORED MARKERS ---
                    MarkerLayer(
                      markers: [
                        ...activeMarkers.map(
                          (m) => Marker(
                            point: LatLng(m.spawnLatitude, m.spawnLongitude),
                            width: 40, height: 40,
                            child: const Icon(Icons.pets, color: Colors.redAccent, size: 25),
                          ),
                        ),
                        Marker(
                          point: _currentLocation!,
                          width: 50, height: 50,
                          child: const Icon(Icons.navigation, color: Colors.blue, size: 35),
                        ),
                      ],
                    ),
                  ],
                ),

          // --- UI: OUT OF BOUNDS WARNING ---
          if (_currentLocation != null && !_isPlayerInZone(_currentLocation!))
            Container(
              color: Colors.black54,
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              child: const Text(
                "OUTSIDE PLAY AREA: RETURN TO FIESTA COMMUNITIES",
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
              ),
            ),

          // --- UI: CATCH BUTTON ---
          if (_nearbyTarget != null)
            Positioned(
              bottom: 30, left: 20, right: 20,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.red,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
                ),
                onPressed: () async {
                  final caughtMonsterId = await Navigator.push<int>(
                    context,
                    MaterialPageRoute(
                      builder: (context) => CatchMonsterPage(
                        monster: _nearbyTarget,
                        playerId: widget.playerId,
                      ),
                    ),
                  );

                  if (caughtMonsterId != null && mounted) {
                    setState(() {
                      _caughtMonsterIds.add(caughtMonsterId);
                      _nearbyTarget = null;
                    });
                  }
                },
                icon: const Icon(Icons.catching_pokemon, size: 28),
                label: Text(
                  "CATCH ${_nearbyTarget!.monsterName.toUpperCase()}!",
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
              ),
            ),
        ],
      ),
    );
  }
}