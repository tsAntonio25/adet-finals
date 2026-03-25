import 'package:flutter/material.dart';

class PlayerRanking {
  final int playerId;
  final String playerName;
  final String username;
  final int totalCatches;

  PlayerRanking({
    required this.playerId,
    required this.playerName,
    required this.username,
    required this.totalCatches,
  });

  factory PlayerRanking.fromJson(Map<String, dynamic> json) {
    return PlayerRanking(
      playerId: int.tryParse(json['player_id'].toString()) ?? 0,
      
      playerName: json['player_name']?.toString() ?? 'Unknown Player',
      
      username: json['username']?.toString() ?? 'Unknown',

      totalCatches: int.tryParse(json['catch_count'].toString()) ?? 0,
    );
  }

  static Color getRankColor(int index) {
    if (index == 0) return const Color(0xFFFFD700); 
    if (index == 1) return const Color(0xFFC0C0C0); 
    if (index == 2) return const Color(0xFFCD7F32); 
    return Colors.blueGrey.withOpacity(0.2);
  }
}