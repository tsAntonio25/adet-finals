import 'dart:convert';
import 'dart:io';
import 'package:geolocator/geolocator.dart';

import 'package:http/http.dart' as http;
import 'package:adet_finals/models/monster.dart';
import '../models/player_ranking_model.dart'; 

class ApiService {
  static const String baseUrl = "http://3.107.46.135/haumonsters";

  static Future<Map<String, dynamic>> addMonster({
    required String monsterName,
    required String monsterType,
    required double spawnLatitude,
    required double spawnLongitude,
    required double spawnRadiusMeters,
    String? pictureUrl,
  }) async {
    final response = await http.post(
      Uri.parse("$baseUrl/add_monster.php"),
      headers: {"Content-Type": "application/json"},
      body: jsonEncode({
        "monster_name": monsterName,
        "monster_type": monsterType,
        "spawn_latitude": spawnLatitude,
        "spawn_longitude": spawnLongitude,
        "spawn_radius_meters": spawnRadiusMeters,
        "picture_url": pictureUrl ?? "",
      }),
    );

    if (response.body.isEmpty) {
      throw Exception("Server returned empty response");
    }

    return jsonDecode(response.body);
  }

  static Future<List<Monster>> getMonsters() async {
    final response = await http.get(Uri.parse("$baseUrl/get_monsters.php"));

    if (response.body.isEmpty) {
      throw Exception("Server returned empty response");
    }

    final Map<String, dynamic> data = jsonDecode(response.body);
    if (data["success"] == true) {
      final List list = data["data"] ?? [];
      return list.map((e) => Monster.fromJson(e)).toList();
    } else {
      throw Exception(data["message"] ?? "Failed to load monsters");
    }
  }

  static Future<String?> uploadMonsterImage(File imageFile) async {
    final request = http.MultipartRequest(
      'POST',
      Uri.parse("$baseUrl/upload_monster_image.php"),
    );
    request.files.add(
      await http.MultipartFile.fromPath('image', imageFile.path),
    );

    final streamedResponse = await request.send();
    final response = await http.Response.fromStream(streamedResponse);

    if (response.body.isEmpty) {
      throw Exception("Server returned empty response");
    }

    final trimmed = response.body.trim();
    if (!trimmed.startsWith('{') && !trimmed.startsWith('[')) {
      throw Exception("Server did not return JSON. Response: ${response.body}");
    }

    final data = jsonDecode(trimmed);
    if (data["success"] == true) {
      return data["image_url"];
    } else {
      throw Exception(data["message"] ?? "Image upload failed");
    }
  }

  static Future<Map<String, dynamic>> updateMonster({
    required int monsterId,
    required String monsterName,
    required String monsterType,
    required double spawnLatitude,
    required double spawnLongitude,
    required double spawnRadiusMeters,
    String? pictureUrl,
  }) async {
    final response = await http.post(
      Uri.parse("$baseUrl/update_monster.php"),
      headers: {"Content-Type": "application/json"},
      body: jsonEncode({
        "monster_id": monsterId,
        "monster_name": monsterName,
        "monster_type": monsterType,
        "spawn_latitude": spawnLatitude,
        "spawn_longitude": spawnLongitude,
        "spawn_radius_meters": spawnRadiusMeters,
        "picture_url": pictureUrl ?? "",
      }),
    );
    if (response.body.isEmpty) {
      throw Exception("Server returned empty response");
    }
    return jsonDecode(response.body);
  }

  static Future<Map<String, dynamic>> deleteMonster({
    required int monsterId,
    }) async {
      final response = await http.post(
        Uri.parse("$baseUrl/delete_monster.php"),
        headers: {"Content-Type": "application/json"},
        body: jsonEncode({
          "monster_id": monsterId,
        }),
      );

      if (response.body.isEmpty) {
        throw Exception("Server returned empty response");
      }

      final data = jsonDecode(response.body);
      
      if (data["success"] == true) {
        return data;
      } else {
        throw Exception(data["message"] ?? "Failed to delete monster");
      }
    }

