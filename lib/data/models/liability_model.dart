class LiabilityModel {
  final int? id;
  final String name;
  final String type; // 'tarjeta_credito', 'prestamo', 'hipoteca', 'otro'
  final double totalAmount;
  final double remainingAmount;
  final String currency;
  final double? interestRate;
  final DateTime? dueDate;
  final String? notes;
  final DateTime createdAt;
  final DateTime updatedAt;

  LiabilityModel({
    this.id,
    required this.name,
    required this.type,
    required this.totalAmount,
    required this.remainingAmount,
    this.currency = 'USD',
    this.interestRate,
    this.dueDate,
    this.notes,
    DateTime? createdAt,
    DateTime? updatedAt,
  })  : createdAt = createdAt ?? DateTime.now(),
        updatedAt = updatedAt ?? DateTime.now();

  Map<String, dynamic> toMap() => {
        if (id != null) 'id': id,
        'name': name,
        'type': type,
        'totalAmount': totalAmount,
        'remainingAmount': remainingAmount,
        'currency': currency,
        'interestRate': interestRate,
        'dueDate': dueDate?.toIso8601String(),
        'notes': notes,
        'createdAt': createdAt.toIso8601String(),
        'updatedAt': updatedAt.toIso8601String(),
      };

  factory LiabilityModel.fromMap(Map<String, dynamic> map) => LiabilityModel(
        id: map['id'] as int?,
        name: map['name'] as String,
        type: map['type'] as String,
        totalAmount: (map['totalAmount'] as num).toDouble(),
        remainingAmount: (map['remainingAmount'] as num).toDouble(),
        currency: map['currency'] as String? ?? 'USD',
        interestRate: (map['interestRate'] as num?)?.toDouble(),
        dueDate: map['dueDate'] != null ? DateTime.parse(map['dueDate'] as String) : null,
        notes: map['notes'] as String?,
        createdAt: DateTime.parse(map['createdAt'] as String),
        updatedAt: DateTime.parse(map['updatedAt'] as String),
      );

  LiabilityModel copyWith({
    int? id,
    String? name,
    String? type,
    double? totalAmount,
    double? remainingAmount,
    String? currency,
    double? interestRate,
    DateTime? dueDate,
    String? notes,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) =>
      LiabilityModel(
        id: id ?? this.id,
        name: name ?? this.name,
        type: type ?? this.type,
        totalAmount: totalAmount ?? this.totalAmount,
        remainingAmount: remainingAmount ?? this.remainingAmount,
        currency: currency ?? this.currency,
        interestRate: interestRate ?? this.interestRate,
        dueDate: dueDate ?? this.dueDate,
        notes: notes ?? this.notes,
        createdAt: createdAt ?? this.createdAt,
        updatedAt: updatedAt ?? DateTime.now(),
      );
}
