import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import '../../../../core/network/erp_api_client.dart';
import '../models/admin_models.dart';

class AdminDashboardProvider extends ChangeNotifier {
  AdminPanelSection _currentSection = AdminPanelSection.overview;
  bool _isSidebarOpen = false;
  bool _showDataUtilitiesSubView = false;
  bool _isLoading = false;
  String? _errorMessage;

  // KPI & Ledger Metrics
  int _todaysSaleInr = 0;
  int _orderCount = 0;
  int _pendingOrdersTop = 0;
  int _pendingOrdersBottom = 0;
  int _ordersInProcess = 0;
  int _ordersDispatched = 0;
  int _lowStockAlerts = 0;

  int _cashReceivedInr = 0;
  int _salesReceivableInr = 0;
  int _cashPaidInr = 0;
  int _expensesInr = 0;

  // Recent Activity
  List<AdminActivityItem> _activities = const [];

  // Live Staff Directory
  StaffFilterTab _staffTab = StaffFilterTab.allStaff;
  AdminStaffMember? _editingStaff;
  List<AdminStaffMember> _staffMembers = [];

  // Live Branding & Subscription
  StoreBrandingProfile _branding = const StoreBrandingProfile();
  StoreSubscriptionInfo _subscription = const StoreSubscriptionInfo();
  List<SubscriptionInvoiceItem> _invoices = const [];

  // Getters
  AdminPanelSection get currentSection => _currentSection;
  bool get isSidebarOpen => _isSidebarOpen;
  bool get showDataUtilitiesSubView => _showDataUtilitiesSubView;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  int get todaysSaleInr => _todaysSaleInr;
  int get orderCount => _orderCount;
  int get pendingOrdersTop => _pendingOrdersTop;
  int get pendingOrdersBottom => _pendingOrdersBottom;
  int get ordersInProcess => _ordersInProcess;
  int get ordersDispatched => _ordersDispatched;
  int get lowStockAlerts => _lowStockAlerts;

  int get cashReceivedInr => _cashReceivedInr;
  int get salesReceivableInr => _salesReceivableInr;
  int get cashPaidInr => _cashPaidInr;
  int get expensesInr => _expensesInr;

  String get formattedTodaysSale => _formatInr(_todaysSaleInr);
  String get formattedCashReceived => _formatInr(_cashReceivedInr);
  String get formattedSalesReceivable => _formatInr(_salesReceivableInr);
  String get formattedCashPaid => _formatInr(_cashPaidInr);
  String get formattedExpenses => _formatInr(_expensesInr);

  List<AdminActivityItem> get activities => List.unmodifiable(_activities);
  StaffFilterTab get staffTab => _staffTab;
  AdminStaffMember? get editingStaff => _editingStaff;

  List<AdminStaffMember> get filteredStaff {
    if (_staffTab == StaffFilterTab.sales) {
      return _staffMembers
          .where((m) => m.roleLabel.toLowerCase().contains('sales'))
          .toList();
    }
    if (_staffTab == StaffFilterTab.procurement) {
      return _staffMembers
          .where((m) =>
              m.roleLabel.toLowerCase().contains('order') ||
              m.roleLabel.toLowerCase().contains('procurement'))
          .toList();
    }
    return List.unmodifiable(_staffMembers);
  }

  StoreBrandingProfile get branding => _branding;
  StoreSubscriptionInfo get subscription => _subscription.copyWith(
        adminSeatsUsed: _staffMembers
            .where((m) => m.roleLabel.toLowerCase().contains('admin'))
            .length,
        salesSeatsUsed: _staffMembers
            .where((m) => m.roleLabel.toLowerCase().contains('sales'))
            .length,
        procurementSeatsUsed: _staffMembers
            .where((m) =>
                m.roleLabel.toLowerCase().contains('order') ||
                m.roleLabel.toLowerCase().contains('procurement'))
            .length,
      );
  List<SubscriptionInvoiceItem> get invoices => List.unmodifiable(_invoices);

