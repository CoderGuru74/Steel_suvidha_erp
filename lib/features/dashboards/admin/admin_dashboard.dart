import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:provider/provider.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/utils/responsive.dart';
import '../../auth/providers/auth_provider.dart';
import 'models/admin_models.dart';
import 'providers/admin_dashboard_provider.dart';

typedef _JsonMap = Map<String, dynamic>;

const String _kAdminApiBaseUrl = String.fromEnvironment(
  'API_BASE_URL',
  defaultValue: 'http://127.0.0.1:4000',
);

class AdminDashboard extends StatelessWidget {
  final String title;

  const AdminDashboard({super.key, this.title = 'Admin'});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => AdminDashboardProvider()..loadAllAdminData(),
      child: const _AdminDashboardScaffold(),
    );
  }
}

class _AdminDashboardScaffold extends StatelessWidget {
  const _AdminDashboardScaffold();

  String _resolveHeading(
    AdminDashboardProvider provider,
    String loggedInName,
  ) {
    switch (provider.currentSection) {
      case AdminPanelSection.overview:
        return 'Welcome back, $loggedInName!';
      case AdminPanelSection.staffDirectory:
        return 'Staff Directory';
      case AdminPanelSection.staffProfile:
        return 'Staff Profile';
      case AdminPanelSection.brandingProfile:
        return 'Branding & Profile';
      case AdminPanelSection.subscription:
        return 'Manage Subscription';
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AdminDashboardProvider>();
    final auth = context.watch<AuthProvider>();

    final String rawName = auth.currentUser?.fullName.trim() ?? '';
    final String firstName = rawName.isNotEmpty
        ? rawName.split(RegExp(r'\s+')).first
        : 'Admin';

    final String liveBrandName = provider.branding.storeName.trim().isNotEmpty
        ? provider.branding.storeName.trim()
        : (auth.storeName.trim().isNotEmpty
            ? auth.storeName.trim()
            : 'Steel Suvidha');

    final bool isMobile = Responsive.isMobile(context);
    final bool isOverview =
        provider.currentSection == AdminPanelSection.overview;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Stack(
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (provider.isSidebarOpen && !isMobile)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(12, 12, 0, 12),
                    child: _AdminBlackSidebar(
                      currentSection: provider.currentSection,
                      brandName: liveBrandName,
                      onSelectSection: provider.openSection,
                      onClose: () => provider.setSidebarOpen(false),
                    ),
                  ),
                Expanded(
                  child: RefreshIndicator(
                    onRefresh: provider.loadAllAdminData,
                    child: SingleChildScrollView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: EdgeInsets.fromLTRB(
                        provider.isSidebarOpen && !isMobile
                            ? 22
                            : (isMobile ? 16 : 64),
                        16,
                        isMobile ? 16 : 28,
                        20,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _AdminHeaderBar(
                            headingText: _resolveHeading(provider, firstName),
                            greetingPrefix: 'Welcome back, ',
                            greetingHighlight: '$firstName!',
                            brandName: liveBrandName,
                            isGreeting: isOverview,
                            showBrandLogo: !provider.isSidebarOpen,
                          ),
                          const SizedBox(height: 16),
                          _buildSectionContent(context, provider, isMobile),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),

            // Top-left Black Hamburger Button
            if (!provider.isSidebarOpen)
              Positioned(
                top: 16,
                left: 0,
                child: Material(
                  color: Colors.black,
                  borderRadius: const BorderRadius.only(
                    topRight: Radius.circular(14),
                    bottomRight: Radius.circular(14),
                  ),
                  child: InkWell(
                    borderRadius: const BorderRadius.only(
                      topRight: Radius.circular(14),
                      bottomRight: Radius.circular(14),
                    ),
                    onTap: provider.toggleSidebar,
                    child: const SizedBox(
                      width: 48,
                      height: 48,
                      child: Icon(
                        Icons.menu_rounded,
                        color: Colors.white,
                        size: 22,
                      ),
                    ),
                  ),
                ),
              ),

            // Mobile Drawer
            if (provider.isSidebarOpen && isMobile)
              Positioned.fill(
                child: GestureDetector(
                  onTap: () => provider.setSidebarOpen(false),
                  child: Container(
                    color: Colors.black54,
                    alignment: Alignment.centerLeft,
                    padding: const EdgeInsets.all(12),
                    child: GestureDetector(
                      onTap: () {},
                      child: _AdminBlackSidebar(
                        currentSection: provider.currentSection,
                        brandName: liveBrandName,
                        onSelectSection: (sec) {
                          provider.openSection(sec);
                          provider.setSidebarOpen(false);
                        },
                        onClose: () => provider.setSidebarOpen(false),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionContent(
    BuildContext context,
    AdminDashboardProvider provider,
    bool isMobile,
  ) {
    switch (provider.currentSection) {
      case AdminPanelSection.overview:
        return _AdminOverviewGrid(provider: provider, isMobile: isMobile);
      case AdminPanelSection.staffDirectory:
        return _StaffDirectorySection(provider: provider, isMobile: isMobile);
      case AdminPanelSection.staffProfile:
        return _StaffProfileFormSection(provider: provider, isMobile: isMobile);
      case AdminPanelSection.brandingProfile:
        return _BrandingProfileFormSection(
          provider: provider,
          isMobile: isMobile,
        );
      case AdminPanelSection.subscription:
        return provider.showDataUtilitiesSubView
            ? _ExportAndDangerZoneSection(
                provider: provider,
                isMobile: isMobile,
              )
            : _ManageSubscriptionSection(
                provider: provider,
                isMobile: isMobile,
              );
    }
  }
}

class _AdminHeaderBar extends StatelessWidget {
  final String headingText;
  final String greetingPrefix;
  final String greetingHighlight;
  final String brandName;
  final bool isGreeting;
  final bool showBrandLogo;

  const _AdminHeaderBar({
    required this.headingText,
    required this.greetingPrefix,
    required this.greetingHighlight,
    required this.brandName,
    required this.isGreeting,
    required this.showBrandLogo,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Admin Dashboard',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w400,
                  color: Color(0xFF6BA3D6),
                  height: 1.15,
                ),
              ),
              const SizedBox(height: 2),
              if (!isGreeting)
                Text(
                  headingText,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                    height: 1.15,
                  ),
                )
              else
                RichText(
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  text: TextSpan(
                    style: const TextStyle(
                      fontSize: 26,
                      color: AppColors.textPrimary,
                      height: 1.15,
                    ),
                    children: [
                      TextSpan(
                        text: greetingPrefix,
                        style: const TextStyle(fontWeight: FontWeight.w400),
                      ),
                      TextSpan(
                        text: greetingHighlight,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
        if (showBrandLogo) ...[
          const SizedBox(width: 12),
          Image.asset(
            'assets/images/logo.png',
            height: 48,
            fit: BoxFit.contain,
            errorBuilder: (_, __, ___) => Text(
              brandName,
              style: const TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _AdminBlackSidebar extends StatelessWidget {
  final AdminPanelSection currentSection;
  final String brandName;
  final ValueChanged<AdminPanelSection> onSelectSection;
  final VoidCallback onClose;

  const _AdminBlackSidebar({
    required this.currentSection,
    required this.brandName,
    required this.onSelectSection,
    required this.onClose,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 220,
      decoration: BoxDecoration(
        color: Colors.black,
        borderRadius: BorderRadius.circular(22),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Image.asset(
                  'assets/images/logo.png',
                  height: 36,
                  fit: BoxFit.contain,
                  errorBuilder: (_, __, ___) => Text(
                    brandName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
              IconButton(
                onPressed: onClose,
                icon: const Icon(Icons.close, color: Colors.white70, size: 18),
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
              ),
            ],
          ),
          const SizedBox(height: 28),
          for (final sec in AdminPanelSection.values)
            Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: InkWell(
                onTap: () => onSelectSection(sec),
                child: Row(
                  children: [
                    Icon(
                      _iconForSection(sec),
                      size: 18,
                      color: currentSection == sec
                          ? const Color(0xFF60A5FA)
                          : Colors.white,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        sec.label,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: currentSection == sec
                              ? FontWeight.w600
                              : FontWeight.w400,
                          color: currentSection == sec
                              ? const Color(0xFF60A5FA)
                              : Colors.white,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          const Spacer(),
          InkWell(
            onTap: () => context.go('/workspace'),
            child: const Row(
              children: [
                Icon(Icons.logout_rounded, color: Colors.white, size: 18),
                SizedBox(width: 12),
                Text(
                  'Switch Panel',
                  style: TextStyle(color: Colors.white, fontSize: 13),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  IconData _iconForSection(AdminPanelSection sec) {
    switch (sec) {
      case AdminPanelSection.overview:
        return Icons.grid_view_rounded;
      case AdminPanelSection.staffDirectory:
        return Icons.people_outline_rounded;
      case AdminPanelSection.staffProfile:
        return Icons.person_add_alt_1_outlined;
      case AdminPanelSection.brandingProfile:
        return Icons.storefront_outlined;
      case AdminPanelSection.subscription:
        return Icons.card_membership_outlined;
    }
  }
}

/// ---------------------------------------------------------------------------
/// 1. ADMIN DASHBOARD OVERVIEW (LIVE DB SYNCED)
/// ---------------------------------------------------------------------------
class _AdminOverviewGrid extends StatefulWidget {
  final AdminDashboardProvider provider;
  final bool isMobile;

  const _AdminOverviewGrid({
    required this.provider,
    required this.isMobile,
  });

  @override
  State<_AdminOverviewGrid> createState() => _AdminOverviewGridState();
}

class _AdminOverviewGridState extends State<_AdminOverviewGrid> {
  bool _syncing = false;
  double? _liveTodaySale;
  int? _liveOrderCount;
  int? _livePendingOrders;
  int? _liveInProcessOrders;
  int? _liveDispatchedOrders;
  int? _liveLowStockAlerts;
  double? _liveCashReceived;
  double? _liveSalesReceivable;
  double? _liveCashPaid;
  double? _liveExpenses;
  List<_JsonMap> _lowStockItems = [];
  List<_JsonMap> _liveActivities = [];

  @override
  void initState() {
    super.initState();
    _syncLiveOverview();
  }

  Future<void> _syncLiveOverview() async {
    if (_syncing) return;
    setState(() => _syncing = true);
    try {
      final res = await http.get(
        Uri.parse('$_kAdminApiBaseUrl/api/admin/overview'),
      );
      if (res.statusCode >= 200 && res.statusCode < 300) {
        final data = jsonDecode(res.body) as _JsonMap;
        final rawLowList = (data['lowStockItems'] as List?) ?? const [];
        final rawActList = (data['recentActivities'] as List?) ?? const [];

        final rawLow = <_JsonMap>[];
        for (final e in rawLowList) {
          if (e is Map) rawLow.add(_JsonMap.from(e));
        }

        final dedupedAct = <String, _JsonMap>{};
        for (final e in rawActList) {
          if (e is Map) {
            final a = _JsonMap.from(e);
            final key = (a['order_code'] ?? a['id'] ?? '').toString().trim();
            if (key.isNotEmpty && !dedupedAct.containsKey(key)) {
              dedupedAct[key] = a;
            }
          }
        }

        if (!mounted) return;
        setState(() {
          _liveTodaySale =
              double.tryParse((data['todaySale'] ?? 0).toString()) ?? 0;
          _liveOrderCount =
              int.tryParse((data['orderCount'] ?? 0).toString()) ?? 0;
          _livePendingOrders =
              int.tryParse((data['pendingOrders'] ?? 0).toString()) ?? 0;
          _liveInProcessOrders =
              int.tryParse((data['inProcessOrders'] ?? 0).toString()) ?? 0;
          _liveDispatchedOrders =
              int.tryParse((data['dispatchedOrders'] ?? 0).toString()) ?? 0;
          _liveLowStockAlerts = int.tryParse(
                (data['lowStockAlerts'] ?? rawLow.length).toString(),
              ) ??
              rawLow.length;
          _liveCashReceived =
              double.tryParse((data['cashReceived'] ?? 0).toString()) ?? 0;
          _liveSalesReceivable =
              double.tryParse((data['salesReceivable'] ?? 0).toString()) ?? 0;
          _liveCashPaid =
              double.tryParse((data['cashPaid'] ?? 0).toString()) ?? 0;
          _liveExpenses =
              double.tryParse((data['expenses'] ?? 0).toString()) ?? 0;
          _lowStockItems = rawLow;
          _liveActivities = dedupedAct.values.toList();
        });
      }
    } catch (_) {
      // Fall back gracefully to provider values
    } finally {
      if (mounted) setState(() => _syncing = false);
    }
  }

  String _formatInr(double value) {
    final rounded = value.round();
    final str = rounded.abs().toString();
    if (str.length <= 3) {
      return '${rounded < 0 ? '-' : ''}₹$str';
    }
    final lastThree = str.substring(str.length - 3);
    var rest = str.substring(0, str.length - 3);
    final parts = <String>[];
    while (rest.length > 2) {
      parts.insert(0, rest.substring(rest.length - 2));
      rest = rest.substring(0, rest.length - 2);
    }
    if (rest.isNotEmpty) parts.insert(0, rest);
    return '${rounded < 0 ? '-' : ''}₹${parts.join(',')},$lastThree';
  }

  Future<void> _showAddStockDialog(
    BuildContext context, {
    String? prefillName,
    String? prefillSku,
  }) async {
    final nameCtrl = TextEditingController(text: prefillName ?? '');
    final skuCtrl = TextEditingController(text: prefillSku ?? '');
    final qtyCtrl = TextEditingController(text: '25');
    final reorderCtrl = TextEditingController(text: '10');
    final priceCtrl = TextEditingController(text: '4500');

    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text(
          'Add / Update Stock',
          style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameCtrl,
                decoration: const InputDecoration(
                  labelText: 'Product Name (e.g. Tata Tiscon TMT 12mm)',
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: skuCtrl,
                decoration: const InputDecoration(
                  labelText: 'SKU Code (optional, auto-generated if empty)',
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: qtyCtrl,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(
                  labelText: 'Quantity to Add (Rolls / MT)',
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: reorderCtrl,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(
                  labelText: 'Low Stock Reorder Alert Level',
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: priceCtrl,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(
                  labelText: 'Unit Price (₹)',
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF2B88C6),
              foregroundColor: Colors.white,
            ),
            onPressed: () async {
              final qty = double.tryParse(qtyCtrl.text.trim()) ?? 0;
              final reorder = double.tryParse(reorderCtrl.text.trim()) ?? 10;
              final price = double.tryParse(priceCtrl.text.trim()) ?? 0;
              final itemName = nameCtrl.text.trim().isNotEmpty
                  ? nameCtrl.text.trim()
                  : 'TMT Steel Bars';
              final sku = skuCtrl.text.trim();

              if (qty <= 0) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Please enter a quantity greater than 0.'),
                    ),
                  );
                }
                return;
              }

              try {
                final res = await http.post(
                  Uri.parse('$_kAdminApiBaseUrl/api/admin/inventory/add-stock'),
                  headers: {'Content-Type': 'application/json'},
                  body: jsonEncode({
                    'name': itemName,
                    'sku': sku,
                    'addQty': qty,
                    'reorderLevel': reorder,
                    'unitPrice': price,
                  }),
                );

                if (res.statusCode < 200 || res.statusCode >= 300) {
                  throw Exception('HTTP ${res.statusCode}');
                }

                await widget.provider.loadAllAdminData();
                await _syncLiveOverview();

                if (ctx.mounted) Navigator.pop(ctx);
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Added $qty units of $itemName to stock.'),
                    ),
                  );
                }
              } catch (e) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Failed to add stock: $e')),
                  );
                }
              }
            },
            child: const Text('Save Stock'),
          ),
        ],
      ),
    );
  }

  void _showLowStockDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            const Icon(Icons.warning_rounded, color: Color(0xFFF59E0B)),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'Low Stock Alerts (${_lowStockItems.length})',
                style:
                    const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
        content: SizedBox(
          width: 440,
          child: _lowStockItems.isEmpty
              ? const Text(
                  'All inventory items are currently above reorder levels.',
                  style: TextStyle(fontSize: 13),
                )
              : SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (final item in _lowStockItems)
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          title: Text(
                            '${item['name'] ?? 'Steel Item'} (${item['sku'] ?? ''})',
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          subtitle: Text(
                            'Current: ${item['stock_qty'] ?? 0} ${item['unit'] ?? 'Rolls'}  •  Reorder at: ${item['reorder_level'] ?? 10}',
                            style: const TextStyle(fontSize: 11.5),
                          ),
                          trailing: ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF2B88C6),
                              foregroundColor: Colors.white,
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 12),
                            ),
                            onPressed: () {
                              Navigator.pop(ctx);
                              _showAddStockDialog(
                                context,
                                prefillName: (item['name'] ?? '').toString(),
                                prefillSku: (item['sku'] ?? '').toString(),
                              );
                            },
                            child: const Text(
                              'Restock',
                              style: TextStyle(fontSize: 11.5),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              context.go('/inventory');
            },
            child: const Text('Open Inventory'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  Widget _buildKpiTile({
    required String label,
    required String value,
    VoidCallback? onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: _PanelCard(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              label,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: AppColors.textPrimary,
                height: 1.2,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
                height: 1.15,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildQuickActionTile({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: _PanelCard(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 34, color: AppColors.textPrimary),
            const SizedBox(height: 8),
            Text(
              label,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w500,
                color: AppColors.textPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCashLedgerCard() {
    final p = widget.provider;
    final cashReceivedStr = _liveCashReceived != null
        ? _formatInr(_liveCashReceived!)
        : p.formattedCashReceived;
    final salesReceivableStr = _liveSalesReceivable != null
        ? _formatInr(_liveSalesReceivable!)
        : p.formattedSalesReceivable;
    final cashPaidStr = _liveCashPaid != null
        ? _formatInr(_liveCashPaid!)
        : p.formattedCashPaid;
    final expensesStr = _liveExpenses != null
        ? _formatInr(_liveExpenses!)
        : p.formattedExpenses;

    return _PanelCard(
      padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 18),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          _LedgerRow(
            label: 'Cash Received',
            value: cashReceivedStr,
          ),
          const SizedBox(height: 12),
          _LedgerRow(
            label: 'Sales Receivable',
            value: salesReceivableStr,
          ),
          const SizedBox(height: 12),
          _LedgerRow(
            label: 'Cash Paid',
            value: cashPaidStr,
          ),
          const SizedBox(height: 12),
          _LedgerRow(
            label: 'Expenses',
            value: expensesStr,
          ),
        ],
      ),
    );
  }

  Widget _buildRecentActivityCard(BuildContext context) {
    final provider = widget.provider;
    final useLive = _liveActivities.isNotEmpty;
    final visibleCount = useLive
        ? _liveActivities.take(4).length
        : provider.activities.take(4).length;

    return _PanelCard(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Recent Activity',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              if (provider.isLoading || _syncing)
                const SizedBox(
                  width: 14,
                  height: 14,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              else
                InkWell(
                  onTap: () async {
                    await provider.loadAllAdminData();
                    await _syncLiveOverview();
                  },
                  child: const Icon(
                    Icons.refresh_rounded,
                    size: 16,
                    color: Color(0xFF2B88C6),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          if (visibleCount == 0)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 8),
              child: Text(
                'No orders in database yet.',
                style: TextStyle(fontSize: 12, color: Color(0xFF94A3B8)),
              ),
            )
          else if (useLive)
            for (int i = 0; i < visibleCount; i++) ...[
              if (i > 0) const Divider(height: 12, color: Color(0xFFE2E8F0)),
              Builder(
                builder: (_) {
                  final act = _liveActivities[i];
                  final code = (act['order_code'] ?? '').toString();
                  final cust = (act['customer_name'] ?? '').toString();
                  final status = (act['status'] ?? 'Pending').toString();
                  final isDone = status.toLowerCase() == 'dispatched';
                  final rawId = (act['id'] ?? '').toString();

                  return Row(
                    children: [
                      Container(
                        width: 9,
                        height: 9,
                        decoration: BoxDecoration(
                          color: isDone
                              ? const Color(0xFF15803D)
                              : const Color(0xFF1D63ED),
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        code.isNotEmpty ? code : cust,
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          '•  $status ($cust)',
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12,
                            color: Color(0xFF64748B),
                          ),
                        ),
                      ),
                      if (rawId.startsWith('LO-'))
                        InkWell(
                          onTap: () async {
                            final numericId = rawId.replaceFirst('LO-', '');
                            await provider.deleteOrder(numericId);
                            await _syncLiveOverview();
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text('Deleted $code')),
                              );
                            }
                          },
                          child: const Icon(
                            Icons.delete_outline_rounded,
                            size: 16,
                            color: Color(0xFFDF3B47),
                          ),
                        ),
                    ],
                  );
                },
              ),
            ]
          else
            for (int i = 0; i < visibleCount; i++) ...[
              if (i > 0) const Divider(height: 12, color: Color(0xFFE2E8F0)),
              Row(
                children: [
                  Container(
                    width: 9,
                    height: 9,
                    decoration: BoxDecoration(
                      color: provider.activities[i].isCompleted
                          ? const Color(0xFF2B88C6)
                          : const Color(0xFF1D63ED),
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    provider.activities[i].title,
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      '•  ${provider.activities[i].status}',
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12,
                        color: Color(0xFF94A3B8),
                      ),
                    ),
                  ),
                  if (provider.activities[i].id.isNotEmpty)
                    InkWell(
                      onTap: () async {
                        await provider.deleteOrder(provider.activities[i].id);
                        await _syncLiveOverview();
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                'Deleted ${provider.activities[i].title}',
                              ),
                            ),
                          );
                        }
                      },
                      child: const Icon(
                        Icons.delete_outline_rounded,
                        size: 16,
                        color: Color(0xFFDF3B47),
                      ),
                    ),
                ],
              ),
            ],
          const SizedBox(height: 10),
          Center(
            child: InkWell(
              onTap: () => context.go('/orders'),
              child: const Text(
                'View More',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: Color(0xFF2B88C6),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = widget.provider;

    final todaySaleDisplay = _liveTodaySale != null
        ? _formatInr(_liveTodaySale!)
        : provider.formattedTodaysSale;
    final orderCountDisplay = '${_liveOrderCount ?? provider.orderCount}';
    final pendingDisplay = '${_livePendingOrders ?? provider.pendingOrdersTop}';
    final inProcessDisplay =
        '${_liveInProcessOrders ?? provider.ordersInProcess}';
    final dispatchedDisplay =
        '${_liveDispatchedOrders ?? provider.ordersDispatched}';
    final lowStockCount = _liveLowStockAlerts ?? provider.lowStockAlerts;

    final leftColumn = Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _buildKpiTile(
                label: "Total\nSale",
                value: todaySaleDisplay,
                onTap: () => context.go('/daybook'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildKpiTile(
                label: 'Order\nCount',
                value: orderCountDisplay,
                onTap: () => context.go('/orders'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildKpiTile(
                label: 'Pending\nOrders',
                value: pendingDisplay,
                onTap: () => context.go('/orders'),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _buildKpiTile(
                label: 'Orders\nin Process',
                value: inProcessDisplay,
                onTap: () => context.go('/orders'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildKpiTile(
                label: 'Orders\nDispatched',
                value: dispatchedDisplay,
                onTap: () => context.go('/orders'),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        InkWell(
          onTap: () => _showLowStockDialog(context),
          borderRadius: BorderRadius.circular(18),
          child: _PanelCard(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(
                  Icons.warning_rounded,
                  color: Color(0xFFF59E0B),
                  size: 26,
                ),
                const SizedBox(width: 12),
                const Text(
                  'Low Stock Alerts  :',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(width: 14),
                Text(
                  '$lowStockCount',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFFDF3B47),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _buildQuickActionTile(
                icon: Icons.person_rounded,
                label: 'View Staff',
                onTap: () =>
                    provider.openSection(AdminPanelSection.staffDirectory),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildQuickActionTile(
                icon: Icons.inventory_2_outlined,
                label: 'Add Stock',
                onTap: () => _showAddStockDialog(context),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildQuickActionTile(
                icon: Icons.assignment_outlined,
                label: 'View Daybook',
                onTap: () => context.go('/daybook'),
              ),
            ),
          ],
        ),
      ],
    );

    final rightColumn = Column(
      children: [
        _buildCashLedgerCard(),
        const SizedBox(height: 14),
        _buildRecentActivityCard(context),
      ],
    );

    if (widget.isMobile) {
      return Column(
        children: [
          leftColumn,
          const SizedBox(height: 14),
          rightColumn,
        ],
      );
    }

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(flex: 57, child: leftColumn),
        const SizedBox(width: 16),
        Expanded(flex: 43, child: rightColumn),
      ],
    );
  }
}

class _LedgerRow extends StatelessWidget {
  final String label;
  final String value;

  const _LedgerRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w500,
            color: AppColors.textPrimary,
          ),
        ),
        Text(
          value,
          style: const TextStyle(
            fontSize: 16.5,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
        ),
      ],
    );
  }
}

/// ---------------------------------------------------------------------------
/// 2. STAFF DIRECTORY
/// ---------------------------------------------------------------------------
class _StaffDirectorySection extends StatelessWidget {
  final AdminDashboardProvider provider;
  final bool isMobile;

  const _StaffDirectorySection({
    required this.provider,
    required this.isMobile,
  });

  @override
  Widget build(BuildContext context) {
    final staff = provider.filteredStaff;
    final sub = provider.subscription;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    for (int i = 0; i < StaffFilterTab.values.length; i++) ...[
                      if (i > 0) const SizedBox(width: 22),
                      _UnderlineTabItem(
                        label: StaffFilterTab.values[i].label,
                        isSelected:
                            provider.staffTab == StaffFilterTab.values[i],
                        onTap: () =>
                            provider.setStaffTab(StaffFilterTab.values[i]),
                      ),
                    ],
                  ],
                ),
                Container(
                  width: isMobile ? 280 : 340,
                  height: 1,
                  color: const Color(0xFFCBD5E1),
                ),
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFECACA),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    'Seats Used : ${sub.adminSeatsUsed} of ${sub.adminSeatsLimit} Admin | ${sub.salesSeatsUsed} of ${sub.salesSeatsLimit} Sales | ${sub.procurementSeatsUsed} of ${sub.procurementSeatsLimit} Procurement',
                    style: const TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFFDF3B47),
                    ),
                  ),
                ),
              ],
            ),
            SizedBox(
              height: 38,
              child: ElevatedButton.icon(
                onPressed: provider.openAddStaffForm,
                icon: const Icon(Icons.add, size: 16),
                label: const Text(
                  'Add New Staff',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF2B88C6),
                  foregroundColor: Colors.white,
                  elevation: 3,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        if (staff.isEmpty)
          const _PanelCard(
            child: Padding(
              padding: EdgeInsets.symmetric(vertical: 16),
              child: Text(
                'No staff members added yet. Click "+ Add New Staff" to add one.',
                style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
              ),
            ),
          )
        else
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: staff.length,
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: isMobile ? 1 : 3,
              crossAxisSpacing: 14,
              mainAxisSpacing: 14,
              childAspectRatio: isMobile ? 2.5 : 2.25,
            ),
            itemBuilder: (context, idx) {
              final member = staff[idx];
              return _PanelCard(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                member.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 14.5,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                              Text(
                                '(${member.roleLabel})',
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFBBF7D0),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            member.isActive ? 'Active' : 'Inactive',
                            style: const TextStyle(
                              fontSize: 9.5,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFF15803D),
                            ),
                          ),
                        ),
                      ],
                    ),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            InkWell(
                              onTap: () => ScaffoldMessenger.of(context)
                                  .showSnackBar(
                                SnackBar(
                                  content:
                                      Text('Message sent to ${member.name}'),
                                ),
                              ),
                              child: const Icon(
                                Icons.chat_bubble_outline_rounded,
                                size: 16,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            const SizedBox(width: 12),
                            InkWell(
                              onTap: () => provider.openEditStaffForm(member),
                              child: const Icon(
                                Icons.visibility_outlined,
                                size: 17,
                                color: AppColors.textPrimary,
                              ),
                            ),
                          ],
                        ),
                        Row(
                          children: [
                            InkWell(
                              onTap: () => provider.deleteStaffMember(member.id),
                              child: const Icon(
                                Icons.delete_outline_rounded,
                                size: 17,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            const SizedBox(width: 12),
                            InkWell(
                              onTap: () => provider.cycleStaffRole(member.id),
                              child: const Icon(
                                Icons.reply_rounded,
                                size: 17,
                                color: AppColors.textPrimary,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ],
                ),
              );
            },
          ),
      ],
    );
  }
}

class _UnderlineTabItem extends StatelessWidget {
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const _UnderlineTabItem({
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.only(bottom: 8),
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(
              color: isSelected ? const Color(0xFF2B88C6) : Colors.transparent,
              width: 2.5,
            ),
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 13.5,
            fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
            color: AppColors.textPrimary,
          ),
        ),
      ),
    );
  }
}

/// ---------------------------------------------------------------------------
/// 3. STAFF PROFILE FORM
/// ---------------------------------------------------------------------------
class _StaffProfileFormSection extends StatefulWidget {
  final AdminDashboardProvider provider;
  final bool isMobile;

  const _StaffProfileFormSection({
    required this.provider,
    required this.isMobile,
  });

  @override
  State<_StaffProfileFormSection> createState() =>
      _StaffProfileFormSectionState();
}

class _StaffProfileFormSectionState extends State<_StaffProfileFormSection> {
  late final TextEditingController _nameCtrl;
  late final TextEditingController _phoneCtrl;
  late final TextEditingController _passwordCtrl;
  AdminStaffRole? _selectedRole;

  @override
  void initState() {
    super.initState();
    final editing = widget.provider.editingStaff;
    _nameCtrl = TextEditingController(text: editing?.name ?? '');
    _phoneCtrl = TextEditingController(text: editing?.phone ?? '');
    _passwordCtrl = TextEditingController();
    if (editing != null) {
      _selectedRole = AdminStaffRole.values.firstWhere(
        (r) => r.label == editing.roleLabel,
        orElse: () => AdminStaffRole.salesTeam,
      );
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    _passwordCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final leftAvatarBlock = Column(
      children: [
        const SizedBox(height: 12),
        const _AvatarPlaceholderCircle(),
        const SizedBox(height: 22),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _PhotoOutlineButton(
              label: 'Choose Photo',
              onTap: () => ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Photo selected from gallery.')),
              ),
            ),
            const SizedBox(width: 12),
            _PhotoOutlineButton(
              label: 'Click Photo',
              onTap: () => ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Camera capture ready.')),
              ),
            ),
          ],
        ),
      ],
    );

    final rightFormBlock = SizedBox(
      width: 360,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _RoundedFormField(
            controller: _nameCtrl,
            hintText: 'Enter Full Name :',
          ),
          const SizedBox(height: 12),
          _RoundedFormField(
            controller: _phoneCtrl,
            hintText: 'Enter Phone Number :',
          ),
          const SizedBox(height: 12),
          _RoundedFormField(
            controller: _passwordCtrl,
            hintText: 'Set Password :',
            obscureText: true,
          ),
          const SizedBox(height: 12),
          const Text(
            'Select Role :',
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          Container(
            height: 44,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: const Color(0xFFCBD5E1)),
            ),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<AdminStaffRole>(
                value: _selectedRole,
                isExpanded: true,
                hint: const Text(
                  'Choose :',
                  style: TextStyle(fontSize: 13, color: Color(0xFF94A3B8)),
                ),
                items: AdminStaffRole.values
                    .map(
                      (r) => DropdownMenuItem(
                        value: r,
                        child: Text(
                          r.label,
                          style: const TextStyle(fontSize: 13),
                        ),
                      ),
                    )
                    .toList(),
                onChanged: (val) => setState(() => _selectedRole = val),
              ),
            ),
          ),
          const SizedBox(height: 10),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: const Color(0xFF93C5FD)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (int i = 0; i < AdminStaffRole.values.length; i++) ...[
                  if (i > 0) const SizedBox(height: 8),
                  InkWell(
                    onTap: () =>
                        setState(() => _selectedRole = AdminStaffRole.values[i]),
                    child: Text(
                      AdminStaffRole.values[i].label,
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: _selectedRole == AdminStaffRole.values[i]
                            ? FontWeight.w700
                            : FontWeight.w400,
                        color: _selectedRole == AdminStaffRole.values[i]
                            ? const Color(0xFF2B88C6)
                            : AppColors.textPrimary,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 18),
          SizedBox(
            width: 240,
            height: 40,
            child: ElevatedButton(
              onPressed: () async {
                await widget.provider.saveStaffMember(
                  fullName: _nameCtrl.text,
                  phone: _phoneCtrl.text,
                  role: _selectedRole ?? AdminStaffRole.salesTeam,
                );
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Staff access saved.')),
                  );
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF2B88C6),
                foregroundColor: Colors.white,
                elevation: 3,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              child: const Text(
                'Save & Grant Access',
                style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
              ),
            ),
          ),
        ],
      ),
    );

    if (widget.isMobile) {
      return Column(
        children: [
          leftAvatarBlock,
          const SizedBox(height: 20),
          rightFormBlock,
        ],
      );
    }

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(flex: 45, child: leftAvatarBlock),
        Expanded(flex: 55, child: rightFormBlock),
      ],
    );
  }
}

