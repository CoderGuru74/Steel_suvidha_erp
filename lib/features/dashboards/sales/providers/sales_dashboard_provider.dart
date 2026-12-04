import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import '../../../../core/network/erp_api_client.dart';
import '../models/sales_models.dart';

enum SalesPanelPage {
  storeDashboard('Store Dashboard'),
  customersDashboard('Customers dashboard'),
  inventoryManagement('Inventory Management'),
  orderInvoice('Order Invoice'),
  orderDetails('Order Details');

  final String label;
  const SalesPanelPage(this.label);
}

enum OrderFilterChip {
  all('All'),
  estimateSent('Estimate Sent'),
  inProcessing('In Processing'),
  processedWeight('Processed Weight'),
  readyForBilling('Ready for Billing');

  final String label;
  const OrderFilterChip(this.label);
}

class SalesDashboardProvider extends ChangeNotifier {
  SalesPanelPage _currentPage = SalesPanelPage.storeDashboard;
  OrderFilterChip _orderFilter = OrderFilterChip.all;
  bool _isSidebarOpen = false;
  bool _isLoading = false;
  String? _errorMessage;

  String _customerSearch = '';
  String _orderSearch = '';
  int _customerPage = 1;
  int _orderPage = 1;

  int _todaysOrdersCount = 0;
  int _ordersInProcessingCount = 0;
  int _pendingEstimatesCount = 0;

  final List<SalesOrderRecord> _orders = [];
  final List<SalesCustomerRecord> _customers = [];
  final List<SalesInventoryDraftItem> _draftItems = [];

  SalesOrderRecord? _selectedInvoiceOrder;
  SalesCustomerRecord? _selectedCustomer;

  static const int _pageSize = 6;

  SalesDashboardProvider() {
    loadOverview();
  }

  SalesPanelPage get currentPage => _currentPage;
  OrderFilterChip get orderFilter => _orderFilter;
  bool get isSidebarOpen => _isSidebarOpen;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  int get todaysOrdersCount => _todaysOrdersCount;
  int get ordersInProcessingCount => _ordersInProcessingCount;
  int get pendingEstimatesCount => _pendingEstimatesCount;

  List<SalesOrderRecord> get allOrders => List.unmodifiable(_orders);
  List<SalesCustomerRecord> get allCustomers => List.unmodifiable(_customers);
  List<SalesInventoryDraftItem> get draftItems => List.unmodifiable(_draftItems);
  SalesOrderRecord? get selectedInvoiceOrder => _selectedInvoiceOrder;
  SalesCustomerRecord? get selectedCustomer => _selectedCustomer;

  int get customerPage => _customerPage;
  int get orderPage => _orderPage;

  Future<void> loadOverview() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final data = await ErpApiClient.instance.get('/api/sales/overview');
      final stats = data['stats'] is Map
          ? Map<String, dynamic>.from(data['stats'] as Map)
          : <String, dynamic>{};

      _todaysOrdersCount = (stats['todaysOrders'] as num?)?.toInt() ?? 0;
      _ordersInProcessingCount =
          (stats['ordersInProcessing'] as num?)?.toInt() ?? 0;
      _pendingEstimatesCount =
          (stats['pendingEstimates'] as num?)?.toInt() ?? 0;

      final rawOrders = (data['orders'] as List<dynamic>? ?? const []);
      _orders
        ..clear()
        ..addAll(
          rawOrders.whereType().map(
                (m) => SalesOrderRecord.fromJson(Map<String, dynamic>.from(m)),
              ),
        );

      final rawCustomers = (data['customers'] as List<dynamic>? ?? const []);
      _customers
        ..clear()
        ..addAll(
          rawCustomers.whereType().map(
                (m) =>
                    SalesCustomerRecord.fromJson(Map<String, dynamic>.from(m)),
              ),
        );

      if (_selectedCustomer != null) {
        final cMatch = _customers.where((c) => c.id == _selectedCustomer!.id);
        _selectedCustomer = cMatch.isNotEmpty
            ? cMatch.first
            : (_customers.isNotEmpty ? _customers.first : null);
      } else if (_customers.isNotEmpty) {
        _selectedCustomer = _customers.first;
      }

