enum DaybookSubPage {
  overview('Overview'),
  deletion('Daybook Deletion');

  final String label;
  const DaybookSubPage(this.label);
}

enum DaybookDangerAction {
  deleteDaybook('Delete Daybook'),
  clearDaybookHistory('Clear daybook History');

  final String buttonLabel;
  const DaybookDangerAction(this.buttonLabel);
}

class DaybookLineEntry {
  final String itemLabel;
  final String qtyLabel;

  const DaybookLineEntry({
    required this.itemLabel,
    required this.qtyLabel,
  });

  factory DaybookLineEntry.fromJson(Map<String, dynamic> json) {
    return DaybookLineEntry(
      itemLabel: (json['itemLabel'] ?? json['item_label'] ?? '').toString(),
      qtyLabel: (json['qtyLabel'] ?? json['qty_label'] ?? '').toString(),
    );
  }
}

class DaybookOrderEntry {
  final String id;
  final String companyName;
  final String orderCode;
  final String statusLabel;
  final List<DaybookLineEntry> lines;
  final String customerName;
  final String phone;
  final String referenceCode;
  final String amountLabel;
  final double amountValue;
  final double weightTonns;
  final int itemsCount;
  final String paymentMode;
  final String timestampLabel;
  final String dateKey; // YYYY-MM-DD

  const DaybookOrderEntry({
    required this.id,
    required this.companyName,
    required this.orderCode,
    required this.statusLabel,
    required this.lines,
    required this.customerName,
    required this.phone,
    required this.referenceCode,
    required this.amountLabel,
    required this.amountValue,
    required this.weightTonns,
    required this.itemsCount,
    required this.paymentMode,
    required this.timestampLabel,
    required this.dateKey,
  });

  factory DaybookOrderEntry.fromJson(Map<String, dynamic> json) {
    final rawLines = json['lines'];
    final parsedLines = <DaybookLineEntry>[];
    if (rawLines is List) {
      for (final item in rawLines) {
        if (item is Map) {
          parsedLines.add(
            DaybookLineEntry.fromJson(Map<String, dynamic>.from(item)),
          );
        }
      }
    }

    final rawAmount = json['amountValue'] ?? json['amount_value'] ?? json['amount'] ?? 0;
    final parsedAmount = rawAmount is num
        ? rawAmount.toDouble()
        : double.tryParse(rawAmount.toString().replaceAll(RegExp(r'[^0-9.]'), '')) ?? 0.0;

    final rawTonns = json['weightTonns'] ?? json['weight_tonns'] ?? 0;
    final parsedTonns = rawTonns is num
        ? rawTonns.toDouble()
        : double.tryParse(rawTonns.toString()) ?? 0.0;

    final rawItems = json['itemsCount'] ?? json['items_count'] ?? 0;
    final parsedItems = rawItems is int
        ? rawItems
        : int.tryParse(rawItems.toString()) ?? parsedLines.length;

    final amountStr = (json['amountLabel'] ?? '').toString().trim();

    return DaybookOrderEntry(
      id: (json['id'] ?? '').toString(),
      companyName: (json['companyName'] ?? json['company_name'] ?? 'Customer').toString(),
      orderCode: (json['orderCode'] ?? json['order_code'] ?? '').toString(),
      statusLabel: (json['statusLabel'] ?? json['status_label'] ?? 'Recorded').toString(),
      lines: parsedLines,
      customerName: (json['customerName'] ?? json['customer_name'] ?? '').toString(),
      phone: (json['phone'] ?? '').toString(),
      referenceCode: (json['referenceCode'] ?? json['reference_code'] ?? '').toString(),
      amountLabel: amountStr.isNotEmpty
          ? amountStr
          : '₹ ${parsedAmount.toStringAsFixed(2)}',
      amountValue: parsedAmount,
      weightTonns: parsedTonns,
      itemsCount: parsedItems,
      paymentMode: (json['paymentMode'] ?? json['payment_mode'] ?? 'Cash').toString(),
      timestampLabel: (json['timestampLabel'] ?? json['timestamp_label'] ?? '').toString(),
      dateKey: (json['dateKey'] ?? json['date_key'] ?? '').toString(),
    );
  }
}