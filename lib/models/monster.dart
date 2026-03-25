class Monster {
  final int monsterId;
  final String monsterName;
  final String monsterType;
  final double spawnLatitude;
  final double spawnLongitude;
  final double spawnRadiusMeters;
  final String? pictureUrl;

  Monster({
    required this.monsterId,
    required this.monsterName,
    required this.monsterType,
    required this.spawnLatitude,
    required this.spawnLongitude,
    required this.spawnRadiusMeters,
    this.pictureUrl, // Removed 'required' since it is nullable
  });

  factory Monster.fromJson(Map<String, dynamic> json) {
    // Debugging Tip: Uncomment the line below to see exactly what the API is sending
    // print("Parsing Monster JSON: $json");

    return Monster(
      // We use .toString() before parsing to handle cases where the API sends an Int or a String
      monsterId: int.tryParse(json['monster_id']?.toString() ?? '') ?? 0,
      
      monsterName: json['monster_name']?.toString() ?? 'Unknown Monster',
      
      monsterType: json['monster_type']?.toString() ?? 'Normal',

      // Check for both 'spawn_latitude' AND 'latitude' just in case the API changes
      spawnLatitude: double.tryParse((json['spawn_latitude'] ?? json['latitude'])?.toString() ?? '') ?? 0.0,
      
      spawnLongitude: double.tryParse((json['spawn_longitude'] ?? json['longitude'])?.toString() ?? '') ?? 0.0,
      
      // Defaulting to 100m if the API doesn't provide a radius
      spawnRadiusMeters: double.tryParse(json['spawn_radius_meters']?.toString() ?? '') ?? 100.0,
      
      pictureUrl: json['picture_url']?.toString(),
    );
  }

  // Helpful for debugging: monster.toJson()
  Map<String, dynamic> toJson() {
    return {
      'monster_id': monsterId,
      'monster_name': monsterName,
      'monster_type': monsterType,
      'spawn_latitude': spawnLatitude,
      'spawn_longitude': spawnLongitude,
      'spawn_radius_meters': spawnRadiusMeters,
      'picture_url': pictureUrl,
    };
  }
}