      if (_selectedInvoiceOrder != null) {
        final oMatch =
            _orders.where((o) => o.id == _selectedInvoiceOrder!.id);
        _selectedInvoiceOrder = oMatch.isNotEmpty
            ? oMatch.first
            : (_orders.isNotEmpty ? _orders.first : null);
      } else if (_orders.isNotEmpty) {
        _selectedInvoiceOrder = _orders.first;
      }
    } catch (e) {
      _errorMessage = e.toString().replaceFirst('Exception: ', '');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  bool _matchesOrderFilter(SalesOrderRecord o) {
    final st = o.statusLabel.toLowerCase();
    return switch (_orderFilter) {
      OrderFilterChip.all => true,
      OrderFilterChip.estimateSent =>
        st.contains('estimate') || st.contains('pending'),
      OrderFilterChip.inProcessing => st.contains('in processing'),
      OrderFilterChip.processedWeight =>
        st.contains('processed weight') || o.measuredWeights.isNotEmpty,
      OrderFilterChip.readyForBilling =>
        st.contains('billing') ||
            st.contains('processed weight') ||
            st.contains('paid'),
    };
  }

  List<SalesCustomerRecord> get pagedCustomers {
    final q = _customerSearch.trim().toLowerCase();
    final filtered = q.isEmpty
        ? _customers
        : _customers
            .where(
              (c) =>
                  c.companyName.toLowerCase().contains(q) ||
                  c.contactPerson.toLowerCase().contains(q) ||
                  c.phone.toLowerCase().contains(q) ||
                  c.gstin.toLowerCase().contains(q),
            )
            .toList();

    final totalPages = (filtered.length / _pageSize).ceil().clamp(1, 999);
    if (_customerPage > totalPages) _customerPage = 1;
    final start = ((_customerPage - 1) * _pageSize).clamp(0, filtered.length);
    final end = (start + _pageSize).clamp(0, filtered.length);
    return filtered.sublist(start, end);
  }

  int get totalCustomerPages {
    final q = _customerSearch.trim().toLowerCase();
    final count = q.isEmpty
        ? _customers.length
        : _customers
            .where(
              (c) =>
                  c.companyName.toLowerCase().contains(q) ||
                  c.contactPerson.toLowerCase().contains(q) ||
                  c.phone.toLowerCase().contains(q) ||
                  c.gstin.toLowerCase().contains(q),
            )
            .length;
    return (count / _pageSize).ceil().clamp(1, 999);
  }

  List<SalesOrderRecord> get pagedOrders {
    final q = _orderSearch.trim().toLowerCase();
    final filtered = _orders.where((o) {
      final matchesSearch = q.isEmpty ||
          o.orderCode.toLowerCase().contains(q) ||
          o.customerName.toLowerCase().contains(q) ||
          o.contactPerson.toLowerCase().contains(q) ||
          o.statusLabel.toLowerCase().contains(q) ||
          o.itemsSummary.toLowerCase().contains(q);
      return _matchesOrderFilter(o) && matchesSearch;
    }).toList();

    final totalPages = (filtered.length / _pageSize).ceil().clamp(1, 999);
    if (_orderPage > totalPages) _orderPage = 1;
    final start = ((_orderPage - 1) * _pageSize).clamp(0, filtered.length);
    final end = (start + _pageSize).clamp(0, filtered.length);
    return filtered.sublist(start, end);
  }

  int get totalOrderPages {
    final q = _orderSearch.trim().toLowerCase();
    final filteredCount = _orders.where((o) {
      final matchesSearch = q.isEmpty ||
          o.orderCode.toLowerCase().contains(q) ||
          o.customerName.toLowerCase().contains(q) ||
          o.contactPerson.toLowerCase().contains(q) ||
          o.statusLabel.toLowerCase().contains(q) ||
          o.itemsSummary.toLowerCase().contains(q);
      return _matchesOrderFilter(o) && matchesSearch;
    }).length;
    return (filteredCount / _pageSize).ceil().clamp(1, 999);
  }

  void toggleSidebar() {
    _isSidebarOpen = !_isSidebarOpen;
    notifyListeners();
  }

  void setSidebarOpen(bool open) {
    _isSidebarOpen = open;
    notifyListeners();
  }

  void openPage(SalesPanelPage page) {
    _currentPage = page;
    notifyListeners();
  }

  void selectCustomer(SalesCustomerRecord customer) {
    _selectedCustomer = customer;
    notifyListeners();
  }

  void setOrderFilter(OrderFilterChip chip) {
    _orderFilter = chip;
    _orderPage = 1;
    notifyListeners();
  }

  void setCustomerSearch(String query) {
    _customerSearch = query;
    _customerPage = 1;
    notifyListeners();
  }

  void setOrderSearch(String query) {
    _orderSearch = query;
    _orderPage = 1;
    notifyListeners();
  }

  void setCustomerPage(int page) {
    _customerPage = page.clamp(1, totalCustomerPages);
    notifyListeners();
  }

  void nextCustomerPage() {
    _customerPage =
        _customerPage >= totalCustomerPages ? 1 : _customerPage + 1;
    notifyListeners();
  }

  void setOrderPage(int page) {
    _orderPage = page.clamp(1, totalOrderPages);
    notifyListeners();
  }

  void nextOrderPage() {
    _orderPage = _orderPage >= totalOrderPages ? 1 : _orderPage + 1;
    notifyListeners();
  }

  void openInvoiceForOrder(SalesOrderRecord order) {
    _selectedInvoiceOrder = order;
    _currentPage = SalesPanelPage.orderInvoice;
    notifyListeners();
  }

  Future<bool> addCustomer({
    required String companyName,
    required String contactPerson,
    required String phone,
    required String gstin,
  }) async {
    if (companyName.trim().isEmpty || contactPerson.trim().isEmpty) {
      _errorMessage = 'Company name and contact person are required';
      notifyListeners();
      return false;
    }

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final res = await ErpApiClient.instance.post(
        '/api/sales/customers',
        <String, dynamic>{
          'companyName': companyName.trim(),
          'contactPerson': contactPerson.trim(),
          'phone': phone.trim(),
          'gstin': gstin.trim(),
        },
      );
      if (res['customer'] is Map) {
        final created = SalesCustomerRecord.fromJson(
          Map<String, dynamic>.from(res['customer'] as Map),
        );
        _customers.insert(0, created);
        _selectedCustomer = created;
      }
      _customerPage = 1;
      return true;
    } catch (e) {
      _errorMessage = e.toString().replaceFirst('Exception: ', '');
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void addDraftInventoryItem(SalesInventoryDraftItem item) {
    _draftItems.add(item);
    notifyListeners();
  }

  void removeDraftInventoryItem(String id) {
    _draftItems.removeWhere((item) => item.id == id);
    notifyListeners();
  }

  Future<bool> createOrderFromDraftAndOpenInvoice({
    SalesCustomerRecord? customer,
  }) async {
    if (_draftItems.isEmpty) {
      _errorMessage = 'Add at least one item before creating an estimate';
      notifyListeners();
      return false;
    }

    final targetCustomer = customer ??
        _selectedCustomer ??
        (_customers.isNotEmpty ? _customers.first : null);

    if (targetCustomer == null) {
      _errorMessage = 'Add or select a customer before creating an order';
      notifyListeners();
      return false;
    }

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final payload = <String, dynamic>{
        'customerId': int.tryParse(targetCustomer.id),
        'customerName': targetCustomer.companyName,
        'contactPerson': targetCustomer.contactPerson,
        'phone': targetCustomer.phone,
        'gstin': targetCustomer.gstin,
        'statusLabel': 'Estimate Sent',
        'items': _draftItems
            .map(
              (d) => <String, dynamic>{
                'productType': d.productType,
                'brand': d.brand,
                'specification': d.specification,
                'grade': d.grade,
                'length': d.length,
                'qty': d.parsedQty,
                'rate': d.parsedRate,
              },
            )
            .toList(),
      };

      final res = await ErpApiClient.instance.post('/api/sales/orders', payload);
      if (res['order'] is Map) {
        final createdOrder = SalesOrderRecord.fromJson(
          Map<String, dynamic>.from(res['order'] as Map),
        );
        _orders.insert(0, createdOrder);
        _selectedInvoiceOrder = createdOrder;
        _draftItems.clear();
        _currentPage = SalesPanelPage.orderInvoice;
      }
      await loadOverview();
      return true;
    } catch (e) {
      _errorMessage = e.toString().replaceFirst('Exception: ', '');
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> sendSelectedOrderToProcessing() async {
    final current = _selectedInvoiceOrder;
    if (current == null || current.id.isEmpty) return false;

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final res = await ErpApiClient.instance.patch(
        '/api/sales/orders/${Uri.encodeComponent(current.id)}/status',
        <String, dynamic>{'statusLabel': 'In Processing'},
      );
      if (res['order'] is Map) {
        final updated = SalesOrderRecord.fromJson(
          Map<String, dynamic>.from(res['order'] as Map),
        );
        final idx = _orders.indexWhere((o) => o.id == updated.id);
        if (idx != -1) {
          _orders[idx] = updated;
        }
        _selectedInvoiceOrder = updated;
      }
      _currentPage = SalesPanelPage.orderDetails;
      await loadOverview();
      return true;
    } catch (e) {
      _errorMessage = e.toString().replaceFirst('Exception: ', '');
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> collectPaymentForSelectedOrder({
    required String paymentMode,
    required double amount,
    String paymentRef = '',
  }) async {
    final current = _selectedInvoiceOrder;
    if (current == null || current.id.isEmpty) return false;
    if (amount <= 0) {
      _errorMessage = 'Please enter a valid payment amount greater than 0.';
      notifyListeners();
      return false;
    }

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    final cleanMode = paymentMode.trim().isEmpty ? 'Cash' : paymentMode.trim();
    final isCredit = cleanMode.toLowerCase().contains('credit');
    final entryType = isCredit ? 'sales_receivable' : 'cash_received';
    final nextStatus = isCredit ? 'Billed (Credit)' : 'Paid ($cleanMode)';

    try {
      try {
        await ErpApiClient.instance.post('/api/daybook/collect-payment', {
          'orderId': current.id,
          'orderCode': current.orderCode,
          'customerName': current.customerName,
          'contactPerson': current.contactPerson,
          'phone': current.phone,
          'paymentMode': cleanMode,
          'paymentRef': paymentRef.trim(),
          'entryType': entryType,
          'amount': amount,
          'statusLabel': nextStatus,
        });
      } catch (_) {
        await ErpApiClient.instance.post('/api/daybook', {
          'entryType': entryType,
          'title': '${current.customerName} ($cleanMode)',
          'amount': amount,
          'referenceCode': current.orderCode,
        });
      }

      try {
        await ErpApiClient.instance.patch(
          '/api/sales/orders/${Uri.encodeComponent(current.id)}/status',
          <String, dynamic>{
            'statusLabel': nextStatus,
            'paymentMode': cleanMode,
            'paidAmount': amount,
          },
        );
      } catch (_) {}

      final updatedOrder = current.copyWith(
        statusLabel: nextStatus,
        paymentMode: cleanMode,
        paidAmount: amount,
      );
      final idx = _orders.indexWhere((o) => o.id == updatedOrder.id);
      if (idx != -1) {
        _orders[idx] = updatedOrder;
      }
      _selectedInvoiceOrder = updatedOrder;
      await loadOverview();
      return true;
    } catch (e) {
      _errorMessage = e.toString().replaceFirst('Exception: ', '');
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  String buildFullBillText(SalesOrderRecord order, String fallbackStore) {
    final store = order.storeName.isNotEmpty ? order.storeName : fallbackStore;
    final buf = StringBuffer()
      ..writeln('====================================================')
      ..writeln('FULL TAX / SALES BILL - $store')
      ..writeln('====================================================')
      ..writeln('Order Code   : ${order.orderCode}')
      ..writeln('Order Date   : ${order.orderDate}')
      ..writeln('Status Tag   : ${order.statusLabel}')
      ..writeln(
          'Payment Mode : ${order.paymentMode.isNotEmpty ? order.paymentMode : "Pending"}')
      ..writeln('Paid Amount  : ₹ ${order.paidAmount.toStringAsFixed(2)}')
      ..writeln('----------------------------------------------------')
      ..writeln('Customer     : ${order.customerName}')
      ..writeln('Contact      : ${order.contactPerson}')
      ..writeln('Phone        : ${order.phone}')
      ..writeln('GSTIN        : ${order.gstin}')
      ..writeln('----------------------------------------------------')
      ..writeln('ITEMS:');
    for (final item in order.lineItems) {
      buf.writeln(
        '  * ${item.name} | Qty: ${item.qty} | Rate: ₹${item.rate} | Amt: ₹${item.amount}',
      );
    }
    if (order.measuredWeights.isNotEmpty) {
      buf
        ..writeln('----------------------------------------------------')
        ..writeln('PROCESSING TEAM MEASURED WEIGHTS:');
      for (final w in order.measuredWeights) {
        buf.writeln(
          '  * ${w.productNameAndCategory}: Exact ${w.exactWeightKg} Kg (Est: ${w.estimatedLabel})'
          '${w.notes.isNotEmpty ? " | Note: ${w.notes}" : ""}',
        );
      }
      buf.writeln(
        'Total Measured Weight: ${order.totalMeasuredWeightKg.toStringAsFixed(2)} Kg',
      );
    }
    buf
      ..writeln('----------------------------------------------------')
      ..writeln('Sub-total    : ₹ ${order.subTotal}')
      ..writeln('GST          : ₹ ${order.gstAmount}')
      ..writeln('TOTAL AMOUNT : ₹ ${order.totalAmount}')
      ..writeln('====================================================');
    return buf.toString();
  }

  Future<void> copyBillToClipboard(String billText) async {
    await Clipboard.setData(ClipboardData(text: billText));
  }
}