  String formatDateShort(DateTime? dt) {
    if (dt == null) return '-';
    final local = dt.toLocal();
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return '${local.day.toString().padLeft(2, '0')} ${months[local.month - 1]} ${local.year}';
  }

  String _formatInr(int amount) {
    if (amount == 0) return '₹0';
    final isNeg = amount < 0;
    final digits = amount.abs().toString();
    if (digits.length <= 3) {
      return '${isNeg ? '-' : ''}₹$digits';
    }
    final lastThree = digits.substring(digits.length - 3);
    final remaining = digits.substring(0, digits.length - 3);
    final grouped = remaining.replaceAllMapped(
      RegExp(r'(\d)(?=(\d{2})+(?!\d))'),
      (m) => '${m[1]},',
    );
    return '${isNeg ? '-' : ''}₹$grouped,$lastThree';
  }

  int _parseInt(Object? raw) {
    if (raw == null) return 0;
    if (raw is num) return raw.round();
    final cleaned = raw.toString().replaceAll(RegExp(r'[^0-9.-]'), '');
    return double.tryParse(cleaned)?.round() ?? 0;
  }

  DateTime? _parseDate(Object? raw) {
    if (raw == null) return null;
    final s = raw.toString().trim();
    if (s.isEmpty) return null;
    return DateTime.tryParse(s);
  }

  Future<void> loadAllAdminData() async {
    await Future.wait([
      refreshOverview(),
      fetchStaffDirectory(),
      fetchBrandingProfile(),
      fetchSubscription(),
    ]);
  }

  Future<void> refreshOverview() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final data = await ErpApiClient.instance.get('/api/admin/overview');

      _todaysSaleInr = _parseInt(data['todaySale']);
      _orderCount = _parseInt(data['orderCount']);
      final pending = _parseInt(data['pendingOrders']);
      _pendingOrdersTop = pending;
      _pendingOrdersBottom = pending;
      _ordersInProcess = _parseInt(data['inProcessOrders']);
      _ordersDispatched = _parseInt(data['dispatchedOrders']);
      _lowStockAlerts = _parseInt(data['lowStockAlerts']);

      _cashReceivedInr = _parseInt(data['cashReceived']);
      _salesReceivableInr = _parseInt(data['salesReceivable']);
      _cashPaidInr = _parseInt(data['cashPaid']);
      _expensesInr = _parseInt(data['expenses']);

