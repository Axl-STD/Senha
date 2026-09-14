/// Un "contexto" guardado por Vault: únicamente metadatos públicos
/// (site, email, versión, nombre elegido por el usuario). NUNCA contiene
/// la contraseña maestra ni el PIN — Vault solo acelera el llenado de
/// Senha, no reemplaza el cálculo determinista.
final class VaultContext {
  const VaultContext({
    required this.id,
    required this.site,
    required this.email,
    required this.version,
    required this.name,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String site;
  final String email;
  final int version;
  final String name;
  final DateTime createdAt;
  final DateTime updatedAt;

  VaultContext copyWith({
    String? site,
    String? email,
    int? version,
    String? name,
    DateTime? updatedAt,
  }) {
    return VaultContext(
      id: id,
      site: site ?? this.site,
      email: email ?? this.email,
      version: version ?? this.version,
      name: name ?? this.name,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'site': site,
        'email': email,
        'version': version,
        'name': name,
        'createdAt': createdAt.toIso8601String(),
        'updatedAt': updatedAt.toIso8601String(),
      };

  factory VaultContext.fromJson(Map<String, dynamic> json) => VaultContext(
        id: json['id'] as String,
        site: json['site'] as String? ?? '',
        email: json['email'] as String? ?? '',
        version: (json['version'] as num?)?.toInt() ?? 1,
        name: json['name'] as String? ?? '',
        createdAt:
            DateTime.tryParse(json['createdAt'] as String? ?? '') ?? DateTime.now(),
        updatedAt:
            DateTime.tryParse(json['updatedAt'] as String? ?? '') ?? DateTime.now(),
      );
}
