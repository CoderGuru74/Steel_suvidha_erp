import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/network/erp_api_client.dart';
import '../../../core/utils/responsive.dart';
import 'models/sales_models.dart';
import 'providers/sales_dashboard_provider.dart';

class SalesPanelDashboard extends SalesDashboard {
  const SalesPanelDashboard({super.key, super.title = 'Sales Panel'});
}

class SalesDashboard extends StatelessWidget {
  final String title;

  const SalesDashboard({super.key, this.title = 'Sales'});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => SalesDashboardProvider(),
      child: const _SalesDashboardScaffold(),
    );
  }
}

class _SalesDashboardScaffold extends StatefulWidget {
  const _SalesDashboardScaffold();

  @override
  State<_SalesDashboardScaffold> createState() =>
      _SalesDashboardScaffoldState();
}

class _SalesDashboardScaffoldState extends State<_SalesDashboardScaffold> {
  String _companyName = 'PixelNode';

  @override
  void initState() {
    super.initState();
    _loadCompanySession();
  }

  Future<void> _loadCompanySession() async {
    String foundCompany = '';

    final prefs = await SharedPreferences.getInstance();
    for (final key in prefs.getKeys()) {
      final raw = prefs.get(key);
      if (raw is String && raw.trim().startsWith('{')) {
        try {
          final decoded = jsonDecode(raw);
          if (decoded is Map) {
            final map = Map<String, dynamic>.from(decoded);
            final nestedUser = map['user'] is Map
                ? Map<String, dynamic>.from(map['user'] as Map)
                : map;

            final candidateStore = (nestedUser['storeName'] ??
                    nestedUser['store_name'] ??
                    nestedUser['companyName'] ??
                    nestedUser['company_name'] ??
                    map['storeName'] ??
                    map['store_name'] ??
                    map['companyName'] ??
                    map['company_name'] ??
                    '')
                .toString()
                .trim();

            if (candidateStore.isNotEmpty) {
              foundCompany = candidateStore;
              break;
            }
          }
        } catch (_) {}
      }
    }

    if (foundCompany.isEmpty) {
      foundCompany = (prefs.getString('store_name') ??
              prefs.getString('storeName') ??
              prefs.getString('company_name') ??
              prefs.getString('companyName') ??
              '')
          .trim();
    }

    if (foundCompany.isNotEmpty && mounted) {
      setState(() => _companyName = foundCompany);
    }

    try {
      final brandingRes =
          await ErpApiClient.instance.get('/api/admin/branding');
      final branding = brandingRes['branding'];
      if (branding is Map) {
        final backendStore =
            (branding['store_name'] ?? branding['storeName'] ?? '')
                .toString()
                .trim();
        if (backendStore.isNotEmpty && mounted) {
          setState(() => _companyName = backendStore);
        }
      }
    } catch (_) {}
  }

  String _headerTopTitle(SalesPanelPage page) {
    return page == SalesPanelPage.inventoryManagement
        ? 'Inventory Management'
        : 'Store Dashboard';
  }

  String _headerMainTitle(SalesPanelPage page) {
    switch (page) {
      case SalesPanelPage.storeDashboard:
      case SalesPanelPage.inventoryManagement:
        return 'Welcome back, $_companyName!';
      case SalesPanelPage.customersDashboard:
        return 'Customers dashboard';
      case SalesPanelPage.orderInvoice:
        return 'Order Invoice & Full Bill';
      case SalesPanelPage.orderDetails:
        return 'Order Details';
    }
  }

