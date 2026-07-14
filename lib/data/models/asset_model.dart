class AssetModel {
  final int? id;
  final String name;
  final String type; // 'corriente' | 'no_corriente'
  final String category; // 'cuenta_bancaria', 'inversion', 'cripto', 'propiedad', 'vehiculo', 'otro'
  final double value;
  final String currency;
  final String? notes;
  final DateTime createdAt;
  final DateTime updatedAt;

  AssetModel({
    this.id,
    required this.name,
    required this.type,
    required this.category,
    required this.value,
    this.currency = 'USD',
    this.notes,
    DateTime? createdAt,
    DateTime? updatedAt,
  })  : createdAt = createdAt ?? DateTime.now(),
        updatedAt = updatedAt ?? DateTime.now();

  Map<String, dynamic> toMap() => {
        if (id != null) 'id': id,
        'name': name,
        'type': type,
        'category': category,
        'value': value,
        'currency': currency,
        'notes': notes,
        'createdAt': createdAt.toIso8601String(),
        'updatedAt': updatedAt.toIso8601String(),
      };

  factory AssetModel.fromMap(Map<String, dynamic> map) => AssetModel(
        id: map['id'] as int?,
        name: map['name'] as String,
        type: map['type'] as String,
        category: map['category'] as String,
        value: (map['value'] as num).toDouble(),
        currency: map['currency'] as String? ?? 'USD',
        notes: map['notes'] as String?,
        createdAt: DateTime.parse(map['createdAt'] as String),
        updatedAt: DateTime.parse(map['updatedAt'] as String),
      );

  AssetModel copyWith({
    int? id,
    String? name,
    String? type,
    String? category,
    double? value,
    String? currency,
    String? notes,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) =>
      AssetModel(
        id: id ?? this.id,
        name: name ?? this.name,
        type: type ?? this.type,
        category: category ?? this.category,
        value: value ?? this.value,
        currency: currency ?? this.currency,
        notes: notes ?? this.notes,
        createdAt: createdAt ?? this.createdAt,
        updatedAt: updatedAt ?? DateTime.now(),
      );
}
