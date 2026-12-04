enum SalesOrderStatus {
  inProcessing('In Processing', 0xFF93A5FD, 0xFF1E3A8A),
  processedWeight('Processed Weight', 0xFFDDD6FE, 0xFF4C1D95),
  estimateShared('Estimate Sent', 0xFF86EFAC, 0xFF166534),
  readyForBilling('Ready for Billing', 0xFFFDE68A, 0xFF92400E),
  paid('Paid', 0xFFBBF7D0, 0xFF166534);

  final String label;
  final int bgColorValue;
  final int textColorValue;

  const SalesOrderStatus(
    this.label,
    this.bgColorValue,
    this.textColorValue,
  );
}

class ProcessingMeasuredWeight {
  final String productNameAndCategory;
  final String estimatedLabel;
  final String exactWeightKg;
  final String notes;

  const ProcessingMeasuredWeight({
    required this.productNameAndCategory,
    required this.estimatedLabel,
    required this.exactWeightKg,
    required this.notes,
  });

  factory ProcessingMeasuredWeight.fromJson(Map<String, dynamic> json) {
    return ProcessingMeasuredWeight(
      productNameAndCategory: (json['productNameAndCategory'] ??
              json['product_name_and_category'] ??
              '')
          .toString()
          .trim(),
      estimatedLabel:
          (json['estimatedLabel'] ?? json['estimated_label'] ?? '')
              .toString()
              .trim(),
      exactWeightKg:
          (json['exactWeightKg'] ?? json['exact_weight_kg'] ?? '')
              .toString()
              .trim(),
      notes: (json['notes'] ?? '').toString().trim(),
    );
  }
}

class SalesOrderItem {
  final String name;
  final int qty;
  final int rate;

  const SalesOrderItem({
    required this.name,
    required this.qty,
    required this.rate,
  });

  int get amount => qty * rate;

  factory SalesOrderItem.fromJson(Map<String, dynamic> json) {
    final parts = [
      json['brand'],
      json['productType'] ?? json['product_type'],
      json['specification'],
      json['grade'],
      json['length'],
    ]
        .map((e) => (e ?? '').toString().trim())
        .where((e) => e.isNotEmpty)
        .toList();

    final rawName = (json['name'] ?? '').toString().trim();
    final resolvedName = rawName.isNotEmpty
        ? rawName
        : (parts.isNotEmpty ? parts.join(' ') : 'Steel Item');

    final qtyNum = num.tryParse('${json['qty'] ?? 1}') ?? 1;
    final rateNum = num.tryParse('${json['rate'] ?? 0}') ?? 0;

    return SalesOrderItem(
      name: resolvedName,
      qty: qtyNum.round(),
      rate: rateNum.round(),
    );
  }
}

class SalesOrderRecord {
  final String id;
  final String orderCode;
  final String customerName;
  final String contactPerson;
  final String phone;
  final String gstin;
  final String storeName;
  final String storeContact;
  final String storePhone;
  final String storeGstin;
  final String itemsSummary;
  final String orderDate;
  final String statusLabel;
  final String paymentMode;
  final double paidAmount;
  final List<SalesOrderItem> lineItems;
  final List<ProcessingMeasuredWeight> measuredWeights;
  final int subTotalOverride;
  final int gstAmount;
  final int totalAmountOverride;

  const SalesOrderRecord({
    required this.id,
    required this.orderCode,
    required this.customerName,
    required this.contactPerson,
    required this.phone,
    required this.gstin,
    this.storeName = '',
    this.storeContact = '',
    this.storePhone = '',
    this.storeGstin = '',
    required this.itemsSummary,
    required this.orderDate,
    required this.statusLabel,
    this.paymentMode = '',
    this.paidAmount = 0.0,
    required this.lineItems,
    this.measuredWeights = const [],
    this.subTotalOverride = 0,
    required this.gstAmount,
    this.totalAmountOverride = 0,
  });

  int get subTotal {
    if (lineItems.isNotEmpty) {
      return lineItems.fold(0, (sum, item) => sum + item.amount);
    }
    return subTotalOverride;
  }

  int get totalAmount {
    if (totalAmountOverride > 0 && lineItems.isEmpty) {
      return totalAmountOverride;
    }
    return subTotal + gstAmount;
  }

  double get totalMeasuredWeightKg {
    double sum = 0.0;
    for (final w in measuredWeights) {
      final clean = w.exactWeightKg.replaceAll(RegExp(r'[^0-9.]'), '');
      final parsed = double.tryParse(clean);
      if (parsed != null && parsed > 0) {
        sum += parsed;
      }
    }
    return sum;
  }

  bool get isProcessedWeight =>
      statusLabel.toLowerCase().contains('processed weight') ||
      measuredWeights.isNotEmpty;

