import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import '../../../../core/network/erp_api_client.dart';
import '../models/daybook_models.dart';

class DaybookManagementProvider extends ChangeNotifier {
  DaybookSubPage _currentPage = DaybookSubPage.overview;
  bool _isSidebarOpen = false;
  bool _isLoading = false;
  bool _isBusyAction = false;
  String? _errorMessage;

  double _totalSalesValue = 0.0;
  int _ordersInItems = 0;
  double _ordersInTonns = 0.0;
  double _cashSalesTopValue = 0.0;
  double _cashSalesBottomValue = 0.0;

  String? _dateFrom;
  String? _dateTo;
  String? _deletionDateFrom;
  String? _deletionDateTo;
  String _searchQuery = '';

  List<String> _availableDates = const [];
  List<DaybookOrderEntry> _orders = const [];

  DaybookManagementProvider() {
    loadDaybook();
  }

  DaybookSubPage get currentPage => _currentPage;
  bool get isSidebarOpen => _isSidebarOpen;
  bool get isLoading => _isLoading;
  bool get isBusyAction => _isBusyAction;
  String? get errorMessage => _errorMessage;

  String get totalSalesFormatted => _formatRupees(_totalSalesValue, decimals: 0);
  int get ordersInItems => _ordersInItems;
  String get ordersInTonnsFormatted =>
      _ordersInTonns == _ordersInTonns.roundToDouble()
          ? _ordersInTonns.toStringAsFixed(0)
          : _ordersInTonns.toStringAsFixed(2);
  String get cashSalesTopFormatted =>
      '₹ ${_formatNumber(_cashSalesTopValue, decimals: 0)}';
  String get cashSalesBottomFormatted =>
      '₹ ${_formatNumber(_cashSalesBottomValue, decimals: 0)}';

  String? get dateFrom => _dateFrom;
  String? get dateTo => _dateTo;
  String? get deletionDateFrom => _deletionDateFrom;
  String? get deletionDateTo => _deletionDateTo;
  String get searchQuery => _searchQuery;
  List<String> get availableDates => _availableDates;

  List<DaybookOrderEntry> get filteredOrders {
    final q = _searchQuery.trim().toLowerCase();
    return _orders.where((o) {
      if (_dateFrom != null &&
          o.dateKey.isNotEmpty &&
          o.dateKey.compareTo(_dateFrom!) < 0) {
        return false;
      }
      if (_dateTo != null &&
          o.dateKey.isNotEmpty &&
          o.dateKey.compareTo(_dateTo!) > 0) {
        return false;
      }
      if (q.isEmpty) return true;
      return o.companyName.toLowerCase().contains(q) ||
          o.orderCode.toLowerCase().contains(q) ||
          o.customerName.toLowerCase().contains(q) ||
          o.phone.toLowerCase().contains(q) ||
          o.referenceCode.toLowerCase().contains(q) ||
          o.lines.any((l) => l.itemLabel.toLowerCase().contains(q));
    }).toList();
  }

  String _formatNumber(double val, {int decimals = 2}) {
    final fixed = val.toStringAsFixed(decimals);
    final parts = fixed.split('.');
    final intPart = parts[0];
    final sign = intPart.startsWith('-') ? '-' : '';
    final digits = intPart.replaceAll('-', '');

    if (digits.length <= 3) {
      return '$sign$digits${parts.length > 1 ? '.${parts[1]}' : ''}';
    }

    final last3 = digits.substring(digits.length - 3);
    final rest = digits.substring(0, digits.length - 3);
    final groupedRest = rest.replaceAllMapped(
      RegExp(r'(\d)(?=(\d{2})+(?!\d))'),
      (m) => '${m[1]},',
    );
    return '$sign$groupedRest,$last3${parts.length > 1 ? '.${parts[1]}' : ''}';
  }

  String _formatRupees(double val, {int decimals = 2}) =>
      '₹${_formatNumber(val, decimals: decimals)}';