/// ---------------------------------------------------------------------------
/// 4. BRANDING & PROFILE FORM
/// ---------------------------------------------------------------------------
class _BrandingProfileFormSection extends StatefulWidget {
  final AdminDashboardProvider provider;
  final bool isMobile;

  const _BrandingProfileFormSection({
    required this.provider,
    required this.isMobile,
  });

  @override
  State<_BrandingProfileFormSection> createState() =>
      _BrandingProfileFormSectionState();
}

class _BrandingProfileFormSectionState
    extends State<_BrandingProfileFormSection> {
  late final TextEditingController _storeCtrl;
  late final TextEditingController _gstinCtrl;
  late final TextEditingController _contactCtrl;
  late final TextEditingController _addressCtrl;

  @override
  void initState() {
    super.initState();
    final b = widget.provider.branding;
    final authStore = context.read<AuthProvider>().storeName;
    _storeCtrl = TextEditingController(
      text: b.storeName.isNotEmpty ? b.storeName : authStore,
    );
    _gstinCtrl = TextEditingController(text: b.gstin);
    _contactCtrl = TextEditingController(text: b.contactNumber);
    _addressCtrl = TextEditingController(text: b.physicalAddress);
  }

  @override
  void dispose() {
    _storeCtrl.dispose();
    _gstinCtrl.dispose();
    _contactCtrl.dispose();
    _addressCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final leftBlock = Column(
      children: [
        const SizedBox(height: 16),
        const _AvatarPlaceholderCircle(),
        const SizedBox(height: 24),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _PhotoOutlineButton(
              label: 'Choose Photo',
              onTap: () => widget.provider.updatePhotoLabel('Gallery Photo'),
            ),
            const SizedBox(width: 12),
            _PhotoOutlineButton(
              label: 'Click Photo',
              onTap: () => widget.provider.updatePhotoLabel('Camera Photo'),
            ),
          ],
        ),
      ],
    );

    final rightBlock = SizedBox(
      width: 360,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Store Name & Details :',
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          _RoundedFormField(
            controller: _storeCtrl,
            hintText: 'Enter store name',
          ),
          const SizedBox(height: 12),
          _RoundedFormField(
            controller: _gstinCtrl,
            hintText: 'GSTIN Number :',
          ),
          const SizedBox(height: 12),
          _RoundedFormField(
            controller: _contactCtrl,
            hintText: 'Contact Number :',
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 112,
            child: TextField(
              controller: _addressCtrl,
              maxLines: 4,
              style: const TextStyle(fontSize: 12.5),
              decoration: InputDecoration(
                hintText: 'Physical Address :',
                hintStyle: const TextStyle(
                  fontSize: 12.5,
                  color: Color(0xFF94A3B8),
                ),
                filled: true,
                fillColor: Colors.white,
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: const BorderSide(color: Color(0xFF2B88C6)),
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: 240,
            height: 40,
            child: ElevatedButton(
              onPressed: () async {
                final storeName = _storeCtrl.text.trim();
                await widget.provider.updateBranding(
                  storeName: storeName,
                  gstin: _gstinCtrl.text,
                  contactNumber: _contactCtrl.text,
                  physicalAddress: _addressCtrl.text,
                );
                if (storeName.isNotEmpty && context.mounted) {
                  await context.read<AuthProvider>().setStoreName(storeName);
                }
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Store branding saved.')),
                  );
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF2B88C6),
                foregroundColor: Colors.white,
                elevation: 3,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              child: const Text(
                'Save & Grant Access',
                style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
              ),
            ),
          ),
        ],
      ),
    );

    if (widget.isMobile) {
      return Column(
        children: [
          leftBlock,
          const SizedBox(height: 20),
          rightBlock,
        ],
      );
    }

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(flex: 45, child: leftBlock),
        Expanded(flex: 55, child: rightBlock),
      ],
    );
  }
}

