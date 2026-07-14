class AssetDetailModel {
  final int? id;
  final int assetId;
  final String detailType; // 'cuenta_bancaria', 'efectivo_fisico', 'inversion', 'cripto', 'propiedad', 'vehiculo', 'otro'
  final String? accountNumber;
  final String? institutionName;
  final double quantity;
  final double unitValue;
  final int? linkedAccountAssetId; // FK opcional -> assets.id
  final DateTime createdAt;

  double get totalValue => quantity * unitValue;

  AssetDetailModel({
    this.id,
    required this.assetId,
    required this.detailType,
    this.accountNumber,
    this.institutionName,
    this.quantity = 1,
    this.unitValue = 0,
    this.linkedAccountAssetId,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  Map<String, dynamic> toMap() => {
        if (id != null) 'id': id,
        'assetId': assetId,
        'detailType': detailType,
        'accountNumber': accountNumber,
        'institutionName': institutionName,
        'quantity': quantity,
        'unitValue': unitValue,
        'linkedAccountAssetId': linkedAccountAssetId,
        'createdAt': createdAt.toIso8601String(),
      };

  factory AssetDetailModel.fromMap(Map<String, dynamic> map) => AssetDetailModel(
        id: map['id'] as int?,
        assetId: map['assetId'] as int,
        detailType: map['detailType'] as String,
        accountNumber: map['accountNumber'] as String?,
        institutionName: map['institutionName'] as String?,
        quantity: (map['quantity'] as num?)?.toDouble() ?? 1,
        unitValue: (map['unitValue'] as num?)?.toDouble() ?? 0,
        linkedAccountAssetId: map['linkedAccountAssetId'] as int?,
        createdAt: DateTime.parse(map['createdAt'] as String),
      );

  AssetDetailModel copyWith({
    int? id,
    int? assetId,
    String? detailType,
    String? accountNumber,
    String? institutionName,
    double? quantity,
    double? unitValue,
    int? linkedAccountAssetId,
    DateTime? createdAt,
  }) =>
      AssetDetailModel(
        id: id ?? this.id,
        assetId: assetId ?? this.assetId,
        detailType: detailType ?? this.detailType,
        accountNumber: accountNumber ?? this.accountNumber,
        institutionName: institutionName ?? this.institutionName,
        quantity: quantity ?? this.quantity,
        unitValue: unitValue ?? this.unitValue,
        linkedAccountAssetId: linkedAccountAssetId ?? this.linkedAccountAssetId,
        createdAt: createdAt ?? this.createdAt,
      );

  /// Obtener nombre legible del tipo de detalle
  String get detailTypeLabel {
    const labels = <String, String>{
      'cuenta_bancaria': 'Cuenta bancaria',
      'efectivo_fisico': 'Efectivo físico',
      'inversion': 'Inversión',
      'cripto': 'Criptomoneda',
      'propiedad': 'Propiedad',
      'vehiculo': 'Vehículo',
      'otro': 'Otro',
    };
    return labels[detailType] ?? detailType.replaceAll('_', ' ');
  }
}