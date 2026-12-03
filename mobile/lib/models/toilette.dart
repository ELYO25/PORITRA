class Toilette {
  final String id;
  final String? nom;
  final double latitude;
  final double longitude;
  final String type;
  final bool gratuit;
  final int? prix;
  final bool accessiblePmr;
  final Map<String, dynamic>? horaires;
  final String? photoUrl;
  final String? telephoneContact;
  final double distanceM;
  final double noteMoyenne;
  final int tempsMarcheS;

  Toilette({
    required this.id,
    this.nom,
    required this.latitude,
    required this.longitude,
    required this.type,
    required this.gratuit,
    this.prix,
    required this.accessiblePmr,
    this.horaires,
    this.photoUrl,
    this.telephoneContact,
    required this.distanceM,
    required this.noteMoyenne,
    required this.tempsMarcheS,
  });

  factory Toilette.fromJson(Map<String, dynamic> json) {
    return Toilette(
      id: json['id'],
      nom: json['nom'],
      latitude: (json['latitude'] as num).toDouble(),
      longitude: (json['longitude'] as num).toDouble(),
      type: json['type'] ?? 'public',
      gratuit: json['gratuit'] ?? true,
      prix: json['prix'],
      accessiblePmr: json['accessible_pmr'] ?? false,
      horaires: json['horaires'],
      photoUrl: json['photo_url'],
      telephoneContact: json['telephone_contact'],
      distanceM: (json['distance_m'] as num?)?.toDouble() ?? 0.0,
      noteMoyenne: (json['note_moyenne'] as num?)?.toDouble() ?? 0.0,
      tempsMarcheS: (json['temps_marche_s'] as num?)?.toInt() ?? 0,
    );
  }

  String get distanceFormatee {
    if (distanceM < 1000) return '${distanceM.toInt()} m';
    return '${(distanceM / 1000).toStringAsFixed(1)} km';
  }

  String get tempsMarcheFormate {
    if (tempsMarcheS < 60) return '$tempsMarcheS s';
    return '${(tempsMarcheS / 60).round()} min';
  }
}