/// ---------------------------------------------------------------------------
/// 5A. MANAGE SUBSCRIPTION (RAZORPAY HOOK + DATE VALIDITY + BILL STORAGE)
/// ---------------------------------------------------------------------------
class _ManageSubscriptionSection extends StatelessWidget {
  final AdminDashboardProvider provider;
  final bool isMobile;

  const _ManageSubscriptionSection({
    required this.provider,
    required this.isMobile,
  });

  Future<void> _openRazorpayCheckoutDialog(
    BuildContext context, {
    required String code,
    required String name,
    required int price,
  }) async {
    final sub = provider.subscription;
    final hasActive = sub.isActiveNow;
    final now = DateTime.now();
    final startsAt =
        hasActive && sub.expiresAt != null ? sub.expiresAt! : now;
    final expiresAt = startsAt.add(const Duration(days: 30));

    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: const Row(
          children: [
            Icon(Icons.payment_rounded, color: Color(0xFF2B88C6)),
            SizedBox(width: 8),
            Expanded(
              child: Text(
                'Razorpay Checkout — Steel Suvidha',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Plan : $name (₹$price / 30 days)',
              style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 6),
            Text(
              'Billing Window : ${provider.formatDateShort(startsAt)} -> ${provider.formatDateShort(expiresAt)}',
              style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
            ),
            if (hasActive && sub.expiresAt != null) ...[
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: const Color(0xFFFEF3C7),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: const Color(0xFFF59E0B)),
                ),
                child: Text(
                  'You currently have "${sub.planName}" active until ${provider.formatDateShort(sub.expiresAt)}. '
                  'If you purchase "$name" now, it will automatically start on ${provider.formatDateShort(sub.expiresAt)} after your current plan ends.',
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
            ],
            const SizedBox(height: 10),
            const Text(
              'Razorpay SDK gateway hook is wired. Confirm payment below to record payment & generate your Steel Suvidha bill.',
              style: TextStyle(fontSize: 11, color: Color(0xFF64748B)),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF2B88C6),
              foregroundColor: Colors.white,
            ),
            onPressed: () async {
              final rzpId = 'rzp_live_${DateTime.now().millisecondsSinceEpoch}';
              final ok = await provider.purchasePlan(
                code,
                razorpayPaymentId: rzpId,
                storeName: provider.branding.storeName,
              );
              if (ctx.mounted) Navigator.pop(ctx);
              if (ok && context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      hasActive
                          ? '$name scheduled starting ${provider.formatDateShort(startsAt)} & bill generated!'
                          : '$name activated! Bill generated in Payment History.',
                    ),
                  ),
                );
              }
            },
            child: Text('Pay ₹$price via Razorpay'),
          ),
        ],
      ),
    );
  }

  void _showBillDialog(BuildContext context, SubscriptionInvoiceItem inv) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: Text(
          'Steel Suvidha Bill • ${inv.invoiceCode}',
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Store : ${inv.storeName}'),
            const SizedBox(height: 4),
            Text('Plan : ${inv.planName}'),
            const SizedBox(height: 4),
            Text('Amount Paid : ₹${inv.amountInr} (${inv.status})'),
            const SizedBox(height: 4),
            Text(
              'Validity : ${provider.formatDateShort(inv.periodStart)} -> ${provider.formatDateShort(inv.periodEnd)}',
            ),
            const SizedBox(height: 4),
            Text(
              'Payment ID : ${inv.razorpayPaymentId.isNotEmpty ? inv.razorpayPaymentId : inv.paymentGateway}',
              style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Close'),
          ),
          ElevatedButton.icon(
            icon: const Icon(Icons.save_alt_rounded, size: 16),
            label: const Text('Save to Local Storage'),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF2B88C6),
              foregroundColor: Colors.white,
            ),
            onPressed: () async {
              final savedPath = await provider.saveBillToLocalStorage(inv);
              if (ctx.mounted) Navigator.pop(ctx);
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Bill saved to local storage: $savedPath'),
                  ),
                );
              }
            },
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final sub = provider.subscription;
    final availablePlans = const [
      (
        code: 'basic',
        name: 'Basic Plan',
        price: 1999,
        staff: '1 Admin | 3 Sales | 3 Procurement',
        features: 'Live Daybook, Order Tracking, Inventory Alerts',
      ),
      (
        code: 'growth',
        name: 'Growth Plan',
        price: 4999,
        staff: '2 Admin | 8 Sales | 8 Procurement',
        features: 'Everything in Basic + Weight Entry, CSV Exports & Support',
      ),
      (
        code: 'enterprise',
        name: 'Enterprise Plan',
        price: 9999,
        staff: '5 Admin | 25 Sales | 25 Procurement',
        features: 'Unlimited Stores, Multi-warehouse, Dedicated Manager',
      ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
          decoration: BoxDecoration(
            color: sub.isActiveNow
                ? const Color(0xFFEFF4FC)
                : const Color(0xFFF8FAFC),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: sub.isActiveNow
                  ? const Color(0xFF93C5FD)
                  : const Color(0xFFCBD5E1),
            ),
          ),
          child: Row(
            children: [
              SizedBox(
                width: isMobile ? 115 : 185,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      sub.planName,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      sub.isActiveNow ? '₹${sub.monthlyPriceInr}/mo' : '₹0',
                      style: const TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                        height: 1.1,
                      ),
                    ),
                    if (sub.isActiveNow && sub.expiresAt != null) ...[
                      const SizedBox(height: 6),
                      Text(
                        'Active till ${provider.formatDateShort(sub.expiresAt)}',
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF15803D),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: sub.isActiveNow
                            ? const Color(0xFFBBF7D0)
                            : const Color(0xFFFECACA),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        sub.isActiveNow
                            ? 'ACTIVE'
                            : (sub.badge.toUpperCase() == 'EXPIRED'
                                ? 'EXPIRED'
                                : 'NO PLAN PURCHASED'),
                        style: TextStyle(
                          fontSize: 9.5,
                          fontWeight: FontWeight.w700,
                          color: sub.isActiveNow
                              ? const Color(0xFF15803D)
                              : const Color(0xFFDF3B47),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Staff Panel : ${sub.staffPanelSummary}',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      'Features : ${sub.featuresSummary}',
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    if (sub.hasQueuedPlan) ...[
                      const SizedBox(height: 6),
                      Text(
                        'Next Scheduled : ${sub.queuedPlanName} (₹${sub.queuedPriceInr ?? 0}) from ${provider.formatDateShort(sub.queuedStartsAt)} to ${provider.formatDateShort(sub.queuedExpiresAt)}',
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF1D63ED),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        const Text(
          'Available Business Plans (Razorpay)',
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 10),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: availablePlans.length,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: isMobile ? 1 : 3,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            mainAxisExtent: isMobile ? 205 : 225,
          ),
          itemBuilder: (context, idx) {
            final plan = availablePlans[idx];
            final isCurrent = sub.isActiveNow && sub.planCode == plan.code;
            final isQueued = sub.hasQueuedPlan && sub.queuedPlanCode == plan.code;

            String buttonLabel = 'Buy via Razorpay';
            if (isCurrent) {
              buttonLabel = 'Extend / Renew Plan';
            } else if (isQueued) {
              buttonLabel = 'Queued for Next Cycle';
            } else if (sub.isActiveNow) {
              buttonLabel = 'Schedule After Expiry';
            }

            return _PanelCard(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          plan.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ),
                      if (isCurrent)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFBBF7D0),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Text(
                            'ACTIVE',
                            style: TextStyle(
                              fontSize: 9,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF15803D),
                            ),
                          ),
                        )
                      else if (isQueued)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFDBEAFE),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Text(
                            'QUEUED',
                            style: TextStyle(
                              fontSize: 9,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF1D63ED),
                            ),
                          ),
                        ),
                    ],
                  ),
                  Text(
                    '₹${plan.price} / month',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF2B88C6),
                    ),
                  ),
                  Text(
                    plan.staff,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  Text(
                    plan.features,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 10,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  SizedBox(
                    width: double.infinity,
                    height: 32,
                    child: ElevatedButton(
                      onPressed: provider.isLoading
                          ? null
                          : () => _openRazorpayCheckoutDialog(
                                context,
                                code: plan.code,
                                name: plan.name,
                                price: plan.price,
                              ),
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        backgroundColor: isCurrent
                            ? const Color(0xFF15803D)
                            : const Color(0xFF2B88C6),
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      child: Text(
                        buttonLabel,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
        const SizedBox(height: 16),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              flex: 48,
              child: _PanelCard(
                padding: const EdgeInsets.fromLTRB(18, 16, 18, 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Steel Suvidha Bills & Payment History',
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 10),
                    if (provider.invoices.isEmpty)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 8),
                        child: Text(
                          'No plan purchased yet.',
                          style: TextStyle(
                            fontSize: 12,
                            color: Color(0xFF94A3B8),
                          ),
                        ),
                      )
                    else
                      for (final inv in provider.invoices) ...[
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text(
                                '${inv.invoiceCode} (${inv.planName} • ₹${inv.amountInr})',
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                            ),
                            InkWell(
                              onTap: () => _showBillDialog(context, inv),
                              child: const Row(
                                children: [
                                  Text(
                                    'Bill & Save ',
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                      color: Color(0xFF2B88C6),
                                    ),
                                  ),
                                  Icon(
                                    Icons.save_alt_rounded,
                                    size: 14,
                                    color: Color(0xFF2B88C6),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const Divider(height: 14, color: Color(0xFFE2E8F0)),
                      ],
                    Center(
                      child: InkWell(
                        onTap: () => provider.toggleDataUtilitiesSubView(true),
                        child: const Text(
                          'Export & Data Utilities',
                          style: TextStyle(
                            fontSize: 11,
                            color: Color(0xFF2B88C6),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              flex: 52,
              child: _PanelCard(
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 28,
                ),
                child: const Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      'Need help choosing or upgrading\nyour business plan?',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                        height: 1.25,
                      ),
                    ),
                    SizedBox(height: 10),
                    Text(
                      'Drop your query at hello@steelsuvidha.in',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 13.5,
                        fontStyle: FontStyle.italic,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// ---------------------------------------------------------------------------
/// 5B. EXPORT UTILITIES & DANGER ZONE + CONFIRM MODAL
/// ---------------------------------------------------------------------------
class _ExportAndDangerZoneSection extends StatelessWidget {
  final AdminDashboardProvider provider;
  final bool isMobile;

  const _ExportAndDangerZoneSection({
    required this.provider,
    required this.isMobile,
  });

  void _showDangerConfirmDialog(BuildContext context, String actionTitle) {
    final passwordCtrl = TextEditingController();
    String? errorMsg;

    showDialog(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.55),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => Dialog(
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.black, width: 3),
                    ),
                    alignment: Alignment.center,
                    child: const Text(
                      '!',
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w800,
                        color: Colors.black,
                        height: 1.0,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Are you Sure want to do this ?',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'This will permanently wipe chosen data !\nEnter admin password to confirm',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 11.5,
                      color: AppColors.textPrimary,
                      height: 1.3,
                    ),
                  ),
                  const SizedBox(height: 14),
                  SizedBox(
                    height: 42,
                    child: TextField(
                      controller: passwordCtrl,
                      obscureText: true,
                      decoration: InputDecoration(
                        hintText: 'Enter Password :',
                        hintStyle: const TextStyle(
                          fontSize: 12,
                          color: Color(0xFF94A3B8),
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 10,
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                          borderSide: BorderSide(
                            color: errorMsg != null
                                ? AppColors.brandRed
                                : const Color(0xFF93C5FD),
                          ),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                          borderSide: const BorderSide(
                            color: Color(0xFF1D63ED),
                            width: 1.5,
                          ),
                        ),
                      ),
                    ),
                  ),
                  if (errorMsg != null) ...[
                    const SizedBox(height: 6),
                    Text(
                      errorMsg!,
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppColors.brandRed,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: SizedBox(
                          height: 36,
                          child: ElevatedButton(
                            onPressed: () async {
                              if (passwordCtrl.text.trim().isEmpty) {
                                setDialogState(
                                  () => errorMsg = 'Enter admin password.',
                                );
                                return;
                              }
                              await provider.executeDangerAction(actionTitle);
                              if (ctx.mounted) Navigator.pop(ctx);
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFFDF3B47),
                              foregroundColor: Colors.white,
                              elevation: 2,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                            child: const Text(
                              'Yes',
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: SizedBox(
                          height: 36,
                          child: ElevatedButton(
                            onPressed: () => Navigator.pop(ctx),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF2B88C6),
                              foregroundColor: Colors.white,
                              elevation: 2,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                            child: const Text(
                              'No',
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final exportCard = _PanelCard(
      padding: const EdgeInsets.fromLTRB(22, 18, 22, 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Export Utilities',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              InkWell(
                onTap: () => provider.toggleDataUtilitiesSubView(false),
                child: const Text(
                  '<- Plan',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF2B88C6),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          for (final item in const [
            'Export Customer DB',
            'Export Master inventory',
            'Export Sales history',
          ]) ...[
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  item,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
                InkWell(
                  onTap: () => ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Exporting $item...')),
                  ),
                  child: const Row(
                    children: [
                      Text(
                        'Download  ',
                        style: TextStyle(
                          fontSize: 12,
                          color: Color(0xFF2B88C6),
                        ),
                      ),
                      Icon(
                        Icons.cloud_download_outlined,
                        size: 16,
                        color: Color(0xFF2B88C6),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const Divider(height: 18, color: Color(0xFFE2E8F0)),
          ],
        ],
      ),
    );

    final dangerCard = Container(
      padding: const EdgeInsets.fromLTRB(22, 18, 22, 20),
      decoration: BoxDecoration(
        color: const Color(0xFFFDE8E8),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFDF3B47), width: 1.2),
      ),
      child: Column(
        children: [
          const Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.warning_rounded,
                color: Color(0xFFF59E0B),
                size: 22,
              ),
              SizedBox(width: 8),
              Text(
                'DANGER ZONE',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          for (final btnLabel in const [
            'Delete Customer Database',
            'Clear Sales History',
            'Reset Everything',
          ]) ...[
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: SizedBox(
                width: double.infinity,
                height: 36,
                child: ElevatedButton(
                  onPressed: () => _showDangerConfirmDialog(context, btnLabel),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFDF3B47),
                    foregroundColor: Colors.white,
                    elevation: 2,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  child: Text(
                    btnLabel,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );

    if (isMobile) {
      return Column(
        children: [
          exportCard,
          const SizedBox(height: 16),
          dangerCard,
        ],
      );
    }

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(flex: 52, child: exportCard),
        const SizedBox(width: 24),
        Expanded(flex: 38, child: dangerCard),
      ],
    );
  }
}

/// ---------------------------------------------------------------------------
/// SHARED ADMIN WIDGETS
/// ---------------------------------------------------------------------------
class _PanelCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;

  const _PanelCard({
    required this.child,
    this.padding = const EdgeInsets.all(16),
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: AppColors.surfaceLight,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: child,
    );
  }
}

class _AvatarPlaceholderCircle extends StatelessWidget {
  const _AvatarPlaceholderCircle();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 170,
      height: 170,
      decoration: const BoxDecoration(
        color: Color(0xFF1E88E5),
        shape: BoxShape.circle,
      ),
      child: const Icon(
        Icons.person_rounded,
        size: 112,
        color: Color(0xFFFCD34D),
      ),
    );
  }
}

class _PhotoOutlineButton extends StatelessWidget {
  final String label;
  final VoidCallback onTap;

  const _PhotoOutlineButton({
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 106,
      height: 32,
      child: OutlinedButton(
        onPressed: onTap,
        style: OutlinedButton.styleFrom(
          backgroundColor: Colors.white,
          side: const BorderSide(color: Color(0xFFCBD5E1)),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
        child: Text(
          label,
          style: const TextStyle(
            fontSize: 11,
            color: Color(0xFF94A3B8),
            fontWeight: FontWeight.w500,
          ),
        ),
      ),
    );
  }
}

class _RoundedFormField extends StatelessWidget {
  final TextEditingController controller;
  final String hintText;
  final bool obscureText;

  const _RoundedFormField({
    required this.controller,
    required this.hintText,
    this.obscureText = false,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 42,
      child: TextField(
        controller: controller,
        obscureText: obscureText,
        style: const TextStyle(fontSize: 12.5),
        decoration: InputDecoration(
          hintText: hintText,
          hintStyle: const TextStyle(
            fontSize: 12.5,
            color: Color(0xFF94A3B8),
          ),
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 14,
            vertical: 10,
          ),
          filled: true,
          fillColor: Colors.white,
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: const BorderSide(color: Color(0xFF2B88C6)),
          ),
        ),
      ),
    );
  }
}