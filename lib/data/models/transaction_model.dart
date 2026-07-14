class TransactionModel {
  final int? id;
  final String type; // 'ingreso' | 'gasto'
  final String category;
  final double amount;
  final String currency;
  final String? description;
  final DateTime date;
  final bool isRecurring;
  final bool isTripRelated;
  final String? tripName;
  final DateTime createdAt;

  TransactionModel({
    this.id,
    required this.type,
    required this.category,
    required this.amount,
    this.currency = 'USD',
    this.description,
    required this.date,
    this.isRecurring = false,
    this.isTripRelated = false,
    this.tripName,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  Map<String, dynamic> toMap() => {
        if (id != null) 'id': id,
        'type': type,
        'category': category,
        'amount': amount,
        'currency': currency,
        'description': description,
        'date': date.toIso8601String(),
        'isRecurring': isRecurring ? 1 : 0,
        'isTripRelated': isTripRelated ? 1 : 0,
        'tripName': tripName,
        'createdAt': createdAt.toIso8601String(),
      };

  factory TransactionModel.fromMap(Map<String, dynamic> map) => TransactionModel(
        id: map['id'] as int?,
        type: map['type'] as String,
        category: map['category'] as String,
        amount: (map['amount'] as num).toDouble(),
        currency: map['currency'] as String? ?? 'USD',
        description: map['description'] as String?,
        date: DateTime.parse(map['date'] as String),
        isRecurring: (map['isRecurring'] as int?) == 1,
        isTripRelated: (map['isTripRelated'] as int?) == 1,
        tripName: map['tripName'] as String?,
        createdAt: DateTime.parse(map['createdAt'] as String),
      );

  TransactionModel copyWith({
    int? id,
    String? type,
    String? category,
    double? amount,
    String? currency,
    String? description,
    DateTime? date,
    bool? isRecurring,
    bool? isTripRelated,
    String? tripName,
    DateTime? createdAt,
  }) =>
      TransactionModel(
        id: id ?? this.id,
        type: type ?? this.type,
        category: category ?? this.category,
        amount: amount ?? this.amount,
        currency: currency ?? this.currency,
        description: description ?? this.description,
        date: date ?? this.date,
        isRecurring: isRecurring ?? this.isRecurring,
        isTripRelated: isTripRelated ?? this.isTripRelated,
        tripName: tripName ?? this.tripName,
        createdAt: createdAt ?? this.createdAt,
      );
}