      final rawActivities = (data['recentActivities'] as List<dynamic>?) ?? [];
      final parsed = <AdminActivityItem>[];
      for (int i = 0; i < rawActivities.length; i++) {
        final map = (rawActivities[i] as Map).cast<String, dynamic>();
        final code = (map['order_code'] ?? '').toString().trim();
        final customer = (map['customer_name'] ?? '').toString().trim();
        final status = (map['status'] ?? 'Pending').toString().trim();
        final lowerStatus = status.toLowerCase();
        final isDone = lowerStatus.contains('dispatched') ||
            lowerStatus.contains('completed') ||
            lowerStatus.contains('delivered');
        parsed.add(
          AdminActivityItem(
            id: (map['id'] ?? '').toString(),
            title: code.isNotEmpty
                ? 'Order $code'
                : (customer.isNotEmpty ? customer : 'Order Entry'),
            status: status,
            isCompleted: isDone,
          ),
        );
      }
      _activities = parsed;
    } catch (e) {
      _errorMessage = e.toString().replaceFirst('Exception: ', '');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> fetchStaffDirectory() async {
    try {
      final data = await ErpApiClient.instance.get('/api/admin/staff');
      final list = (data['staff'] as List<dynamic>?) ?? [];
      _staffMembers = list.map((raw) {
        final m = (raw as Map).cast<String, dynamic>();
        return AdminStaffMember(
          id: (m['id'] ?? '').toString(),
          name: (m['full_name'] ?? '').toString(),
          roleLabel: (m['role_label'] ?? 'Sales Team').toString(),
          phone: (m['phone'] ?? '').toString(),
          isActive: m['is_active'] == true,
        );
      }).toList();
      notifyListeners();
    } catch (e) {
      _errorMessage = e.toString().replaceFirst('Exception: ', '');
      notifyListeners();
    }
  }

  Future<void> saveStaffMember({
    required String fullName,
    required String phone,
    required AdminStaffRole role,
  }) async {
    final cleanName = fullName.trim().isEmpty ? 'New Staff' : fullName.trim();
    final cleanPhone = phone.trim();

    _isLoading = true;
    notifyListeners();

    try {
      if (_editingStaff != null) {
        await ErpApiClient.instance.post(
          '/api/admin/staff/${_editingStaff!.id}',
          <String, dynamic>{
            'fullName': cleanName,
            'phone': cleanPhone,
            'roleLabel': role.label,
          },
        );
        _editingStaff = null;
      } else {
        await ErpApiClient.instance.post(
          '/api/admin/staff',
          <String, dynamic>{
            'fullName': cleanName,
            'phone': cleanPhone,
            'roleLabel': role.label,
          },
        );
      }
      await fetchStaffDirectory();
      _currentSection = AdminPanelSection.staffDirectory;
    } catch (e) {
      _errorMessage = e.toString().replaceFirst('Exception: ', '');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> deleteStaffMember(String id) async {
    try {
      await ErpApiClient.instance.delete('/api/admin/staff/$id');
      await fetchStaffDirectory();
    } catch (e) {
      _errorMessage = e.toString().replaceFirst('Exception: ', '');
      notifyListeners();
    }
  }

  Future<void> cycleStaffRole(String id) async {
    final idx = _staffMembers.indexWhere((m) => m.id == id);
    if (idx == -1) return;
    final current = _staffMembers[idx];
    final roles = AdminStaffRole.values;
    final currentIdx = roles.indexWhere((r) => r.label == current.roleLabel);
    final nextRole = roles[(currentIdx + 1) % roles.length];

    try {
      await ErpApiClient.instance.post(
        '/api/admin/staff/$id',
        <String, dynamic>{'roleLabel': nextRole.label},
      );
      await fetchStaffDirectory();
    } catch (e) {
      _errorMessage = e.toString().replaceFirst('Exception: ', '');
      notifyListeners();
    }
  }

  Future<void> fetchBrandingProfile() async {
    try {
      final data = await ErpApiClient.instance.get('/api/admin/branding');
      final b = (data['branding'] as Map?)?.cast<String, dynamic>() ?? {};
      _branding = StoreBrandingProfile(
        storeName: (b['store_name'] ?? 'Steel Suvidha').toString(),
        gstin: (b['gstin'] ?? '').toString(),
        contactNumber: (b['contact_phone'] ?? '').toString(),
        physicalAddress: (b['address'] ?? '').toString(),
        avatarLabel: _branding.avatarLabel,
      );
      notifyListeners();
    } catch (e) {
      _errorMessage = e.toString().replaceFirst('Exception: ', '');
      notifyListeners();
    }
  }

  Future<void> updateBranding({
    required String storeName,
    required String gstin,
    required String contactNumber,
    required String physicalAddress,
  }) async {
    _isLoading = true;
    notifyListeners();
    try {
      final data = await ErpApiClient.instance.post(
        '/api/admin/branding',
        <String, dynamic>{
          'storeName': storeName.trim(),
          'gstin': gstin.trim(),
          'contactNumber': contactNumber.trim(),
          'physicalAddress': physicalAddress.trim(),
        },
      );
      final b = (data['branding'] as Map?)?.cast<String, dynamic>() ?? {};
      _branding = _branding.copyWith(
        storeName: (b['store_name'] ?? storeName.trim()).toString(),
        gstin: (b['gstin'] ?? gstin.trim()).toString(),
        contactNumber: (b['contact_phone'] ?? contactNumber.trim()).toString(),
        physicalAddress: (b['address'] ?? physicalAddress.trim()).toString(),
      );
    } catch (e) {
      _errorMessage = e.toString().replaceFirst('Exception: ', '');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> fetchSubscription() async {
    try {
      final data = await ErpApiClient.instance.get('/api/admin/subscription');
      final s = (data['subscription'] as Map?)?.cast<String, dynamic>() ?? {};
      final rawInvoices = (data['invoices'] as List<dynamic>?) ?? [];

      final qCodeRaw = s['queued_plan_code']?.toString();
      final qNameRaw = s['queued_plan_name']?.toString();
      final qPriceRaw = s['queued_price_inr'];

      _subscription = StoreSubscriptionInfo(
        planCode: (s['plan_code'] ?? 'none').toString(),
        planName: (s['plan_name'] ?? 'No Active Plan').toString(),
        badge: (s['badge'] ?? 'NOT PURCHASED').toString(),
        monthlyPriceInr: _parseInt(s['monthly_price_inr']),
        staffPanelSummary:
            (s['staff_panel_summary'] ?? '0 Admin | 0 Sales | 0 Procurement')
                .toString(),
        featuresSummary: (s['features_summary'] ??
                'Select a plan below to activate your store subscription')
            .toString(),
        adminSeatsUsed: _subscription.adminSeatsUsed,
        adminSeatsLimit: _parseInt(s['admin_seats_limit']),
        salesSeatsUsed: _subscription.salesSeatsUsed,
        salesSeatsLimit: _parseInt(s['sales_seats_limit']),
        procurementSeatsUsed: _subscription.procurementSeatsUsed,
        procurementSeatsLimit: _parseInt(s['procurement_seats_limit']),
        startsAt: _parseDate(s['starts_at']),
        expiresAt: _parseDate(s['expires_at']),
        queuedPlanCode:
            (qCodeRaw != null && qCodeRaw.isNotEmpty) ? qCodeRaw : null,
        queuedPlanName:
            (qNameRaw != null && qNameRaw.isNotEmpty) ? qNameRaw : null,
        queuedPriceInr: qPriceRaw != null ? _parseInt(qPriceRaw) : null,
        queuedStaffSummary: s['queued_staff_summary']?.toString(),
        queuedStartsAt: _parseDate(s['queued_starts_at']),
        queuedExpiresAt: _parseDate(s['queued_expires_at']),
      );

      _invoices = rawInvoices.map((raw) {
        final m = (raw as Map).cast<String, dynamic>();
        return SubscriptionInvoiceItem(
          id: (m['id'] ?? '').toString(),
          invoiceCode: (m['invoice_code'] ?? '').toString(),
          planName: (m['plan_name'] ?? '').toString(),
          amountInr: _parseInt(m['amount_inr']),
          status: (m['status'] ?? 'Paid').toString(),
          paymentGateway: (m['payment_gateway'] ?? 'Razorpay').toString(),
          razorpayPaymentId: (m['razorpay_payment_id'] ?? '').toString(),
          storeName: (m['store_name'] ?? 'Steel Suvidha').toString(),
          periodStart: _parseDate(m['billing_period_start']),
          periodEnd: _parseDate(m['billing_period_end']),
          createdAt: _parseDate(m['created_at']),
        );
      }).toList();

      notifyListeners();
    } catch (e) {
      _errorMessage = e.toString().replaceFirst('Exception: ', '');
      notifyListeners();
    }
  }

  Future<bool> purchasePlan(
    String planCode, {
    String? razorpayPaymentId,
    String? storeName,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      await ErpApiClient.instance.post(
        '/api/admin/subscription/purchase',
        <String, dynamic>{
          'planCode': planCode,
          'razorpayPaymentId': razorpayPaymentId ?? '',
          'storeName': storeName ?? _branding.storeName,
        },
      );
      await fetchSubscription();
      return true;
    } catch (e) {
      _errorMessage = e.toString().replaceFirst('Exception: ', '');
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<String> saveBillToLocalStorage(SubscriptionInvoiceItem inv) async {
    final dir = await getApplicationDocumentsDirectory();
    final billsDir = Directory('${dir.path}/SteelSuvidha_Bills');
    if (!await billsDir.exists()) {
      await billsDir.create(recursive: true);
    }

    final file = File('${billsDir.path}/${inv.invoiceCode}.txt');
    final content = '''
============================================================
                STEEL SUVIDHA — TAX / SUBSCRIPTION BILL
============================================================
Bill Number      : ${inv.invoiceCode}
Payment Status   : ${inv.status}
Gateway          : ${inv.paymentGateway}
Payment Ref ID   : ${inv.razorpayPaymentId.isNotEmpty ? inv.razorpayPaymentId : 'N/A'}
------------------------------------------------------------
Billed To Store  : ${inv.storeName}
GSTIN            : ${_branding.gstin.isNotEmpty ? _branding.gstin : 'Not Provided'}
Store Address    : ${_branding.physicalAddress.isNotEmpty ? _branding.physicalAddress : 'Not Provided'}
------------------------------------------------------------
Plan Purchased   : ${inv.planName}
Valid From       : ${formatDateShort(inv.periodStart)}
Valid Till       : ${formatDateShort(inv.periodEnd)}
Amount Paid (INR): ₹${inv.amountInr}
Bill Generated   : ${formatDateShort(inv.createdAt ?? DateTime.now())}
============================================================
Thank you for doing business with Steel Suvidha.
Support: hello@steelsuvidha.in
''';

    await file.writeAsString(content);
    return file.path;
  }

  Future<void> addStockEntry(int amountInr, int units) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await ErpApiClient.instance.post(
        '/api/orders',
        <String, dynamic>{
          'customerName': 'Store Stock Entry',
          'companyName': _branding.storeName.isNotEmpty
              ? _branding.storeName
              : 'Steel Suvidha',
          'itemsSummary': 'Stock Entry X $units Units',
          'totalAmount': amountInr,
          'paymentMode': 'Cash',
        },
      );
      await refreshOverview();
    } catch (e) {
      _errorMessage = e.toString().replaceFirst('Exception: ', '');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> deleteOrder(String orderId) async {
    if (orderId.trim().isEmpty) return;
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await ErpApiClient.instance.delete('/api/orders/$orderId');
      await refreshOverview();
    } catch (e) {
      _errorMessage = e.toString().replaceFirst('Exception: ', '');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> executeDangerAction(String actionTitle) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      String backendAction = 'clearDaybookHistory';
      final lower = actionTitle.toLowerCase();
      if (lower.contains('customer')) {
        backendAction = 'deleteDaybook';
      } else if (lower.contains('reset')) {
        backendAction = 'clearDaybookHistory';
      }

      await ErpApiClient.instance.post(
        '/api/daybook/danger',
        <String, dynamic>{
          'action': backendAction,
          'password': '',
        },
      );
      await refreshOverview();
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

  void openSection(AdminPanelSection section) {
    _currentSection = section;
    if (section != AdminPanelSection.subscription) {
      _showDataUtilitiesSubView = false;
    }
    if (section != AdminPanelSection.staffProfile) {
      _editingStaff = null;
    }
    notifyListeners();

    if (section == AdminPanelSection.overview) {
      refreshOverview();
    } else if (section == AdminPanelSection.staffDirectory) {
      fetchStaffDirectory();
    } else if (section == AdminPanelSection.brandingProfile) {
      fetchBrandingProfile();
    } else if (section == AdminPanelSection.subscription) {
      fetchSubscription();
    }
  }

  void toggleDataUtilitiesSubView(bool show) {
    _showDataUtilitiesSubView = show;
    notifyListeners();
  }

  void setStaffTab(StaffFilterTab tab) {
    _staffTab = tab;
    notifyListeners();
  }

  void openAddStaffForm() {
    _editingStaff = null;
    _currentSection = AdminPanelSection.staffProfile;
    notifyListeners();
  }

  void openEditStaffForm(AdminStaffMember member) {
    _editingStaff = member;
    _currentSection = AdminPanelSection.staffProfile;
    notifyListeners();
  }

  void updatePhotoLabel(String label) {
    _branding = _branding.copyWith(avatarLabel: label);
    notifyListeners();
  }
}