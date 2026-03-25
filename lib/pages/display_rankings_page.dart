import 'package:flutter/material.dart';
import '../models/player_ranking_model.dart';
import '../services/api_service.dart';

class LeaderboardPage extends StatefulWidget {
  const LeaderboardPage({super.key});

  @override
  State<LeaderboardPage> createState() => _LeaderboardPageState();
}

class _LeaderboardPageState extends State<LeaderboardPage> {
  late Future<List<PlayerRanking>> _rankingsFuture;

  @override
  void initState() {
    super.initState();
    _loadRankings();
  }

  void _loadRankings() {
    setState(() {
      _rankingsFuture = ApiService.getTopHunters(); 
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Top 10 Monster Hunters", 
          style: TextStyle(fontWeight: FontWeight.bold)),
        centerTitle: true,
        elevation: 0,
      ),
      body: FutureBuilder<List<PlayerRanking>>(
        future: _rankingsFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(20.0),
                child: Text("Error: ${snapshot.error}", textAlign: TextAlign.center),
              ),
            );
          }

          final topPlayers = (snapshot.data ?? []).take(10).toList();

          if (topPlayers.isEmpty) {
            return const Center(child: Text("No rankings available yet."));
          }

          return RefreshIndicator(
            onRefresh: () async => _loadRankings(),
            child: ListView.builder(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(0, 10, 0, 20),
              itemCount: topPlayers.length,
              itemBuilder: (context, index) {
                final player = topPlayers[index];
                final rank = index + 1;
                return _buildRankTile(player, rank);
              },
            ),
          );
        },
      ),
    );
  }

  Widget _buildRankTile(PlayerRanking player, int rank) {
    Color rankColor = PlayerRanking.getRankColor(rank - 1);
    bool isTopThree = rank <= 3;

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      elevation: isTopThree ? 4 : 1,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        leading: Container(
          width: 45,
          height: 45,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: isTopThree ? rankColor : Colors.grey.shade200,
            shape: BoxShape.circle,
            border: isTopThree ? Border.all(color: Colors.white, width: 2) : null,
          ),
          child: Text(
            "$rank",
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 18,
              color: isTopThree ? Colors.white : Colors.grey.shade700,
            ),
          ),
        ),
        title: Text(
          player.playerName,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
        ),
        subtitle: Text("@${player.username}", 
          style: TextStyle(color: Colors.grey.shade600, fontSize: 13)),
        trailing: Container(
          width: 75, 
          padding: const EdgeInsets.all(4), 
          decoration: BoxDecoration(
            color: Colors.blue.withOpacity(0.1),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center, 
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                "${player.totalCatches}",
                style: const TextStyle(
                  fontSize: 18, 
                  height: 1.0, 
                  fontWeight: FontWeight.bold,
                  color: Colors.blueAccent,
                ),
              ),
              const SizedBox(height: 2),
              const Text(
                "CATCHES", 
                style: TextStyle(fontSize: 7, fontWeight: FontWeight.bold, letterSpacing: 0.5)
              ),
            ],
          ),
        ),
      ),
    );
  }
}