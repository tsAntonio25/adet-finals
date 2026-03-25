import 'package:flutter/material.dart';
import 'package:adet_finals/models/monster.dart';
import '../services/api_service.dart';
import 'edit_monster_page.dart';

class EditMonstersPage extends StatefulWidget {
  const EditMonstersPage({super.key});

  @override
  State<EditMonstersPage> createState() => _EditMonstersPageState();
}

class _EditMonstersPageState extends State<EditMonstersPage> {
  late Future<List<Monster>> _monstersFuture;

  @override
  void initState() {
    super.initState();
    _loadMonsters();
  }

  void _loadMonsters() {
    setState(() {
      _monstersFuture = ApiService.getMonsters();
    });
  }

  Future<void> _refresh() async {
    _loadMonsters();
    await _monstersFuture;
  }

  Future<void> _openEdit(Monster monster) async {
    final updated = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => EditMonsterPage(monster: monster),
      ),
    );

    if (updated == true) {
      _refresh();
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text("Manage Monsters"),
        actions: [
          IconButton(
            onPressed: _refresh,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: FutureBuilder<List<Monster>>(
        future: _monstersFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          
          if (snapshot.hasError) {
            return _buildErrorState(snapshot.error.toString());
          }

          final monsters = snapshot.data ?? [];
          if (monsters.isEmpty) {
            return const Center(
              child: Text("No monsters found in the database."),
            );
          }

          return RefreshIndicator(
            onRefresh: _refresh,
            child: ListView.builder(
              padding: const EdgeInsets.symmetric(vertical: 12),
              itemCount: monsters.length,
              itemBuilder: (context, index) {
                final monster = monsters[index];
                return _buildMonsterCard(monster, colorScheme);
              },
            ),
          );
        },
      ),
    );
  }

  Widget _buildMonsterCard(Monster monster, ColorScheme colorScheme) {
    return Card(
      elevation: 0,
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: colorScheme.outlineVariant),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.all(12),
        leading: ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: SizedBox(
            width: 60,
            height: 60,
            child: (monster.pictureUrl != null && monster.pictureUrl!.isNotEmpty)
                ? Image.network(
                    monster.pictureUrl!,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => _buildPlaceholderIcon(),
                  )
                : _buildPlaceholderIcon(),
          ),
        ),
        title: Text(
          monster.monsterName,
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 4.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                "Type: ${monster.monsterType}",
                style: TextStyle(color: colorScheme.secondary),
              ),
              const SizedBox(height: 4),
              Text(
                "📍 ${monster.spawnLatitude.toStringAsFixed(4)}, ${monster.spawnLongitude.toStringAsFixed(4)}",
                style: const TextStyle(fontSize: 12),
              ),
              Text(
                "⭕ Radius: ${monster.spawnRadiusMeters.toStringAsFixed(0)}m",
                style: const TextStyle(fontSize: 12),
              ),
            ],
          ),
        ),
        trailing: IconButton.filledTonal(
          icon: const Icon(Icons.edit_note),
          onPressed: () => _openEdit(monster),
        ),
      ),
    );
  }

  Widget _buildPlaceholderIcon() {
    return Container(
      color: Colors.grey.shade200,
      child: const Icon(Icons.pets, color: Colors.grey),
    );
  }

  Widget _buildErrorState(String error) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.error_outline, size: 48, color: Colors.red),
            const SizedBox(height: 16),
            Text("Error: $error", textAlign: TextAlign.center),
            const SizedBox(height: 16),
            ElevatedButton(onPressed: _refresh, child: const Text("Retry")),
          ],
        ),
      ),
    );
  }
}