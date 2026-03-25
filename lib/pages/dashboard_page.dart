import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart'; // Required for GPS
import '../models/monster.dart';            // Required for Monster objects
import '../services/api_service.dart';     // Required for Scanning API
import 'add_monster_page.dart';
import 'display_rankings_page.dart';        // Ensure this matches your filename
import 'map_page.dart';
import 'catch_monster_page.dart';
import 'edit_monsters_page.dart';
import 'delete_monster_page.dart';

class DashboardPage extends StatelessWidget {
  final String username;
  final String playerId;

  const DashboardPage({super.key, required this.username, required this.playerId});

  // Helper function to navigate
  void _navigateTo(BuildContext context, Widget page) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => page),
    );
  }

  // Helper to show messages safely
  void _showMsg(BuildContext context, String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), behavior: SnackBarBehavior.floating),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Monster Hub', style: TextStyle(fontWeight: FontWeight.bold)),
        centerTitle: true,
        backgroundColor: Colors.transparent,
        elevation: 0,
        foregroundColor: colorScheme.onSurface,
      ),
      drawer: _buildDrawer(context, colorScheme),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 10),
              _buildHeader(colorScheme), 
              const SizedBox(height: 24),
              const Text(
                "Quick Actions",
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),
              Expanded(
                child: GridView.count(
                  crossAxisCount: 2,
                  crossAxisSpacing: 16,
                  mainAxisSpacing: 16,
                  children: [
                    // ACTION 1: ADD MONSTER
                    _DashboardCard(
                      icon: Icons.add_moderator,
                      label: "Add Monsters",
                      color: Colors.orange,
                      onTap: () => _navigateTo(context, const AddMonsterPage()),
                    ),

                    // ACTION 2: CATCH MONSTER (With GPS Scanning Logic)
                    _DashboardCard(
                      icon: Icons.catching_pokemon,
                      label: "Catch Monsters",
                      color: Colors.redAccent,
                      onTap: () async {
                        _showMsg(context, "Scanning for nearby monsters...");
                        
                        try {
                          // 1. Get current GPS position
                          Position pos = await Geolocator.getCurrentPosition(
                            desiredAccuracy: LocationAccuracy.high
                          );
                          
                          // 2. Perform the local distance scan
                          List<Monster> nearby = await ApiService.getNearbyMonsters(pos.latitude, pos.longitude);

                          if (!context.mounted) return;

                          if (nearby.isEmpty) {
                            _showMsg(context, "No monsters detected in your immediate area!");
                          } else {
                            // 3. Navigate to the Catch Page with the closest monster
                            final caughtId = await Navigator.push<int>(
                              context,
                              MaterialPageRoute(
                                builder: (context) => CatchMonsterPage(
                                  monster: nearby.first, 
                                  playerId: playerId,
                                ),
                              ),
                            );

                            // If they caught it, you might want to show a success message on return
                            if (caughtId != null && context.mounted) {
                              _showMsg(context, "Great job! Monster added to collection.");
                            }
                          }
                        } catch (e) {
                          debugPrint("Scan Error: $e");
                          if (context.mounted) _showMsg(context, "Scanning failed. Check GPS permissions.");
                        }
                      },
                    ),

                    _DashboardCard(
                      icon: Icons.auto_fix_high,
                      label: "Edit Monsters",
                      color: Colors.blue,
                      onTap: () => _navigateTo(context, const EditMonstersPage()),
                    ),
                    _DashboardCard(
                      icon: Icons.delete_sweep,
                      label: "Delete Monsters",
                      color: Colors.blueGrey,
                      onTap: () => _navigateTo(context, const DeleteMonsterPage()),
                    ),
                    _DashboardCard(
                      icon: Icons.emoji_events,
                      label: "Top Hunters",
                      color: Colors.amber,
                      onTap: () => _navigateTo(context, const LeaderboardPage()),
                    ),
                    _DashboardCard(
                      icon: Icons.explore,
                      label: "Monster Map",
                      color: Colors.green,
                      onTap: () => _navigateTo(context, MapPage(playerId: playerId)),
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

  // --- UI COMPONENT: HEADER ---
  Widget _buildHeader(ColorScheme colorScheme) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: LinearGradient(
          colors: [colorScheme.primary, colorScheme.secondary],
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.auto_awesome, color: Colors.white, size: 30),
          const SizedBox(height: 12),
          Text(
            "Welcome, $username!",
            style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold),
          ),
          const Text("What is your mission today?", style: TextStyle(color: Colors.white70)),
        ],
      ),
    );
  }

  // --- UI COMPONENT: DRAWER ---
  Widget _buildDrawer(BuildContext context, ColorScheme colorScheme) {
    return Drawer(
      child: Column(
        children: [
          UserAccountsDrawerHeader(
            accountName: Text(username),
            accountEmail: const Text("Trainer Rank: Pro"),
            currentAccountPicture: const CircleAvatar(child: Icon(Icons.person)),
          ),
          ListTile(
            leading: const Icon(Icons.logout),
            title: const Text("Logout"),
            onTap: () => Navigator.pushReplacementNamed(context, '/login'),
          )
        ],
      ),
    );
  }
}

// --- UI COMPONENT: DASHBOARD CARD ---
class _DashboardCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _DashboardCard({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 0,
      color: color.withOpacity(0.1),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 40, color: color),
            const SizedBox(height: 8),
            Text(label, style: const TextStyle(fontWeight: FontWeight.bold)),
          ],
        ),
      ),
    );
  }
}