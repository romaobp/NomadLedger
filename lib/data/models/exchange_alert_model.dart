class ExchangeAlertModel {
  final int? id;
  final String fromCurrency;
  final String toCurrency;
  final double targetRate;
  final String condition; // 'above' | 'below'
  final bool isActive;
  final DateTime? lastTriggered;
  final DateTime createdAt;

  ExchangeAlertModel({
    this.id,
    required this.fromCurrency,
    required this.toCurrency,
    required this.targetRate,
    this.condition = 'above',
    this.isActive = true,
    this.lastTriggered,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  String get label =>
      '$fromCurrency → $toCurrency ${condition == 'above' ? '≥' : '≤'} $targetRate';

  Map<String, dynamic> toMap() => {
        if (id != null) 'id': id,
        'fromCurrency': fromCurrency,
        'toCurrency': toCurrency,
        'targetRate': targetRate,
        'condition': condition,
        'isActive': isActive ? 1 : 0,
        'lastTriggered': lastTriggered?.toIso8601String(),
        'createdAt': createdAt.toIso8601String(),
      };

  factory ExchangeAlertModel.fromMap(Map<String, dynamic> map) =>
      ExchangeAlertModel(
        id: map['id'] as int?,
        fromCurrency: map['fromCurrency'] as String,
        toCurrency: map['toCurrency'] as String,
        targetRate: (map['targetRate'] as num).toDouble(),
        condition: map['condition'] as String? ?? 'above',
        isActive: (map['isActive'] as int?) == 1,
        lastTriggered: map['lastTriggered'] != null
            ? DateTime.parse(map['lastTriggered'] as String)
            : null,
        createdAt: DateTime.parse(map['createdAt'] as String),
      );
}