  String _formatDateKey(dynamic rawTs) {
    if (rawTs == null) return '';
    final dt = rawTs is DateTime ? rawTs : DateTime.tryParse(rawTs.toString());
    if (dt == null) {
      final s = rawTs.toString();
      return s.length >= 10 ? s.substring(0, 10) : '';
    }
    final local = dt.toLocal();
    final y = local.year.toString().padLeft(4, '0');
    final m = local.month.toString().padLeft(2, '0');
    final d = local.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  String _formatTimestamp(dynamic rawTs) {
    if (rawTs == null) return '';
    final dt = rawTs is DateTime ? rawTs : DateTime.tryParse(rawTs.toString());
    if (dt == null) return rawTs.toString();
    final local = dt.toLocal();
    const months = [
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December',
    ];
    final monthName = months[(local.month - 1).clamp(0, 11)];
    final hh = local.hour.toString().padLeft(2, '0');
    final mm = local.minute.toString().padLeft(2, '0');
    return '$monthName ${local.day},${local.year} | $hh:$mm';
  }

  double _extractMeasuredTonns(Map<String, dynamic>? salesOrder) {
    if (salesOrder == null) return 0.0;
    final rawWeights = salesOrder['measuredWeights'] ?? salesOrder['measured_weights'];
    if (rawWeights is! List || rawWeights.isEmpty) return 0.0;

    double kgSum = 0.0;
    for (final entry in rawWeights) {
      if (entry is! Map) continue;
      final wm = Map<String, dynamic>.from(entry);
      final exactStr = (wm['exactWeightKg'] ?? wm['exact_weight_kg'] ?? '')
          .toString()
          .replaceAll(RegExp(r'[^0-9.]'), '');
      final kg = double.tryParse(exactStr);
      if (kg != null && kg > 0) {
        kgSum += kg;
      }
    }
    return kgSum > 0 ? kgSum / 1000.0 : 0.0;
  }

  Future<void> loadDaybook({bool silent = false}) async {
    if (!silent) {
      _isLoading = true;
      _errorMessage = null;
      notifyListeners();
    }

    try {
      Map<String, dynamic> daybookRes = const {};
      Map<String, dynamic> salesRes = const {};

      try {
        daybookRes = await ErpApiClient.instance.get('/api/daybook');
      } catch (_) {}

      try {
        salesRes = await ErpApiClient.instance.get('/api/sales/overview');
      } catch (_) {}

      final rawEntries = daybookRes['entries'];
      final summary = daybookRes['summary'] is Map
          ? Map<String, dynamic>.from(daybookRes['summary'] as Map)
          : const <String, dynamic>{};

      final rawSalesOrders = salesRes['orders'];
      final salesOrderByCode = <String, Map<String, dynamic>>{};
      if (rawSalesOrders is List) {
        for (final entry in rawSalesOrders) {
          if (entry is Map) {
            final m = Map<String, dynamic>.from(entry);
            final code = (m['orderCode'] ?? m['order_code'] ?? '')
                .toString()
                .replaceFirst(RegExp(r'^Order\s+', caseSensitive: false), '')
                .replaceAll('#', '')
                .trim();
            if (code.isNotEmpty) {
              salesOrderByCode[code] = m;
            }
          }
        }
      }

      final parsedOrders = <DaybookOrderEntry>[];
      final dateSet = <String>{};

      double totalSales = 0.0;
      int totalItems = 0;
      double totalTonns = 0.0;
      double cashReceivedTotal = 0.0;
      double receivableTotal = 0.0;

      if (rawEntries is List && rawEntries.isNotEmpty) {
        for (var i = 0; i < rawEntries.length; i++) {
          if (rawEntries[i] is! Map) continue;
          final row = Map<String, dynamic>.from(rawEntries[i] as Map);
          final refCode = (row['reference_code'] ?? row['referenceCode'] ?? '')
              .toString()
              .replaceFirst(RegExp(r'^Order\s+', caseSensitive: false), '')
              .replaceAll('#', '')
              .trim();
          final entryType =
              (row['entry_type'] ?? row['entryType'] ?? 'cash_received')
                  .toString()
                  .toLowerCase();
          final rawAmt = row['amount'] ?? 0;
          final amt = rawAmt is num
              ? rawAmt.toDouble()
              : double.tryParse(rawAmt.toString()) ?? 0.0;

          final matchedSales =
              refCode.isNotEmpty ? salesOrderByCode[refCode] : null;
          final rawItems = matchedSales?['lineItems'] ?? matchedSales?['items'];
          final lines = <DaybookLineEntry>[];
          int orderItemCount = 0;
          double orderTonns = _extractMeasuredTonns(matchedSales);

          if (rawItems is List && rawItems.isNotEmpty) {
            for (final it in rawItems) {
              if (it is! Map) continue;
              final im = Map<String, dynamic>.from(it);
              final label = (im['name'] ??
                      im['productType'] ??
                      im['product_type'] ??
                      'Item')
                  .toString()
                  .trim();
              final qtyNum = im['qty'] is num
                  ? (im['qty'] as num).toDouble()
                  : double.tryParse((im['qty'] ?? '0').toString()) ?? 0.0;
              final unit = (im['unit'] ?? 'pcs').toString().trim();
              lines.add(
                DaybookLineEntry(
                  itemLabel: label,
                  qtyLabel:
                      '${qtyNum == qtyNum.roundToDouble() ? qtyNum.toInt() : qtyNum}$unit',
                ),
              );
              orderItemCount += qtyNum.round();
              if (orderTonns == 0.0) {
                if (unit.toLowerCase().contains('ton')) {
                  orderTonns += qtyNum;
                } else if (unit.toLowerCase() == 'kg') {
                  orderTonns += qtyNum / 1000.0;
                }
              }
            }
          }

          if (lines.isEmpty) {
            final titleStr = (row['title'] ?? 'Daybook Entry').toString();
            lines.add(
              DaybookLineEntry(
                itemLabel: titleStr,
                qtyLabel: entryType.replaceAll('_', ' '),
              ),
            );
            orderItemCount = 1;
          }

          final createdAtRaw =
              row['created_at'] ?? row['createdAt'] ?? matchedSales?['orderDate'];
          final dateKey = _formatDateKey(createdAtRaw);
          if (dateKey.isNotEmpty) {
            dateSet.add(dateKey);
          }

          final companyName = (matchedSales?['customerName'] ??
                  matchedSales?['customer_name'] ??
                  row['title'] ??
                  'Ledger Entry')
              .toString();
          final customerName = (matchedSales?['contactPerson'] ??
                  matchedSales?['contact_person'] ??
                  companyName)
              .toString();
          final phone = (matchedSales?['phone'] ?? '').toString();
          final orderCode = refCode.isNotEmpty ? '#$refCode' : '#DB-${row['id'] ?? i + 1}';

          final salesStatus =
              (matchedSales?['statusLabel'] ?? matchedSales?['status_label'] ?? '')
                  .toString()
                  .trim();
          final statusLabel = salesStatus.isNotEmpty
              ? salesStatus
              : (entryType == 'sales_receivable'
                  ? 'Credit / Due'
                  : (entryType == 'expense' || entryType == 'cash_paid'
                      ? 'Paid Out'
                      : 'Paid/Billed'));

          parsedOrders.add(
            DaybookOrderEntry(
              id: (row['id'] ?? 'DB-$i').toString(),
              companyName: companyName,
              orderCode: orderCode,
              statusLabel: statusLabel,
              lines: lines.take(3).toList(),
              customerName: customerName,
              phone: phone,
              referenceCode:
                  refCode.isNotEmpty ? refCode : (row['id'] ?? '').toString(),
              amountLabel: '₹ ${_formatNumber(amt, decimals: 2)}',
              amountValue: amt,
              weightTonns: orderTonns,
              itemsCount: orderItemCount,
              paymentMode: entryType,
              timestampLabel: _formatTimestamp(createdAtRaw),
              dateKey: dateKey,
            ),
          );

          totalSales += amt;
          totalItems += orderItemCount;
          totalTonns += orderTonns;
          if (entryType == 'cash_received') {
            cashReceivedTotal += amt;
          } else if (entryType == 'sales_receivable') {
            receivableTotal += amt;
          }
        }
      }

      if (summary.isNotEmpty) {
        final sCash = summary['cashReceived'];
        final sRecv = summary['salesReceivable'];
        cashReceivedTotal = sCash is num
            ? sCash.toDouble()
            : double.tryParse((sCash ?? '0').toString()) ?? cashReceivedTotal;
        receivableTotal = sRecv is num
            ? sRecv.toDouble()
            : double.tryParse((sRecv ?? '0').toString()) ?? receivableTotal;
        if (totalSales == 0) {
          totalSales = cashReceivedTotal + receivableTotal;
        }
      }

      final sortedDates = dateSet.toList()..sort((a, b) => b.compareTo(a));

      _orders = parsedOrders;
      _availableDates = sortedDates;
      _totalSalesValue = totalSales;
      _ordersInItems = totalItems;
      _ordersInTonns = totalTonns;
      _cashSalesTopValue = cashReceivedTotal;
      _cashSalesBottomValue = receivableTotal;
      _errorMessage = null;
    } catch (e) {
      _errorMessage = e.toString().replaceFirst('Exception: ', '');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void toggleSidebar() {
    _isSidebarOpen = !_isSidebarOpen;
    notifyListeners();
  }

  void setSidebarOpen(bool open) {
    _isSidebarOpen = open;
    notifyListeners();
  }

  void openPage(DaybookSubPage page) {
    _currentPage = page;
    notifyListeners();
  }

  void setDateFrom(String? value) {
    _dateFrom = value;
    notifyListeners();
  }

  void setDateTo(String? value) {
    _dateTo = value;
    notifyListeners();
  }

  void setDeletionDateFrom(String? value) {
    _deletionDateFrom = value;
    notifyListeners();
  }

  void setDeletionDateTo(String? value) {
    _deletionDateTo = value;
    notifyListeners();
  }

  void setSearchQuery(String query) {
    _searchQuery = query;
    notifyListeners();
  }

  Future<bool> addDaybookEntry({
    required String entryType,
    required String title,
    required double amount,
    String referenceCode = '',
  }) async {
    _isBusyAction = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await ErpApiClient.instance.post('/api/daybook', {
        'entryType': entryType,
        'title': title.trim(),
        'amount': amount,
        'referenceCode': referenceCode.trim(),
      });
      await loadDaybook(silent: true);
      return true;
    } catch (e) {
      _errorMessage = e.toString().replaceFirst('Exception: ', '');
      return false;
    } finally {
      _isBusyAction = false;
      notifyListeners();
    }
  }

  String buildPlainTextReport() {
    final rows = filteredOrders;
    final buf = StringBuffer()
      ..writeln('STEEL SUVIDHA ERP - DAYBOOK REPORT')
      ..writeln('Total Sales: $totalSalesFormatted')
      ..writeln(
          'Total Items: $_ordersInItems | Total Tonns: $ordersInTonnsFormatted')
      ..writeln(
          'Cash Received: $cashSalesTopFormatted | Receivables: $cashSalesBottomFormatted')
      ..writeln('------------------------------------------------------------');
    for (final r in rows) {
      buf.writeln(
        '${r.orderCode} | ${r.companyName} | ${r.customerName} | ${r.amountLabel} | ${r.statusLabel} | ${r.timestampLabel}',
      );
      for (final line in r.lines) {
        buf.writeln('   - ${line.itemLabel}: ${line.qtyLabel}');
      }
    }
    return buf.toString();
  }

  String buildSpreadsheetXml() {
    String esc(String input) => input
        .replaceAll('&', '&amp;')
        .replaceAll('<', '&lt;')
        .replaceAll('>', '&gt;')
        .replaceAll('"', '&quot;');

    final b = StringBuffer()
      ..writeln('<?xml version="1.0"?>')
      ..writeln('<Workbook xmlns="urn:schemas-microsoft-com:office:spreadsheet" '
          'xmlns:ss="urn:schemas-microsoft-com:office:spreadsheet">')
      ..writeln('<Worksheet ss:Name="Daybook">')
      ..writeln('<Table>')
      ..writeln('<Row>'
          '<Cell><Data ss:Type="String">Order Code</Data></Cell>'
          '<Cell><Data ss:Type="String">Company</Data></Cell>'
          '<Cell><Data ss:Type="String">Customer</Data></Cell>'
          '<Cell><Data ss:Type="String">Phone</Data></Cell>'
          '<Cell><Data ss:Type="String">Reference</Data></Cell>'
          '<Cell><Data ss:Type="String">Status</Data></Cell>'
          '<Cell><Data ss:Type="String">Amount</Data></Cell>'
          '<Cell><Data ss:Type="String">Timestamp</Data></Cell>'
          '</Row>');

    for (final o in filteredOrders) {
      b.writeln('<Row>'
          '<Cell><Data ss:Type="String">${esc(o.orderCode)}</Data></Cell>'
          '<Cell><Data ss:Type="String">${esc(o.companyName)}</Data></Cell>'
          '<Cell><Data ss:Type="String">${esc(o.customerName)}</Data></Cell>'
          '<Cell><Data ss:Type="String">${esc(o.phone)}</Data></Cell>'
          '<Cell><Data ss:Type="String">${esc(o.referenceCode)}</Data></Cell>'
          '<Cell><Data ss:Type="String">${esc(o.statusLabel)}</Data></Cell>'
          '<Cell><Data ss:Type="Number">${o.amountValue}</Data></Cell>'
          '<Cell><Data ss:Type="String">${esc(o.timestampLabel)}</Data></Cell>'
          '</Row>');
    }

    b
      ..writeln('</Table>')
      ..writeln('</Worksheet>')
      ..writeln('</Workbook>');
    return b.toString();
  }

  String buildPdfDocumentText() {
    final lines = const [
      'STEEL SUVIDHA ERP - DAYBOOK STATEMENT',
      '====================================',
    ].toList();
    lines.add('Total Sales: $totalSalesFormatted');
    lines.add(
        'Cash Received: $cashSalesTopFormatted | Receivables: $cashSalesBottomFormatted');
    lines.add(
        'Total Items: $_ordersInItems | Total Tonns: $ordersInTonnsFormatted');
    lines.add('------------------------------------');
    for (final o in filteredOrders) {
      lines.add(
          '${o.orderCode} - ${o.companyName} (${o.customerName}) : ${o.amountLabel} [${o.statusLabel}]');
    }

    String pdfEsc(String s) =>
        s.replaceAll('\\', '\\\\').replaceAll('(', '\\(').replaceAll(')', '\\)');

    final contentStream = StringBuffer()
      ..writeln('BT /F1 11 Tf 40 760 Td 16 TL');
    for (final line in lines.take(40)) {
      contentStream.writeln('(${pdfEsc(line)}) Tj T*');
    }
    contentStream.writeln('ET');

    final streamBytes = utf8.encode(contentStream.toString());
    final pdf = StringBuffer()
      ..writeln('%PDF-1.4')
      ..writeln('1 0 obj << /Type /Catalog /Pages 2 0 R >> endobj')
      ..writeln('2 0 obj << /Type /Pages /Kids [3 0 R] /Count 1 >> endobj')
      ..writeln('3 0 obj << /Type /Page /Parent 2 0 R /MediaBox [0 0 612 792] '
          '/Resources << /Font << /F1 4 0 R >> >> /Contents 5 0 R >> endobj')
      ..writeln('4 0 obj << /Type /Font /Subtype /Type1 /BaseFont /Helvetica >> endobj')
      ..writeln('5 0 obj << /Length ${streamBytes.length} >> stream')
      ..write(contentStream.toString())
      ..writeln('endstream endobj')
      ..writeln('xref')
      ..writeln('0 6')
      ..writeln('0000000000 65535 f ')
      ..writeln('%%EOF');
    return pdf.toString();
  }

  Future<String> copyReportToClipboard(String content) async {
    await Clipboard.setData(ClipboardData(text: content));
    return content;
  }

  Future<bool> exportToExternalDatabase({
    required String targetHost,
    required String targetDatabase,
  }) async {
    _isBusyAction = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await ErpApiClient.instance.post('/api/daybook/export-external', {
        'targetHost': targetHost.trim(),
        'targetDatabase': targetDatabase.trim(),
        'dateFrom': _dateFrom,
        'dateTo': _dateTo,
        'entries': filteredOrders
            .map(
              (o) => {
                'id': o.id,
                'orderCode': o.orderCode,
                'companyName': o.companyName,
                'customerName': o.customerName,
                'amount': o.amountValue,
                'status': o.statusLabel,
                'dateKey': o.dateKey,
              },
            )
            .toList(),
      });
      return true;
    } catch (e) {
      _errorMessage = e.toString().replaceFirst('Exception: ', '');
      return false;
    } finally {
      _isBusyAction = false;
      notifyListeners();
    }
  }

  Future<bool> confirmDangerAction({
    required DaybookDangerAction action,
    required String password,
  }) async {
    if (password.trim().isEmpty) {
      _errorMessage = 'Please enter admin password';
      notifyListeners();
      return false;
    }

    _isBusyAction = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final backendAction = action == DaybookDangerAction.deleteDaybook
          ? 'deleteDaybook'
          : 'clearDaybookHistory';

      await ErpApiClient.instance.post('/api/daybook/danger', {
        'action': backendAction,
        'password': password.trim(),
        'dateFrom': _deletionDateFrom,
        'dateTo': _deletionDateTo,
      });

      await loadDaybook(silent: true);
      return true;
    } catch (e) {
      _errorMessage = e.toString().replaceFirst('Exception: ', '');
      return false;
    } finally {
      _isBusyAction = false;
      notifyListeners();
    }
  }
}