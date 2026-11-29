enum InventorySubPage {
  overview('Overview'),
  createSku('Create SKU'),
  updatingInventory('Updating Inventory'),
  dangerZone('SKU Danger Zone');

  final String label;
  const InventorySubPage(this.label);
}

enum DangerActionType {
  deleteSku('Delete SKU'),
  clearSalesHistory('Clear Sales History'),
  deleteEverythingForSku('Delete everything related to this SKU');

  final String buttonLabel;
  const DangerActionType(this.buttonLabel);
}

class InventorySkuRecord {
  final String id;
  final String skuCode;
  final String title;
  final String specsSummary;
  final String stockLabel;
  final String unit;
  final String brand;
  final String materialType;
  final String specification;
  final String grade;
  final String length;
  final int quantity;
  final int lowStockThreshold;
  final String supplier;
  final String storageLocation;
  final double buyingPrice;
  final String notes;
  final String weightPrefix;

  const InventorySkuRecord({
    required this.id,
    this.skuCode = '',
    required this.title,
    required this.specsSummary,
    required this.stockLabel,
    this.unit = 'Rolls',
    required this.brand,
    required this.materialType,
    this.specification = 'Dia 12',
    required this.grade,
    required this.length,
    required this.quantity,
    this.lowStockThreshold = 10,
    this.supplier = '',
    this.storageLocation = '',
    this.buyingPrice = 0,
    this.notes = '',
    this.weightPrefix = '',
  });

  bool get isLowStock => quantity <= lowStockThreshold;

  factory InventorySkuRecord.fromJson(Map<String, dynamic> json) {
    final rawId = json['id'] ?? json['sku'] ?? '';
    final idStr = rawId.toString();
    final skuCodeStr = (json['sku'] ?? idStr).toString();
    final rawQty = json['stock_qty'] ?? json['quantity'] ?? 0;
    final qtyInt = rawQty is num
        ? rawQty.round()
        : (double.tryParse(rawQty.toString())?.round() ?? 0);

    final rawThreshold = json['reorder_level'] ?? json['lowStockThreshold'] ?? 10;
    final thresholdInt = rawThreshold is num
        ? rawThreshold.round()
        : (int.tryParse(rawThreshold.toString()) ?? 10);

    final rawPrice = json['unit_price'] ?? json['buyingPrice'] ?? 0;
    final priceDouble = rawPrice is num
        ? rawPrice.toDouble()
        : (double.tryParse(rawPrice.toString()) ?? 0.0);

    final unitStr = (json['unit'] ?? 'Rolls').toString().trim();
    final titleStr = (json['name'] ?? json['title'] ?? 'TMT Bar 12mm FE500D').toString().trim();
    final brandStr = (json['brand'] ?? json['category'] ?? 'Steel').toString().trim();
    final specStr = (json['specification'] ?? 'Dia 12').toString().trim();
    final gradeStr = (json['grade'] ?? 'FE500D').toString().trim();
    final lengthStr = (json['length'] ?? '12m').toString().trim();
    final specsSummaryStr = (json['specsSummary'] ?? 'Specs : $specStr, $gradeStr, L $lengthStr').toString().trim();
    final stockLabelStr = (json['stockLabel'] ?? '$qtyInt ${unitStr.toLowerCase()}').toString().trim();

    return InventorySkuRecord(
      id: idStr,
      skuCode: skuCodeStr,
      title: titleStr.isEmpty ? 'TMT Bar 12mm FE500D' : titleStr,
      specsSummary: specsSummaryStr,
      stockLabel: stockLabelStr,
      unit: unitStr.isEmpty ? 'Rolls' : unitStr,
      brand: brandStr.isEmpty ? 'Steel' : brandStr,
      materialType: (json['materialType'] ?? json['category'] ?? 'TMT Bar').toString(),
      specification: specStr,
      grade: gradeStr,
      length: lengthStr,
      quantity: qtyInt,
      lowStockThreshold: thresholdInt,
      supplier: (json['supplier'] ?? '').toString(),
      storageLocation: (json['storageLocation'] ?? '').toString(),
      buyingPrice: priceDouble,
      notes: (json['notes'] ?? '').toString(),
      weightPrefix: (json['weightPrefix'] ?? '').toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'sku': skuCode.isNotEmpty ? skuCode : id,
      'name': title,
      'category': brand.isNotEmpty ? brand : materialType,
      'unit': unit,
      'stockQty': quantity,
      'reorderLevel': lowStockThreshold,
      'unitPrice': buyingPrice,
    };
  }

  InventorySkuRecord copyWith({
    String? id,
    String? skuCode,
    String? title,
    String? specsSummary,
    String? stockLabel,
    String? unit,
    String? brand,
    String? materialType,
    String? specification,
    String? grade,
    String? length,
    int? quantity,
    int? lowStockThreshold,
    String? supplier,
    String? storageLocation,
    double? buyingPrice,
    String? notes,
    String? weightPrefix,
  }) {
    return InventorySkuRecord(
      id: id ?? this.id,
      skuCode: skuCode ?? this.skuCode,
      title: title ?? this.title,
      specsSummary: specsSummary ?? this.specsSummary,
      stockLabel: stockLabel ?? this.stockLabel,
      unit: unit ?? this.unit,
      brand: brand ?? this.brand,
      materialType: materialType ?? this.materialType,
      specification: specification ?? this.specification,
      grade: grade ?? this.grade,
      length: length ?? this.length,
      quantity: quantity ?? this.quantity,
      lowStockThreshold: lowStockThreshold ?? this.lowStockThreshold,
      supplier: supplier ?? this.supplier,
      storageLocation: storageLocation ?? this.storageLocation,
      buyingPrice: buyingPrice ?? this.buyingPrice,
      notes: notes ?? this.notes,
      weightPrefix: weightPrefix ?? this.weightPrefix,
    );
  }
}