  bool _isMainTitleGreeting(SalesPanelPage page) {
    return page == SalesPanelPage.storeDashboard ||
        page == SalesPanelPage.inventoryManagement;
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<SalesDashboardProvider>();
    final bool isMobile = Responsive.isMobile(context);
    final page = provider.currentPage;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final horizontalPad = provider.isSidebarOpen && !isMobile
                ? 20.0
                : (isMobile ? 14.0 : 58.0);

            return Stack(
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (provider.isSidebarOpen && !isMobile)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(12, 12, 0, 12),
                        child: _SalesBlackSidebar(
                          currentPage: page,
                          companyName: _companyName,
                          onSelectPage: provider.openPage,
                          onClose: () => provider.setSidebarOpen(false),
                        ),
                      ),
                    Expanded(
                      child: SingleChildScrollView(
                        padding: EdgeInsets.fromLTRB(
                          horizontalPad,
                          14,
                          isMobile ? 14 : 26,
                          18,
                        ),
                        child: ConstrainedBox(
                          constraints: BoxConstraints(
                            minHeight: constraints.maxHeight - 32,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  _SalesTopHeader(
                                    topLabel: _headerTopTitle(page),
                                    mainLabel: _headerMainTitle(page),
                                    companyName: _companyName,
                                    isGreeting: _isMainTitleGreeting(page),
                                    showLogo:
                                        page != SalesPanelPage.orderInvoice &&
                                            !provider.isSidebarOpen,
                                  ),
                                  if (provider.errorMessage != null &&
                                      provider.errorMessage!.isNotEmpty) ...[
                                    const SizedBox(height: 10),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 12,
                                        vertical: 8,
                                      ),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFFFDE8E8),
                                        borderRadius: BorderRadius.circular(10),
                                        border: Border.all(
                                          color: const Color(0xFFDC2626),
                                        ),
                                      ),
                                      child: Text(
                                        provider.errorMessage!,
                                        style: const TextStyle(
                                          fontSize: 12,
                                          color: Color(0xFF991B1B),
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                    ),
                                  ],
                                  const SizedBox(height: 14),
                                  _buildPageBody(
                                    context,
                                    provider,
                                    _companyName,
                                    isMobile,
                                    constraints.maxHeight,
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                if (provider.isLoading)
                  const Positioned(
                    top: 0,
                    left: 0,
                    right: 0,
                    child: LinearProgressIndicator(minHeight: 2.5),
                  ),
                if (!provider.isSidebarOpen)
                  Positioned(
                    top: 14,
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
                          width: 46,
                          height: 46,
                          child: Icon(
                            Icons.menu_rounded,
                            color: Colors.white,
                            size: 22,
                          ),
                        ),
                      ),
                    ),
                  ),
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
                          child: _SalesBlackSidebar(
                            currentPage: page,
                            companyName: _companyName,
                            onSelectPage: (p) {
                              provider.openPage(p);
                              provider.setSidebarOpen(false);
                            },
                            onClose: () => provider.setSidebarOpen(false),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildPageBody(
    BuildContext context,
    SalesDashboardProvider provider,
    String companyName,
    bool isMobile,
    double viewportHeight,
  ) {
    switch (provider.currentPage) {
      case SalesPanelPage.storeDashboard:
        return _StoreDashboardView(
          provider: provider,
          isMobile: isMobile,
          viewportHeight: viewportHeight,
        );
      case SalesPanelPage.customersDashboard:
        return _CustomersDashboardView(
          provider: provider,
          isMobile: isMobile,
        );
      case SalesPanelPage.inventoryManagement:
        return _InventoryManagementView(
          provider: provider,
          isMobile: isMobile,
          viewportHeight: viewportHeight,
        );
      case SalesPanelPage.orderInvoice:
        return _OrderInvoiceView(
          provider: provider,
          companyName: companyName,
          isMobile: isMobile,
          viewportHeight: viewportHeight,
        );
      case SalesPanelPage.orderDetails:
        return _OrderDetailsView(
          provider: provider,
          isMobile: isMobile,
        );
    }
  }
}

class _SalesTopHeader extends StatelessWidget {
  final String topLabel;
  final String mainLabel;
  final String companyName;
  final bool isGreeting;
  final bool showLogo;

  const _SalesTopHeader({
    required this.topLabel,
    required this.mainLabel,
    required this.companyName,
    required this.isGreeting,
    required this.showLogo,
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
              Text(
                topLabel,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 15.5,
                  fontWeight: FontWeight.w400,
                  color: Color(0xFF6BA3D6),
                  height: 1.15,
                ),
              ),
              const SizedBox(height: 2),
              if (!isGreeting)
                Text(
                  mainLabel,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 25,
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
                      fontSize: 25,
                      color: AppColors.textPrimary,
                      height: 1.15,
                    ),
                    children: [
                      const TextSpan(
                        text: 'Welcome back, ',
                        style: TextStyle(fontWeight: FontWeight.w400),
                      ),
                      TextSpan(
                        text: '$companyName!',
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
        if (showLogo) ...[
          const SizedBox(width: 10),
          Image.asset(
            'assets/images/logo.png',
            height: 46,
            fit: BoxFit.contain,
            errorBuilder: (_, __, ___) => Text(
              companyName,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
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

class _SalesBlackSidebar extends StatelessWidget {
  final SalesPanelPage currentPage;
  final String companyName;
  final ValueChanged<SalesPanelPage> onSelectPage;
  final VoidCallback onClose;

  const _SalesBlackSidebar({
    required this.currentPage,
    required this.companyName,
    required this.onSelectPage,
    required this.onClose,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 224,
      decoration: BoxDecoration(
        color: Colors.black,
        borderRadius: BorderRadius.circular(22),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Image.asset(
                      'assets/images/logo.png',
                      height: 36,
                      fit: BoxFit.contain,
                      errorBuilder: (_, __, ___) => Text(
                        companyName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      companyName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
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
          const SizedBox(height: 24),
          for (final p in SalesPanelPage.values)
            Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: InkWell(
                onTap: () => onSelectPage(p),
                child: Row(
                  children: [
                    Icon(
                      _iconForPage(p),
                      size: 18,
                      color: currentPage == p
                          ? const Color(0xFF60A5FA)
                          : Colors.white,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        p.label,
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: currentPage == p
                              ? FontWeight.w600
                              : FontWeight.w400,
                          color: currentPage == p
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
                  style: TextStyle(color: Colors.white, fontSize: 12.5),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  IconData _iconForPage(SalesPanelPage page) {
    switch (page) {
      case SalesPanelPage.storeDashboard:
        return Icons.storefront_outlined;
      case SalesPanelPage.customersDashboard:
        return Icons.groups_2_outlined;
      case SalesPanelPage.inventoryManagement:
        return Icons.inventory_2_outlined;
      case SalesPanelPage.orderInvoice:
        return Icons.receipt_long_outlined;
      case SalesPanelPage.orderDetails:
        return Icons.list_alt_rounded;
    }
  }
}

/// ---------------------------------------------------------------------------
/// 1. STORE DASHBOARD
/// ---------------------------------------------------------------------------
class _StoreDashboardView extends StatelessWidget {
  final SalesDashboardProvider provider;
  final bool isMobile;
  final double viewportHeight;

  const _StoreDashboardView({
    required this.provider,
    required this.isMobile,
    required this.viewportHeight,
  });

  void _showAddCustomerDialog(BuildContext context) {
    final companyCtrl = TextEditingController();
    final contactCtrl = TextEditingController();
    final phoneCtrl = TextEditingController();
    final gstinCtrl = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text(
          'Add New Customer',
          style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: companyCtrl,
                decoration: const InputDecoration(labelText: 'Company Name'),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: contactCtrl,
                decoration: const InputDecoration(labelText: 'Contact Person'),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: phoneCtrl,
                decoration: const InputDecoration(labelText: 'Phone'),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: gstinCtrl,
                decoration: const InputDecoration(labelText: 'GSTIN'),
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
              final ok = await provider.addCustomer(
                companyName: companyCtrl.text,
                contactPerson: contactCtrl.text,
                phone: phoneCtrl.text,
                gstin: gstinCtrl.text,
              );
              if (!ctx.mounted) return;
              Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    ok
                        ? 'Customer saved to database.'
                        : (provider.errorMessage ?? 'Could not save customer'),
                  ),
                ),
              );
            },
            child: const Text('Save Customer'),
          ),
        ],
      ),
    );
  }

  Widget _kpiCard({
    required String title,
    required int count,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
        decoration: _elevatedCardDecoration(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              title,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              '$count',
              style: const TextStyle(
                fontSize: 22,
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

  Widget _maybeExpanded({
    required bool useExpanded,
    required Widget child,
  }) {
    if (useExpanded) {
      return Expanded(child: child);
    }
    return child;
  }

  @override
  Widget build(BuildContext context) {
    final currentOrders = provider.allOrders.take(4).toList();
    final recentCustomers = provider.allCustomers.take(3).toList();
    final sectionHeight = (viewportHeight - 125).clamp(430.0, 660.0);
    final useBoundedFlex = !isMobile && sectionHeight.isFinite;

    final leftKpiCol = Column(
      mainAxisSize: useBoundedFlex ? MainAxisSize.max : MainAxisSize.min,
      children: [
        _maybeExpanded(
          useExpanded: useBoundedFlex,
          child: _kpiCard(
            title: "Today's orders",
            count: provider.todaysOrdersCount,
            onTap: () => provider.openPage(SalesPanelPage.orderDetails),
          ),
        ),
        const SizedBox(height: 12),
        _maybeExpanded(
          useExpanded: useBoundedFlex,
          child: _kpiCard(
            title: 'Orders in Processing',
            count: provider.ordersInProcessingCount,
            onTap: () => provider.openPage(SalesPanelPage.orderDetails),
          ),
        ),
        const SizedBox(height: 12),
        _maybeExpanded(
          useExpanded: useBoundedFlex,
          child: _kpiCard(
            title: 'Pending Estimates',
            count: provider.pendingEstimatesCount,
            onTap: () => provider.openPage(SalesPanelPage.orderInvoice),
          ),
        ),
        const SizedBox(height: 14),
        SizedBox(
          width: double.infinity,
          height: 40,
          child: ElevatedButton.icon(
            onPressed: () =>
                provider.openPage(SalesPanelPage.inventoryManagement),
            icon: const Icon(Icons.add, size: 16),
            label: const Text(
              'Create New Order',
              style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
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
    );

    final middleOrdersCol = Column(
      mainAxisSize: useBoundedFlex ? MainAxisSize.max : MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Current orders',
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            IconButton(
              onPressed: provider.loadOverview,
              icon: const Icon(Icons.refresh_rounded, size: 18),
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(),
              tooltip: 'Refresh orders',
            ),
          ],
        ),
        const SizedBox(height: 8),
        if (currentOrders.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: _elevatedCardDecoration(),
            child: const Text(
              'No orders in database yet. Create an order to see it here.',
              style: TextStyle(fontSize: 12, color: Color(0xFF64748B)),
            ),
          )
        else
          for (int i = 0; i < currentOrders.length; i++) ...[
            if (i > 0) const SizedBox(height: 10),
            _maybeExpanded(
              useExpanded: useBoundedFlex,
              child: _BlueAccentOrderCard(
                order: currentOrders[i],
                onTap: () => provider.openInvoiceForOrder(currentOrders[i]),
              ),
            ),
          ],
      ],
    );

    final rightCustomersCol = Column(
      mainAxisSize: useBoundedFlex ? MainAxisSize.max : MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Recent Customers',
          style: TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 8),
        if (recentCustomers.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: _elevatedCardDecoration(),
            child: const Text(
              'No customers in database yet. Tap Add New Customer.',
              style: TextStyle(fontSize: 12, color: Color(0xFF64748B)),
            ),
          )
        else
          for (int i = 0; i < recentCustomers.length; i++) ...[
            if (i > 0) const SizedBox(height: 12),
            _maybeExpanded(
              useExpanded: useBoundedFlex,
              child: _BlueAccentCustomerCard(
                customer: recentCustomers[i],
                onTap: () {
                  provider.selectCustomer(recentCustomers[i]);
                  provider.openPage(SalesPanelPage.customersDashboard);
                },
              ),
            ),
          ],
        const SizedBox(height: 14),
        SizedBox(
          width: double.infinity,
          height: 40,
          child: ElevatedButton.icon(
            onPressed: () => _showAddCustomerDialog(context),
            icon: const Icon(Icons.add, size: 16),
            label: const Text(
              'Add New Customer',
              style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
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
    );

    if (isMobile) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          leftKpiCol,
          const SizedBox(height: 16),
          middleOrdersCol,
          const SizedBox(height: 16),
          rightCustomersCol,
        ],
      );
    }

    return SizedBox(
      height: sectionHeight,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(flex: 25, child: leftKpiCol),
          const SizedBox(width: 14),
          Expanded(flex: 39, child: middleOrdersCol),
          const SizedBox(width: 14),
          Expanded(flex: 36, child: rightCustomersCol),
        ],
      ),
    );
  }
}

/// ---------------------------------------------------------------------------
/// 2. CUSTOMERS DASHBOARD
/// ---------------------------------------------------------------------------
class _CustomersDashboardView extends StatelessWidget {
  final SalesDashboardProvider provider;
  final bool isMobile;

  const _CustomersDashboardView({
    required this.provider,
    required this.isMobile,
  });

  void _openAddCustomerModal(BuildContext context) {
    final companyCtrl = TextEditingController();
    final contactCtrl = TextEditingController();
    final phoneCtrl = TextEditingController();
    final gstinCtrl = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text(
          '+ Add Customer',
          style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: companyCtrl,
              decoration: const InputDecoration(labelText: 'Company Name'),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: contactCtrl,
              decoration: const InputDecoration(labelText: 'Contact Person'),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: phoneCtrl,
              decoration: const InputDecoration(labelText: 'Phone'),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: gstinCtrl,
              decoration: const InputDecoration(labelText: 'GSTIN'),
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
              backgroundColor: const Color(0xFFDF3B47),
              foregroundColor: Colors.white,
            ),
            onPressed: () async {
              final ok = await provider.addCustomer(
                companyName: companyCtrl.text,
                contactPerson: contactCtrl.text,
                phone: phoneCtrl.text,
                gstin: gstinCtrl.text,
              );
              if (!ctx.mounted) return;
              Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    ok
                        ? 'Customer added to database.'
                        : (provider.errorMessage ?? 'Could not add customer'),
                  ),
                ),
              );
            },
            child: const Text('Add'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final items = provider.pagedCustomers;

    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            SizedBox(
              height: 36,
              child: ElevatedButton.icon(
                onPressed: () => _openAddCustomerModal(context),
                icon: const Icon(Icons.add, size: 15),
                label: const Text(
                  'Add Customer',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFDF3B47),
                  foregroundColor: Colors.white,
                  elevation: 3,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(18),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            SizedBox(
              width: isMobile ? 165 : 220,
              height: 36,
              child: TextField(
                onChanged: provider.setCustomerSearch,
                style: const TextStyle(fontSize: 12),
                decoration: InputDecoration(
                  prefixIcon: const Icon(
                    Icons.search_rounded,
                    size: 16,
                    color: Color(0xFF94A3B8),
                  ),
                  hintText: 'Search Customers',
                  hintStyle: const TextStyle(
                    fontSize: 11.5,
                    color: Color(0xFF94A3B8),
                  ),
                  contentPadding: const EdgeInsets.symmetric(vertical: 6),
                  filled: true,
                  fillColor: Colors.white,
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(18),
                    borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(18),
                    borderSide: const BorderSide(color: Color(0xFF2B88C6)),
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        if (items.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(24),
            decoration: _elevatedCardDecoration(),
            child: const Text(
              'No customers found in database.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12.5, color: Color(0xFF64748B)),
            ),
          )
        else
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: items.length,
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: isMobile ? 1 : 3,
              crossAxisSpacing: 14,
              mainAxisSpacing: 14,
              childAspectRatio: isMobile ? 2.8 : 2.55,
            ),
            itemBuilder: (context, idx) => _BlueAccentCustomerCard(
              customer: items[idx],
              onTap: () {
                provider.selectCustomer(items[idx]);
                provider.openPage(SalesPanelPage.inventoryManagement);
              },
            ),
          ),
        const SizedBox(height: 14),
        _PaginationFooter(
          currentPage: provider.customerPage,
          totalPages: provider.totalCustomerPages,
          onSelectPage: provider.setCustomerPage,
          onNext: provider.nextCustomerPage,
        ),
      ],
    );
  }
}

/// ---------------------------------------------------------------------------
/// 3. INVENTORY MANAGEMENT (ORDER BUILDER)
/// ---------------------------------------------------------------------------
class _InventoryManagementView extends StatefulWidget {
  final SalesDashboardProvider provider;
  final bool isMobile;
  final double viewportHeight;

  const _InventoryManagementView({
    required this.provider,
    required this.isMobile,
    required this.viewportHeight,
  });

  @override
  State<_InventoryManagementView> createState() =>
      _InventoryManagementViewState();
}

class _InventoryManagementViewState extends State<_InventoryManagementView> {
  String? _productType;
  String? _brand;
  String? _specification;
  String? _grade;

  final _lengthCtrl = TextEditingController();
  final _quantityCtrl = TextEditingController();
  final _weightPrefixCtrl = TextEditingController();
  final _actualWeightCtrl = TextEditingController();
  final _purchasePriceCtrl = TextEditingController();
  final _sellingPriceCtrl = TextEditingController();

  @override
  void dispose() {
    _lengthCtrl.dispose();
    _quantityCtrl.dispose();
    _weightPrefixCtrl.dispose();
    _actualWeightCtrl.dispose();
    _purchasePriceCtrl.dispose();
    _sellingPriceCtrl.dispose();
    super.dispose();
  }

  void _handleAddItem() {
    widget.provider.addDraftInventoryItem(
      SalesInventoryDraftItem(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        productType: _productType ?? 'TMT Bar',
        brand: _brand ?? 'Tata Tiscon',
        specification: _specification ?? '12mm',
        grade: _grade ?? 'FE500D',
        length:
            _lengthCtrl.text.trim().isEmpty ? '12m' : _lengthCtrl.text.trim(),
        quantity:
            _quantityCtrl.text.trim().isEmpty ? '1' : _quantityCtrl.text.trim(),
        weightPrefix: _weightPrefixCtrl.text.trim(),
        actualWeight: _actualWeightCtrl.text.trim(),
        purchasePrice: _purchasePriceCtrl.text.trim(),
        sellingPrice: _sellingPriceCtrl.text.trim().isEmpty
            ? '55'
            : _sellingPriceCtrl.text.trim(),
      ),
    );
    _lengthCtrl.clear();
    _quantityCtrl.clear();
    _weightPrefixCtrl.clear();
    _actualWeightCtrl.clear();
    _purchasePriceCtrl.clear();
    _sellingPriceCtrl.clear();
  }

  Future<void> _handleSaveOrder() async {
    final ok = await widget.provider.createOrderFromDraftAndOpenInvoice();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          ok
              ? 'Order saved to database and invoice generated.'
              : (widget.provider.errorMessage ?? 'Could not create order'),
        ),
      ),
    );
  }

  Widget _dropdownBox({
    required String? value,
    required List<String> items,
    required ValueChanged<String?> onChanged,
  }) {
    return Container(
      height: 28,
      padding: const EdgeInsets.symmetric(horizontal: 6),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(5),
        border: Border.all(color: const Color(0xFF93C5FD)),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: value,
          isExpanded: true,
          icon: const Icon(
            Icons.arrow_drop_down,
            size: 16,
            color: Colors.black87,
          ),
          style: const TextStyle(fontSize: 11, color: AppColors.textPrimary),
          items: items
              .map((e) => DropdownMenuItem(value: e, child: Text(e)))
              .toList(),
          onChanged: onChanged,
        ),
      ),
    );
  }

  Widget _miniField(TextEditingController ctrl, {bool showArrows = false}) {
    return SizedBox(
      height: 28,
      child: TextField(
        controller: ctrl,
        style: const TextStyle(fontSize: 11),
        decoration: InputDecoration(
          isDense: true,
          contentPadding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
          suffixIcon: showArrows
              ? const Icon(
                  Icons.unfold_more_rounded,
                  size: 13,
                  color: Colors.black54,
                )
              : null,
          suffixIconConstraints:
              const BoxConstraints(minWidth: 18, minHeight: 24),
          filled: true,
          fillColor: Colors.white,
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(5),
            borderSide: const BorderSide(color: Color(0xFF93C5FD)),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(5),
            borderSide: const BorderSide(color: Color(0xFF2563EB)),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final drafts = widget.provider.draftItems;
    final customers = widget.provider.allCustomers;
    final selectedCust = widget.provider.selectedCustomer;
    final cardMinHeight = (widget.viewportHeight - 190).clamp(320.0, 520.0);

    final labels = const [
      'Product Type',
      'Brand',
      'Specification',
      'Grade',
      'Lenght',
      'Quantity',
      'Weight Pre-fixed',
      'Actual Weight',
      'Purchase Price',
      'Selling Price',
    ];

    final inputs = [
      _dropdownBox(
        value: _productType,
        items: const ['TMT Bar', 'Angle', 'Channel', 'Plate'],
        onChanged: (v) => setState(() => _productType = v),
      ),
      _dropdownBox(
        value: _brand,
        items: const ['Tata Tiscon', 'JSW Steel', 'SAIL', 'Shyam'],
        onChanged: (v) => setState(() => _brand = v),
      ),
      _dropdownBox(
        value: _specification,
        items: const ['8mm', '10mm', '12mm', '16mm', '22mm'],
        onChanged: (v) => setState(() => _specification = v),
      ),
      _dropdownBox(
        value: _grade,
        items: const ['FE500', 'FE500D', 'FE550D'],
        onChanged: (v) => setState(() => _grade = v),
      ),
      _miniField(_lengthCtrl),
      _miniField(_quantityCtrl, showArrows: true),
      _miniField(_weightPrefixCtrl),
      _miniField(_actualWeightCtrl),
      _miniField(_purchasePriceCtrl, showArrows: true),
      _miniField(_sellingPriceCtrl, showArrows: true),
    ];

    return Column(
      children: [
        if (customers.isNotEmpty) ...[
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: _elevatedCardDecoration(),
            child: Row(
              children: [
                const Text(
                  'Customer: ',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      value: selectedCust != null &&
                              customers.any((c) => c.id == selectedCust.id)
                          ? selectedCust.id
                          : customers.first.id,
                      isExpanded: true,
                      items: customers
                          .map(
                            (c) => DropdownMenuItem<String>(
                              value: c.id,
                              child: Text(
                                '${c.companyName} (${c.contactPerson})',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontSize: 12),
                              ),
                            ),
                          )
                          .toList(),
                      onChanged: (id) {
                        if (id == null) return;
                        final match = customers.firstWhere((c) => c.id == id);
                        widget.provider.selectCustomer(match);
                      },
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
        ],
        Container(
          width: double.infinity,
          constraints: BoxConstraints(minHeight: cardMinHeight),
          padding: const EdgeInsets.fromLTRB(18, 22, 18, 22),
          decoration: _elevatedCardDecoration(),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              if (!widget.isMobile)
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (int i = 0; i < labels.length; i++) ...[
                      if (i > 0) const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          children: [
                            Text(
                              labels[i],
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w600,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 6),
                            inputs[i],
                          ],
                        ),
                      ),
                    ],
                  ],
                )
              else
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    for (int i = 0; i < labels.length; i++)
                      SizedBox(
                        width: 150,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              labels[i],
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 4),
                            inputs[i],
                          ],
                        ),
                      ),
                  ],
                ),
              if (drafts.isNotEmpty) ...[
                const SizedBox(height: 16),
                for (final item in drafts)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF8FAFC),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: const Color(0xFFE2E8F0)),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            '${item.displayName}  •  Qty: ${item.parsedQty}',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          Row(
                            children: [
                              Text(
                                'Rate: ₹${item.parsedRate}  |  ₹${item.parsedQty * item.parsedRate}',
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFF2B88C6),
                                ),
                              ),
                              const SizedBox(width: 8),
                              InkWell(
                                onTap: () => widget.provider
                                    .removeDraftInventoryItem(item.id),
                                child: const Icon(
                                  Icons.close,
                                  size: 16,
                                  color: Color(0xFFDC2626),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
              const SizedBox(height: 24),
              SizedBox(
                width: 118,
                height: 36,
                child: ElevatedButton(
                  onPressed: _handleAddItem,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFDF3B47),
                    foregroundColor: Colors.white,
                    elevation: 3,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(18),
                    ),
                  ),
                  child: const Text(
                    'Add Item',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        SizedBox(
          width: 220,
          height: 36,
          child: ElevatedButton(
            onPressed: widget.provider.isLoading ? null : _handleSaveOrder,
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF2B88C6),
              foregroundColor: Colors.white,
              elevation: 3,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            child: const Text(
              'Save Order & View Estimate',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
            ),
          ),
        ),
      ],
    );
  }
}

/// ---------------------------------------------------------------------------
/// 4. ORDER INVOICE, PAYMENT COLLECTION & FULL BILL
/// ---------------------------------------------------------------------------
class _OrderInvoiceView extends StatelessWidget {
  final SalesDashboardProvider provider;
  final String companyName;
  final bool isMobile;
  final double viewportHeight;

  const _OrderInvoiceView({
    required this.provider,
    required this.companyName,
    required this.isMobile,
    required this.viewportHeight,
  });

  Future<void> _openCollectPaymentDialog(
    BuildContext context,
    SalesOrderRecord order,
  ) async {
    String selectedMode =
        order.paymentMode.isNotEmpty ? order.paymentMode : 'Cash';
    final amountCtrl = TextEditingController(
      text: order.paidAmount > 0
          ? order.paidAmount.toStringAsFixed(0)
          : order.totalAmount.toString(),
    );
    final refCtrl = TextEditingController();

    const modes = ['Cash', 'UPI', 'Bank Transfer', 'Card', 'Credit'];

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => AlertDialog(
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: Text(
            'Collect Payment • ${order.orderCode}',
            style: const TextStyle(fontSize: 16.5, fontWeight: FontWeight.w700),
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Bill Total: ₹ ${order.totalAmount}',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF2B88C6),
                  ),
                ),
                const SizedBox(height: 12),
                const Text(
                  'Payment Mode',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final mode in modes)
                      ChoiceChip(
                        label: Text(mode, style: const TextStyle(fontSize: 11.5)),
                        selected: selectedMode == mode,
                        onSelected: (_) =>
                            setModalState(() => selectedMode = mode),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: amountCtrl,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(
                    labelText: 'Amount Collected (₹)',
                  ),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: refCtrl,
                  decoration: const InputDecoration(
                    labelText: 'UPI / Transaction / Cheque Ref (Optional)',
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
                backgroundColor: const Color(0xFF15803D),
                foregroundColor: Colors.white,
              ),
              onPressed: () async {
                final amt = double.tryParse(amountCtrl.text.trim()) ?? 0.0;
                Navigator.pop(ctx);
                final ok = await provider.collectPaymentForSelectedOrder(
                  paymentMode: selectedMode,
                  amount: amt,
                  paymentRef: refCtrl.text,
                );
                if (!context.mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      ok
                          ? 'Payment ($selectedMode) recorded for ${order.orderCode}.'
                          : (provider.errorMessage ??
                              'Could not record payment.'),
                    ),
                  ),
                );
              },
              child: const Text('Confirm & Generate Bill'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showFullBillModal(
    BuildContext context,
    SalesOrderRecord order,
    String storeTitle,
  ) async {
    final billText = provider.buildFullBillText(order, storeTitle);
    await provider.copyBillToClipboard(billText);
    if (!context.mounted) return;

    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            Expanded(
              child: Text(
                'Full Bill • ${order.orderCode}',
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
              ),
            ),
            const Chip(label: Text('COPIED', style: TextStyle(fontSize: 10.5))),
          ],
        ),
        content: SizedBox(
          width: 520,
          child: SingleChildScrollView(
            child: SelectableText(
              billText,
              style: const TextStyle(fontSize: 11.5, fontFamily: 'monospace'),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final order = provider.selectedInvoiceOrder;

    if (order == null) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(24),
        decoration: _elevatedCardDecoration(),
        child: const Text(
          'No order selected. Create an order or tap an order card to view its invoice.',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 13, color: Color(0xFF64748B)),
        ),
      );
    }

    final storeTitle =
        order.storeName.isNotEmpty ? order.storeName : companyName;

    final leftActionColumn = Column(
      children: [
        const SizedBox(height: 60),
        SizedBox(
          width: isMobile ? double.infinity : 250,
          height: 40,
          child: ElevatedButton.icon(
            onPressed: provider.isLoading
                ? null
                : () => _openCollectPaymentDialog(context, order),
            icon: const Icon(Icons.payments_outlined, size: 17),
            label: const Text(
              'Collect Payment',
              style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF15803D),
              foregroundColor: Colors.white,
              elevation: 3,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          width: isMobile ? double.infinity : 250,
          height: 40,
          child: OutlinedButton.icon(
            onPressed: () => _showFullBillModal(context, order, storeTitle),
            icon: const Icon(
              Icons.receipt_long_outlined,
              size: 16,
              color: Color(0xFF2B88C6),
            ),
            label: const Text(
              'Generate Full Bill',
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: Color(0xFF2B88C6),
              ),
            ),
            style: OutlinedButton.styleFrom(
              backgroundColor: Colors.white,
              side: const BorderSide(color: Color(0xFF60A5FA)),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          width: isMobile ? double.infinity : 250,
          height: 40,
          child: ElevatedButton.icon(
            onPressed: () => _showFullBillModal(context, order, storeTitle),
            icon: const Icon(Icons.ios_share_rounded, size: 16),
            label: const Text(
              'Share / Print Bill',
              style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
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
        const SizedBox(height: 12),
        SizedBox(
          width: isMobile ? double.infinity : 250,
          height: 40,
          child: ElevatedButton(
            onPressed: provider.isLoading
                ? null
                : () async {
                    final ok = await provider.sendSelectedOrderToProcessing();
                    if (!context.mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          ok
                              ? '${order.orderCode} moved to In Processing.'
                              : (provider.errorMessage ??
                                  'Could not update order status'),
                        ),
                      ),
                    );
                  },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFDF3B47),
              foregroundColor: Colors.white,
              elevation: 3,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            child: const Text(
              'Send to Processing Team',
              style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
            ),
          ),
        ),
      ],
    );

    final rightInvoiceSheet = Container(
      width: double.infinity,
      constraints: BoxConstraints(
        minHeight: (viewportHeight - 105).clamp(440.0, 760.0),
      ),
      padding: const EdgeInsets.fromLTRB(26, 22, 26, 22),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.10),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Store:',
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        storeTitle,
                        style: const TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      if (order.storeContact.isNotEmpty)
                        Text(
                          order.storeContact,
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w500,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      if (order.storePhone.isNotEmpty)
                        Text(
                          'Phone : ${order.storePhone}',
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w500,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      if (order.storeGstin.isNotEmpty)
                        Text(
                          'GSTIN : ${order.storeGstin}',
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w500,
                            color: AppColors.textPrimary,
                          ),
                        ),
                    ],
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Image.asset(
                        'assets/images/logo.png',
                        height: 42,
                        fit: BoxFit.contain,
                        errorBuilder: (_, __, ___) => Text(
                          storeTitle,
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: order.isProcessedWeight
                              ? const Color(0xFFDDD6FE)
                              : const Color(0xFFDBEAFE),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          order.statusLabel,
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                            color: order.isProcessedWeight
                                ? const Color(0xFF4C1D95)
                                : const Color(0xFF1D4ED8),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 16),
              const Text(
                'Customer :',
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                order.customerName,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              Text(
                '${order.orderCode}  •  ${order.contactPerson}',
                style: const TextStyle(
                  fontSize: 12.5,
                  color: AppColors.textPrimary,
                ),
              ),
              Text(
                'Phone : ${order.phone}',
                style: const TextStyle(
                  fontSize: 12.5,
                  color: AppColors.textPrimary,
                ),
              ),
              Text(
                'GSTIN : ${order.gstin}',
                style: const TextStyle(
                  fontSize: 12.5,
                  color: AppColors.textPrimary,
                ),
              ),
              if (order.paymentMode.isNotEmpty || order.paidAmount > 0)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(
                    'Payment : ${order.paymentMode.isNotEmpty ? order.paymentMode : "Recorded"}  |  Paid : ₹ ${order.paidAmount.toStringAsFixed(0)}',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF15803D),
                    ),
                  ),
                ),
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                color: const Color(0xFF2B88C6),
                child: const Row(
                  children: [
                    Expanded(
                      flex: 5,
                      child: Text(
                        'Item',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                        ),
                      ),
                    ),
                    Expanded(
                      flex: 2,
                      child: Text(
                        'Qty.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                        ),
                      ),
                    ),
                    Expanded(
                      flex: 2,
                      child: Text(
                        'Rate',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                        ),
                      ),
                    ),
                    Expanded(
                      flex: 2,
                      child: Text(
                        'Amount',
                        textAlign: TextAlign.right,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              for (final line in order.lineItems) ...[
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 9,
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        flex: 5,
                        child: Text(
                          line.name,
                          style: const TextStyle(
                            fontSize: 11.5,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ),
                      Expanded(
                        flex: 2,
                        child: Text(
                          '${line.qty}',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 11.5,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ),
                      Expanded(
                        flex: 2,
                        child: Text(
                          '₹ ${line.rate}',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 11.5,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ),
                      Expanded(
                        flex: 2,
                        child: Text(
                          '₹ ${line.amount}',
                          textAlign: TextAlign.right,
                          style: const TextStyle(
                            fontSize: 11.5,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const Divider(height: 1, color: Color(0xFFE2E8F0)),
              ],
              if (order.measuredWeights.isNotEmpty) ...[
                const SizedBox(height: 12),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF5F3FF),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: const Color(0xFFC4B5FD)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Measured Weights (${order.totalMeasuredWeightKg.toStringAsFixed(2)} Kg Total)',
                        style: const TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF4C1D95),
                        ),
                      ),
                      const SizedBox(height: 4),
                      for (final w in order.measuredWeights)
                        Text(
                          '• ${w.productNameAndCategory}: ${w.exactWeightKg} Kg${w.notes.isNotEmpty ? " (${w.notes})" : ""}',
                          style: const TextStyle(
                            fontSize: 11,
                            color: AppColors.textPrimary,
                          ),
                        ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 12),
              Align(
                alignment: Alignment.centerRight,
                child: SizedBox(
                  width: 170,
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Sub-total',
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          Text(
                            '₹ ${order.subTotal}',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'GST',
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          Text(
                            '₹ ${order.gstAmount}',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                color: const Color(0xFFBDBDBD),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    const Text(
                      'TOTAL AMOUNT    ',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    Text(
                      '₹ ${order.totalAmount}',
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const Padding(
            padding: EdgeInsets.only(top: 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Disclaimer :',
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                Text(
                  'Processed weights from the Order Processing team are reflected above for final billing.',
                  style: TextStyle(
                    fontSize: 10,
                    color: AppColors.textPrimary,
                    height: 1.25,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );

    if (isMobile) {
      return Column(
        children: [
          rightInvoiceSheet,
          const SizedBox(height: 16),
          leftActionColumn,
        ],
      );
    }

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(flex: 38, child: leftActionColumn),
        const SizedBox(width: 24),
        Expanded(flex: 62, child: rightInvoiceSheet),
      ],
    );
  }
}

/// ---------------------------------------------------------------------------
/// 5. ORDER DETAILS GRID
/// ---------------------------------------------------------------------------
class _OrderDetailsView extends StatelessWidget {
  final SalesDashboardProvider provider;
  final bool isMobile;

  const _OrderDetailsView({
    required this.provider,
    required this.isMobile,
  });

  @override
  Widget build(BuildContext context) {
    final orders = provider.pagedOrders;

    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    for (int i = 0; i < OrderFilterChip.values.length; i++) ...[
                      if (i > 0) const SizedBox(width: 10),
                      _FilterChipButton(
                        label: OrderFilterChip.values[i].label,
                        isSelected:
                            provider.orderFilter == OrderFilterChip.values[i],
                        onTap: () =>
                            provider.setOrderFilter(OrderFilterChip.values[i]),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(width: 12),
            SizedBox(
              width: isMobile ? 150 : 225,
              height: 34,
              child: TextField(
                onChanged: provider.setOrderSearch,
                style: const TextStyle(fontSize: 11.5),
                decoration: InputDecoration(
                  prefixIcon: const Icon(
                    Icons.search_rounded,
                    size: 16,
                    color: Color(0xFF94A3B8),
                  ),
                  hintText: 'Search orders',
                  hintStyle: const TextStyle(
                    fontSize: 11.5,
                    color: Color(0xFF94A3B8),
                  ),
                  contentPadding: const EdgeInsets.symmetric(vertical: 6),
                  filled: true,
                  fillColor: Colors.white,
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(18),
                    borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(18),
                    borderSide: const BorderSide(color: Color(0xFF2B88C6)),
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (orders.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(24),
            decoration: _elevatedCardDecoration(),
            child: const Text(
              'No orders match the current filter.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12.5, color: Color(0xFF64748B)),
            ),
          )
        else
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: orders.length,
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: isMobile ? 1 : 3,
              crossAxisSpacing: 12,
              mainAxisSpacing: 10,
              childAspectRatio: isMobile ? 2.9 : 2.95,
            ),
            itemBuilder: (context, idx) => _BlueAccentOrderCard(
              order: orders[idx],
              onTap: () => provider.openInvoiceForOrder(orders[idx]),
            ),
          ),
        const SizedBox(height: 12),
        _PaginationFooter(
          currentPage: provider.orderPage,
          totalPages: provider.totalOrderPages,
          onSelectPage: provider.setOrderPage,
          onNext: provider.nextOrderPage,
        ),
      ],
    );
  }
}

/// ---------------------------------------------------------------------------
/// SHARED SALES CARDS & PAGINATION
/// ---------------------------------------------------------------------------
BoxDecoration _elevatedCardDecoration() {
  return BoxDecoration(
    color: Colors.white,
    borderRadius: BorderRadius.circular(16),
    border: Border.all(color: const Color(0xFFE2E8F0)),
    boxShadow: [
      BoxShadow(
        color: Colors.black.withValues(alpha: 0.06),
        blurRadius: 8,
        offset: const Offset(0, 3),
      ),
    ],
  );
}

class _BlueAccentOrderCard extends StatelessWidget {
  final SalesOrderRecord order;
  final VoidCallback onTap;

  const _BlueAccentOrderCard({
    required this.order,
    required this.onTap,
  });

  (Color bg, Color fg) _badgeColors(String status) {
    final lower = status.toLowerCase();
    if (lower.contains('processed weight')) {
      return (const Color(0xFFDDD6FE), const Color(0xFF4C1D95));
    }
    if (lower.contains('paid')) {
      return (const Color(0xFFBBF7D0), const Color(0xFF166534));
    }
    if (lower.contains('estimate')) {
      return (const Color(0xFF86EFAC), const Color(0xFF166534));
    }
    if (lower.contains('billing')) {
      return (const Color(0xFFFDE68A), const Color(0xFF92400E));
    }
    return (const Color(0xFF93A5FD), const Color(0xFF1E3A8A));
  }

  @override
  Widget build(BuildContext context) {
    final colors = _badgeColors(order.statusLabel);

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        width: double.infinity,
        decoration: _elevatedCardDecoration(),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: Row(
            children: [
              Container(width: 5, color: const Color(0xFF2B88C6)),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            order.orderCode,
                            style: const TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 9,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: colors.$1,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              order.statusLabel,
                              style: TextStyle(
                                fontSize: 9.5,
                                fontWeight: FontWeight.w600,
                                color: colors.$2,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Customer Name - ${order.contactPerson}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 10.5,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      Text(
                        'Items - ${order.itemsSummary}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 10.5,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      Text(
                        'Order Date - ${order.orderDate}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 10.5,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BlueAccentCustomerCard extends StatelessWidget {
  final SalesCustomerRecord customer;
  final VoidCallback onTap;

  const _BlueAccentCustomerCard({
    required this.customer,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        width: double.infinity,
        decoration: _elevatedCardDecoration(),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: Row(
            children: [
              Container(width: 5, color: const Color(0xFF2B88C6)),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        customer.companyName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        'Contact Person - ${customer.contactPerson}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 10.5,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      Text(
                        'Phone - ${customer.phone}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 10.5,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      Text(
                        'GSTIN - ${customer.gstin}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 10.5,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FilterChipButton extends StatelessWidget {
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const _FilterChipButton({
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        height: 32,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFF2B88C6) : Colors.white,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: const Color(0xFF60A5FA)),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w600,
            color: isSelected ? Colors.white : const Color(0xFF2B88C6),
          ),
        ),
      ),
    );
  }
}

class _PaginationFooter extends StatelessWidget {
  final int currentPage;
  final int totalPages;
  final ValueChanged<int> onSelectPage;
  final VoidCallback onNext;

  const _PaginationFooter({
    required this.currentPage,
    required this.totalPages,
    required this.onSelectPage,
    required this.onNext,
  });

  @override
  Widget build(BuildContext context) {
    final count = totalPages.clamp(1, 2);
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        for (int p = 1; p <= count; p++) ...[
          if (p > 1) const SizedBox(width: 10),
          InkWell(
            onTap: () => onSelectPage(p),
            borderRadius: BorderRadius.circular(14),
            child: Container(
              width: 28,
              height: 28,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
                border: Border.all(
                  color: currentPage == p
                      ? const Color(0xFF2B88C6)
                      : const Color(0xFFCBD5E1),
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.06),
                    blurRadius: 4,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Text(
                '$p',
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight:
                      currentPage == p ? FontWeight.w700 : FontWeight.w500,
                  color: AppColors.textPrimary,
                ),
              ),
            ),
          ),
        ],
        const SizedBox(width: 10),
        InkWell(
          onTap: onNext,
          borderRadius: BorderRadius.circular(14),
          child: Container(
            width: 44,
            height: 28,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFFCBD5E1)),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.06),
                  blurRadius: 4,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: const Icon(
              Icons.arrow_forward_rounded,
              size: 15,
              color: AppColors.textPrimary,
            ),
          ),
        ),
      ],
    );
  }
}