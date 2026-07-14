class TripModel {
  final int? id;
  final String name;
  final String destination;
  final String country;
  final DateTime startDate;
  final DateTime? endDate;
  final double budgetAmount;
  final String currency;
  final bool isActive;
  final String? notes;
  final DateTime createdAt;

  // Runtime computed
  final double spentAmount;

  TripModel({
    this.id,
    required this.name,
    required this.destination,
    required this.country,
    required this.startDate,
    this.endDate,
    this.budgetAmount = 0,
    this.currency = 'USD',
    this.isActive = false,
    this.notes,
    DateTime? createdAt,
    this.spentAmount = 0,
  }) : createdAt = createdAt ?? DateTime.now();

  double get remainingBudget => budgetAmount - spentAmount;
  double get budgetProgress =>
      budgetAmount > 0 ? (spentAmount / budgetAmount).clamp(0.0, 1.0) : 0;
  bool get isOverBudget => spentAmount > budgetAmount;

  int get durationDays {
    final end = endDate ?? DateTime.now();
    return end.difference(startDate).inDays + 1;
  }

  double get dailyAverage =>
      durationDays > 0 ? spentAmount / durationDays : 0;

  Map<String, dynamic> toMap() => {
        if (id != null) 'id': id,
        'name': name,
        'destination': destination,
        'country': country,
        'startDate': startDate.toIso8601String(),
        'endDate': endDate?.toIso8601String(),
        'budgetAmount': budgetAmount,
        'currency': currency,
        'isActive': isActive ? 1 : 0,
        'notes': notes,
        'createdAt': createdAt.toIso8601String(),
      };

  factory TripModel.fromMap(Map<String, dynamic> map) => TripModel(
        id: map['id'] as int?,
        name: map['name'] as String,
        destination: map['destination'] as String,
        country: map['country'] as String,
        startDate: DateTime.parse(map['startDate'] as String),
        endDate:
            map['endDate'] != null ? DateTime.parse(map['endDate'] as String) : null,
        budgetAmount: (map['budgetAmount'] as num).toDouble(),
        currency: map['currency'] as String? ?? 'USD',
        isActive: (map['isActive'] as int?) == 1,
        notes: map['notes'] as String?,
        createdAt: DateTime.parse(map['createdAt'] as String),
      );

  TripModel copyWith({
    double? spentAmount,
    bool? isActive,
    DateTime? endDate,
    String? notes,
  }) =>
      TripModel(
        id: id,
        name: name,
        destination: destination,
        country: country,
        startDate: startDate,
        endDate: endDate ?? this.endDate,
        budgetAmount: budgetAmount,
        currency: currency,
        isActive: isActive ?? this.isActive,
        notes: notes ?? this.notes,
        createdAt: createdAt,
        spentAmount: spentAmount ?? this.spentAmount,
      );
}
