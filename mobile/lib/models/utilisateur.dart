class Utilisateur {
  final String id;
  final String nom;
  final String? email;
  final String? telephone;
  final String role;
  final int points;

  Utilisateur({
    required this.id,
    required this.nom,
    this.email,
    this.telephone,
    required this.role,
    required this.points,
  });

  factory Utilisateur.fromJson(Map<String, dynamic> json) {
    return Utilisateur(
      id: json['id'],
      nom: json['nom'],
      email: json['email'],
      telephone: json['telephone'],
      role: json['role'] ?? 'user',
      points: json['points'] ?? 0,
    );
  }

  bool get isAdmin => role == 'admin';
  bool get isModerateur => role == 'moderateur' || isAdmin;
}
