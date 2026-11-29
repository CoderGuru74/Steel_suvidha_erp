enum ProcessingOrderStatus {
  all('All'),
  pending('Pending'),
  inProgress('In Progress');

  final String label;
  const ProcessingOrderStatus(this.label);
}

class ProcessingWeightLine {
  final String id;
  final String productNameAndCategory;
  final String estimatedLabel;
  final String exactWeightKg;
  final String notes;

  const ProcessingWeightLine({
    required this.id,
    required this.productNameAndCategory,
    required this.estimatedLabel,
    this.exactWeightKg = '',
    this.notes = '',
  });

  factory ProcessingWeightLine.fromJson(Map<String, dynamic> json) {
    return ProcessingWeightLine(
      id: (json['id'] ?? '').toString(),
      productNameAndCategory:
          (json['productNameAndCategory'] ?? json['product_name_and_category'] ?? '')
              .toString(),
      estimatedLabel:
          (json['estimatedLabel'] ?? json['estimated_label'] ?? '').toString(),
      exactWeightKg:
          (json['exactWeightKg'] ?? json['exact_weight_kg'] ?? '').toString(),
      notes: (json['notes'] ?? '').toString(),
    );
  }

  ProcessingWeightLine copyWith({
    String? exactWeightKg,
    String? notes,
  }) {
    return ProcessingWeightLine(
      id: id,
      productNameAndCategory: productNameAndCategory,
      estimatedLabel: estimatedLabel,
      exactWeightKg: exactWeightKg ?? this.exactWeightKg,
      notes: notes ?? this.notes,
    );
  }
}

class ProcessingOrderItem {
  final String id;
  final String orderCode;
  final String status;
  final String timeAgo;
  final String customerName;
  final String companyName;
  final String itemsSummary;
  final List<ProcessingWeightLine> weightLines;

  const ProcessingOrderItem({
    required this.id,
    required this.orderCode,
    required this.status,
    required this.timeAgo,
    required this.customerName,
    required this.companyName,
    required this.itemsSummary,
    required this.weightLines,
  });

  factory ProcessingOrderItem.fromJson(Map<String, dynamic> json) {
    final rawLines = json['weightLines'] ?? json['weight_lines'];
    final lines = <ProcessingWeightLine>[];
    if (rawLines is List) {
      for (final item in rawLines) {
        if (item is Map) {
          lines.add(
            ProcessingWeightLine.fromJson(Map<String, dynamic>.from(item)),
          );
        }
      }
    }

    return ProcessingOrderItem(
      id: (json['id'] ?? '').toString(),
      orderCode: (json['orderCode'] ?? json['order_code'] ?? '').toString(),
      status: (json['status'] ?? 'Pending').toString(),
      timeAgo: (json['timeAgo'] ?? json['time_ago'] ?? 'Just now').toString(),
      customerName:
          (json['customerName'] ?? json['customer_name'] ?? '').toString(),
      companyName:
          (json['companyName'] ?? json['company_name'] ?? '').toString(),
      itemsSummary:
          (json['itemsSummary'] ?? json['items_summary'] ?? '').toString(),
      weightLines: lines,
    );
  }

  ProcessingOrderItem copyWith({
    String? status,
    String? timeAgo,
    List<ProcessingWeightLine>? weightLines,
  }) {
    return ProcessingOrderItem(
      id: id,
      orderCode: orderCode,
      status: status ?? this.status,
      timeAgo: timeAgo ?? this.timeAgo,
      customerName: customerName,
      companyName: companyName,
      itemsSummary: itemsSummary,
      weightLines: weightLines ?? this.weightLines,
    );
  }
}