  factory SalesOrderRecord.fromJson(Map<String, dynamic> json) {
    final rawLines =
        (json['lineItems'] ?? json['items']) as List<dynamic>? ?? const [];
    final parsedLines = rawLines
        .whereType()
        .map((m) => SalesOrderItem.fromJson(Map<String, dynamic>.from(m)))
        .toList();

    final rawWeights =
        (json['measuredWeights'] ?? json['measured_weights']) as List<dynamic>? ??
            const [];
    final parsedWeights = rawWeights
        .whereType()
        .map(
          (m) => ProcessingMeasuredWeight.fromJson(Map<String, dynamic>.from(m)),
        )
        .toList();

    final subNum =
        num.tryParse('${json['subTotal'] ?? json['sub_total'] ?? 0}') ?? 0;
    final gstNum =
        num.tryParse('${json['gstAmount'] ?? json['gst_amount'] ?? 0}') ?? 0;
    final totNum =
        num.tryParse('${json['totalAmount'] ?? json['total_amount'] ?? 0}') ?? 0;
    final paidNum =
        num.tryParse('${json['paidAmount'] ?? json['paid_amount'] ?? 0}') ?? 0;

    final rawDate =
        (json['orderDate'] ?? json['order_date'] ?? '').toString().trim();
    final cleanDate = rawDate.length >= 10 ? rawDate.substring(0, 10) : rawDate;

    final customerName =
        (json['customerName'] ?? json['customer_name'] ?? '').toString().trim();
    final contactPerson =
        (json['contactPerson'] ?? json['contact_person'] ?? customerName)
            .toString()
            .trim();

    final summary = (json['itemsSummary'] ?? json['items_summary'] ?? '')
        .toString()
        .trim();

    return SalesOrderRecord(
      id: '${json['id'] ?? ''}',
      orderCode:
          (json['orderCode'] ?? json['order_code'] ?? '').toString().trim(),
      customerName: customerName,
      contactPerson: contactPerson,
      phone: (json['phone'] ?? '').toString().trim(),
      gstin: (json['gstin'] ?? '').toString().trim(),
      storeName:
          (json['storeName'] ?? json['store_name'] ?? '').toString().trim(),
      storeContact: (json['storeContact'] ?? json['store_contact'] ?? '')
          .toString()
          .trim(),
      storePhone:
          (json['storePhone'] ?? json['store_phone'] ?? '').toString().trim(),
      storeGstin:
          (json['storeGstin'] ?? json['store_gstin'] ?? '').toString().trim(),
      itemsSummary: summary.isNotEmpty
          ? summary
          : parsedLines.map((e) => '${e.name} (${e.qty})').join(', '),
      orderDate: cleanDate,
      statusLabel:
          (json['statusLabel'] ?? json['status_label'] ?? 'Estimate Sent')
              .toString()
              .trim(),
      paymentMode:
          (json['paymentMode'] ?? json['payment_mode'] ?? '').toString().trim(),
      paidAmount: paidNum.toDouble(),
      lineItems: parsedLines,
      measuredWeights: parsedWeights,
      subTotalOverride: subNum.round(),
      gstAmount: gstNum.round(),
      totalAmountOverride: totNum.round(),
    );
  }

  SalesOrderRecord copyWith({
    String? statusLabel,
    String? customerName,
    String? itemsSummary,
    String? paymentMode,
    double? paidAmount,
    List<ProcessingMeasuredWeight>? measuredWeights,
  }) {
    return SalesOrderRecord(
      id: id,
      orderCode: orderCode,
      customerName: customerName ?? this.customerName,
      contactPerson: contactPerson,
      phone: phone,
      gstin: gstin,
      storeName: storeName,
      storeContact: storeContact,
      storePhone: storePhone,
      storeGstin: storeGstin,
      itemsSummary: itemsSummary ?? this.itemsSummary,
      orderDate: orderDate,
      statusLabel: statusLabel ?? this.statusLabel,
      paymentMode: paymentMode ?? this.paymentMode,
      paidAmount: paidAmount ?? this.paidAmount,
      lineItems: lineItems,
      measuredWeights: measuredWeights ?? this.measuredWeights,
      subTotalOverride: subTotalOverride,
      gstAmount: gstAmount,
      totalAmountOverride: totalAmountOverride,
    );
  }
}

class SalesCustomerRecord {
  final String id;
  final String companyName;
  final String contactPerson;
  final String phone;
  final String gstin;

  const SalesCustomerRecord({
    required this.id,
    required this.companyName,
    required this.contactPerson,
    required this.phone,
    required this.gstin,
  });

  factory SalesCustomerRecord.fromJson(Map<String, dynamic> json) {
    return SalesCustomerRecord(
      id: '${json['id'] ?? ''}',
      companyName:
          (json['companyName'] ?? json['company_name'] ?? '').toString().trim(),
      contactPerson:
          (json['contactPerson'] ?? json['contact_person'] ?? '')
              .toString()
              .trim(),
      phone: (json['phone'] ?? '').toString().trim(),
      gstin: (json['gstin'] ?? '').toString().trim(),
    );
  }
}

class SalesInventoryDraftItem {
  final String id;
  final String productType;
  final String brand;
  final String specification;
  final String grade;
  final String length;
  final String quantity;
  final String weightPrefix;
  final String actualWeight;
  final String purchasePrice;
  final String sellingPrice;

  const SalesInventoryDraftItem({
    required this.id,
    required this.productType,
    required this.brand,
    required this.specification,
    required this.grade,
    required this.length,
    required this.quantity,
    required this.weightPrefix,
    required this.actualWeight,
    required this.purchasePrice,
    required this.sellingPrice,
  });

  String get displayName {
    final spec = specification.isNotEmpty ? specification : '12mm';
    final gr = grade.isNotEmpty ? grade : 'FE500D';
    final pt = productType.isNotEmpty ? productType : 'TMT Bar';
    return '$spec $gr $pt';
  }

  int get parsedQty {
    final q = int.tryParse(quantity.trim());
    return (q == null || q <= 0) ? 1 : q;
  }

  int get parsedRate {
    final clean = sellingPrice.replaceAll(RegExp(r'[^0-9]'), '');
    final r = int.tryParse(clean);
    return (r == null || r <= 0) ? 55 : r;
  }
}