  static Future<List<Monster>> getNearbyMonsters(double userLat, double userLng) async {
    // 1. Fetch the full list using your existing logic
    final allMonsters = await getMonsters();

    // 2. Filter the list locally based on distance
    List<Monster> nearby = allMonsters.where((monster) {
      double distance = Geolocator.distanceBetween(
        userLat,
        userLng,
        monster.spawnLatitude,
        monster.spawnLongitude,
      );
      
      // Only keep monsters if the user is inside their spawn radius
      return distance <= monster.spawnRadiusMeters;
    }).toList();

    // 3. Sort by proximity (closest monster first)
    nearby.sort((a, b) {
      double distA = Geolocator.distanceBetween(userLat, userLng, a.spawnLatitude, a.spawnLongitude);
      double distB = Geolocator.distanceBetween(userLat, userLng, b.spawnLatitude, b.spawnLongitude);
      return distA.compareTo(distB);
    });

    return nearby;
  }

 // FOR YOUR USER REGISTRATION
  static Future<Map<String, dynamic>> register(
      String playerName, String username, String password) async {
    final response = await http.post(
      Uri.parse("$baseUrl/add_player.php"), // add_player
      headers: {"Content-Type": "application/json"},
      body: jsonEncode({
        "player_name": playerName,
        "username": username,
        "password": password,
      }),
    );
    return jsonDecode(response.body);
  }

  // LOGIN
  static Future<Map<String, dynamic>> login(String username, String password) async {
    try {
      final response = await http.post(
        Uri.parse("$baseUrl/login_player.php"), // login_player
        headers: {"Content-Type": "application/json"},
        body: jsonEncode({
          "username": username,
          "password": password,
        }),
      );

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        return {"status": "error", "message": "Server error"};
      }
    } catch (e) {
      return {"status": "error", "message": e.toString()};
    }
  }


  // FOR YOUR MONSTER CATCHES
  static Future<Map<String, dynamic>> addMonsterCatch({
  required String playerId,
  required String monsterId,
  required String locationId,
  required double latitude,
  required double longitude,
}) async {
  try {
    // DEBUG: Check what the function received
    print("DEBUG: addMonsterCatch called with playerId: '$playerId'");

    final int parsedPlayerId = int.tryParse(playerId.trim()) ?? 0;
    final int parsedMonsterId = int.tryParse(monsterId.trim()) ?? 0;

    // IF PARSED ID IS 0, something is wrong with the data being passed
    if (parsedPlayerId == 0) {
      print("CRITICAL ERROR: playerId '$playerId' could not be parsed to an Integer!");
    }

    final response = await http.post(
      Uri.parse("$baseUrl/catch_monster.php"),
      headers: {"Content-Type": "application/json"},
      body: jsonEncode({
        "player_id": parsedPlayerId,
        "monster_id": parsedMonsterId,
        "location_id": 1, // Keep as 1 for database stability
        "latitude": double.parse(latitude.toStringAsFixed(7)),
        "longitude": double.parse(longitude.toStringAsFixed(7)),
      }),
    );

    if (response.statusCode == 200) {
      final result = jsonDecode(response.body);
      print("SERVER RESPONSE: $result");
      return result;
    } else {
      return {"success": false, "message": "Server Error: ${response.statusCode}"};
    }
  } catch (e) {
    return {"success": false, "message": "Connection Error: $e"};
  }
}
  
  //FOR YOUR TOP MONSTER HUNTERS
  static Future<List<PlayerRanking>> getTopHunters() async {
    try {
      final response = await http.get(
        Uri.parse("$baseUrl/get_player_rankings.php"),
      );

      if (response.statusCode == 200) {
        final Map<String, dynamic> responseData = jsonDecode(response.body);
        
        // Match the PHP: "success" => true
        if (responseData["success"] == true) {
          // Match the PHP: "data" => $rankings
          final List list = responseData["data"] ?? [];
          return list.map((e) => PlayerRanking.fromJson(e)).toList();
        } else {
          // Match the PHP: "message" => $e->getMessage()
          throw Exception(responseData["message"] ?? "Failed to load rankings");
        }
      } else {
        throw Exception("Server Error: ${response.statusCode}");
      }
    } catch (e) {
      throw Exception("Connection Error: $e");
    }
  }

  // GET USERS
  static Future<List> getUsers() async {
    try {
      final response = await http.get(Uri.parse("$baseUrl/get_players.php")); // get_players
      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        return [];
      }
    } catch (e) {
      return [];
    }
  }

}
