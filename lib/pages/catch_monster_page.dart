import 'dart:async';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:adet_finals/models/monster.dart';
import 'package:adet_finals/services/api_service.dart';

class CatchMonsterPage extends StatefulWidget {
  final Monster? monster;
  final String playerId;

  const CatchMonsterPage({super.key, this.monster, required this.playerId});

  @override
  State<CatchMonsterPage> createState() => _CatchMonsterPageState();
}

class _CatchMonsterPageState extends State<CatchMonsterPage> {
  Monster? _activeMonster;
  bool _isScanning = true;
  double _distanceInMeters = double.infinity;
  StreamSubscription<Position>? _positionStream;
  Position? _lastKnownPosition; 
  bool _isCatching = false;

  @override
  void initState() {
    super.initState();
    if (widget.monster != null) {
      _activeMonster = widget.monster;
      _isScanning = false;
      _startLocationTracking();
    } else {
      _scanForNearestMonster();
    }
  }

  Future<void> _scanForNearestMonster() async {
    setState(() => _isScanning = true);
    try {
      Position pos = await Geolocator.getCurrentPosition(
          desiredAccuracy: LocationAccuracy.high);

      List<Monster> allMonsters = await ApiService.getMonsters();
      List<Monster> nearbyMonsters = [];

      for (var monster in allMonsters) {
        double distance = Geolocator.distanceBetween(
          pos.latitude,
          pos.longitude,
          monster.spawnLatitude,
          monster.spawnLongitude,
        );

        if (distance <= monster.spawnRadiusMeters) {
          nearbyMonsters.add(monster);
        }
      }

      if (nearbyMonsters.isNotEmpty && mounted) {
        nearbyMonsters.sort((a, b) {
          double distA = Geolocator.distanceBetween(
              pos.latitude, pos.longitude, a.spawnLatitude, a.spawnLongitude);
          double distB = Geolocator.distanceBetween(
              pos.latitude, pos.longitude, b.spawnLatitude, b.spawnLongitude);
          return distA.compareTo(distB);
        });

        setState(() {
          _activeMonster = nearbyMonsters.first;
          _isScanning = false;
        });
        _startLocationTracking();
      } else {
        _showError("No monsters in your immediate radius!");
        if (mounted) Navigator.pop(context);
      }
    } catch (e) {
      _showError("Scanning failed: $e");
      if (mounted) Navigator.pop(context);
    }
  }

  void _startLocationTracking() {
    _positionStream = Geolocator.getPositionStream(
            locationSettings: const LocationSettings(accuracy: LocationAccuracy.high))
        .listen((Position position) {
      _lastKnownPosition = position; 
      if (_activeMonster != null) {
        final dist = Geolocator.distanceBetween(
          position.latitude,
          position.longitude,
          _activeMonster!.spawnLatitude,
          _activeMonster!.spawnLongitude,
        );
        if (mounted) setState(() => _distanceInMeters = dist);
      }
    });
  }

  Future<void> _handleCatch() async {
    
    if (_distanceInMeters > (_activeMonster?.spawnRadiusMeters ?? 50)) {
      _showError("Too far away! Get closer to catch it.");
      return;
    }

    if (_lastKnownPosition == null) {
      _showError("Waiting for GPS signal...");
      return;
    }

    setState(() => _isCatching = true);
    
    try {
      final result = await ApiService.addMonsterCatch(
        playerId: widget.playerId,
        monsterId: _activeMonster!.monsterId.toString(),
        locationId: "1",
        latitude: _lastKnownPosition!.latitude,
        longitude: _lastKnownPosition!.longitude,
      );

      print("DEBUG SERVER RESPONSE: $result");

      if (mounted) {
        if (result['success'] == true || result['status'] == 'success') {
          _showSuccess("You caught ${_activeMonster?.monsterName}!");
          
          await Future.delayed(const Duration(seconds: 1));
          
          if (mounted) Navigator.pop(context, _activeMonster?.monsterId); 
        } else {
          _showError(result['message'] ?? "Catch failed on server.");
        }
      }
    } catch (e) {
      _showError("Connection error: $e");
    } finally {
      if (mounted) setState(() => _isCatching = false);
    }
  }

  void _showError(String m) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m), backgroundColor: Colors.red));
  }

  void _showSuccess(String m) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m), backgroundColor: Colors.green));
  }

  @override
  void dispose() {
    _positionStream?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_isScanning) {
      return const Scaffold(
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              CircularProgressIndicator(),
              SizedBox(height: 20),
              Text("Calibrating Radar...", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
            ],
          ),
        ),
      );
    }

    final bool isDistanceValid = _distanceInMeters != double.infinity;
    final String displayDistance = isDistanceValid ? "${_distanceInMeters.toInt()}m" : "Calculating...";

    return Scaffold(
      appBar: AppBar(title: Text("Encounter: ${_activeMonster?.monsterName}")),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              height: 200, width: 200,
              decoration: BoxDecoration(
                color: Colors.grey,
                shape: BoxShape.circle,
                border: Border.all(color: Colors.redAccent, width: 4),
              ),
              child: const Icon(Icons.pets, size: 100, color: Colors.redAccent),
            ),
            const SizedBox(height: 30),
            Text(
              _activeMonster?.monsterName ?? "Unknown",
              style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
            ),
            Text(
              "Type: ${_activeMonster?.monsterType}",
              style: const TextStyle(fontSize: 18, color: Colors.grey),
            ),
            const SizedBox(height: 20),
            Card(
              elevation: 4,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                child: Text(
                  "Distance: $displayDistance",
                  style: TextStyle(
                    fontSize: 22, 
                    fontWeight: FontWeight.bold,
                    color: _distanceInMeters < 20 ? Colors.green : Colors.orange
                  ),
                ),
              ),
            ),
            const SizedBox(height: 40),
            SizedBox(
              width: 200, height: 60,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.redAccent,
                  shape: const StadiumBorder(),
                ),
                onPressed: _isCatching ? null : _handleCatch,
                child: _isCatching 
                  ? const CircularProgressIndicator(color: Colors.white)
                  : const Text("THROW BALL", style: TextStyle(fontSize: 18, color: Colors.white)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}