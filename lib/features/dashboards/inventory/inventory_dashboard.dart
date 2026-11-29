import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/network/erp_api_client.dart';
import '../../../core/utils/responsive.dart';
import 'models/inventory_models.dart';
import 'providers/inventory_management_provider.dart';

class InventoryManagementDashboard extends InventoryDashboard {
  const InventoryManagementDashboard({
    super.key,
    super.title = 'Inventory Management',
  });
}

class InventoryDashboard extends StatelessWidget {
  final String title;

  const InventoryDashboard({super.key, this.title = 'Inventory Management'});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => InventoryManagementProvider(),
      child: const _InventoryDashboardScaffold(),
    );
  }
}

class _InventoryDashboardScaffold extends StatefulWidget {
  const _InventoryDashboardScaffold();

  @override
  State<_InventoryDashboardScaffold> createState() =>
      _InventoryDashboardScaffoldState();
}

class _InventoryDashboardScaffoldState
    extends State<_InventoryDashboardScaffold> {
  String _companyName = 'PixelNode';

  Offset? _floatingPos;
  bool _isDragging = false;

  @override
  void initState() {
    super.initState();
    _loadCompanySession();
  }

  Future<void> _loadCompanySession() async {
    String foundCompany = '';

    // 1. Check SharedPreferences first for immediate display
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

    // 2. Fetch live company/store name from backend database
    try {
      final brandingRes = await ErpApiClient.instance.get('/api/admin/branding');
      final branding = brandingRes['branding'];
      if (branding is Map) {
        final backendStore =
            (branding['store_name'] ?? branding['storeName'] ?? '')
                .toString()
                .trim();
        if (backendStore.isNotEmpty && mounted) {
          setState(() => _companyName = backendStore);
          return;
        }
      }
    } catch (_) {}

    if (foundCompany.isEmpty) {
      try {
        final usersRes = await ErpApiClient.instance.get('/api/auth/users');
        final users = usersRes['users'];
        if (users is List && users.isNotEmpty && users.first is Map) {
          final firstUser = Map<String, dynamic>.from(users.first as Map);
          final userStore =
              (firstUser['storeName'] ?? firstUser['store_name'] ?? '')
                  .toString()
                  .trim();
          if (userStore.isNotEmpty && mounted) {
            setState(() => _companyName = userStore);
          }
        }
      } catch (_) {}
    }
  }

  String _mainTitleForPage(InventorySubPage page) {
    switch (page) {
      case InventorySubPage.overview:
      case InventorySubPage.dangerZone:
        return 'Welcome back, $_companyName!';
      case InventorySubPage.createSku:
        return 'Create SKU';
      case InventorySubPage.updatingInventory:
        return 'Updating Inventory';
    }
  }

  bool _isGreeting(InventorySubPage page) {
    return page == InventorySubPage.overview ||
        page == InventorySubPage.dangerZone;
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<InventoryManagementProvider>();
    final bool isMobile = Responsive.isMobile(context);
    final page = provider.currentPage;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final isCompactWidth = constraints.maxWidth < 720;
            final double horizPad = isCompactWidth ? 14.0 : 22.0;
            final double contentWidth =
                (constraints.maxWidth - (horizPad * 2)).clamp(200.0, 2000.0);

            const double handleSize = 48.0;
            final double maxX =
                (constraints.maxWidth - handleSize).clamp(0.0, 2000.0);
            final double maxY =
                (constraints.maxHeight - handleSize - 8).clamp(0.0, 2000.0);

            final currentOffset = Offset(
              (_floatingPos?.dx ?? 0.0).clamp(0.0, maxX),
              (_floatingPos?.dy ?? 14.0).clamp(0.0, maxY),
            );

            return Stack(
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (provider.isSidebarOpen && !isMobile)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(12, 12, 0, 12),
                        child: _InventoryBlackSidebar(
                          currentPage: page,
                          companyName: _companyName,
                          onSelectPage: (p) {
                            provider.openPage(p);
                            provider.setSidebarOpen(false);
                          },
                          onClose: () => provider.setSidebarOpen(false),
                        ),
                      ),
                    Expanded(
                      child: SingleChildScrollView(
                        padding: EdgeInsets.fromLTRB(
                          horizPad,
                          14,
                          horizPad,
                          20,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            _InventoryHeader(
                              companyName: _companyName,
                              mainLabel: _mainTitleForPage(page),
                              isGreeting: _isGreeting(page),
                              showLogo: !provider.isSidebarOpen,
                              compact: isCompactWidth,
                              onTitleTap: () => provider
                                  .openPage(InventorySubPage.overview),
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
                            const SizedBox(height: 16),
                            _buildSubPage(
                              context,
                              provider,
                              isMobile || isCompactWidth,
                              contentWidth,
                            ),
                          ],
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
                          child: _InventoryBlackSidebar(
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

                // Movable Floating Menu Button (Original Design)
                if (!provider.isSidebarOpen)
                  Positioned(
                    left: currentOffset.dx,
                    top: currentOffset.dy,
                    child: GestureDetector(
                      onPanStart: (_) {
                        setState(() => _isDragging = true);
                      },
                      onPanUpdate: (details) {
                        setState(() {
                          final base = _floatingPos ?? currentOffset;
                          _floatingPos = Offset(
                            (base.dx + details.delta.dx).clamp(0.0, maxX),
                            (base.dy + details.delta.dy).clamp(0.0, maxY),
                          );
                        });
                      },
                      onPanEnd: (_) {
                        setState(() => _isDragging = false);
                      },
                      child: Material(
                        color: Colors.black,
                        elevation: _isDragging ? 8 : 3,
                        borderRadius: currentOffset.dx <= 6
                            ? const BorderRadius.only(
                                topRight: Radius.circular(14),
                                bottomRight: Radius.circular(14),
                              )
                            : BorderRadius.circular(14),
                        child: InkWell(
                          borderRadius: currentOffset.dx <= 6
                              ? const BorderRadius.only(
                                  topRight: Radius.circular(14),
                                  bottomRight: Radius.circular(14),
                                )
                              : BorderRadius.circular(14),
                          onTap: provider.toggleSidebar,
                          child: const SizedBox(
                            width: handleSize,
                            height: handleSize,
                            child: Icon(
                              Icons.menu_rounded,
                              color: Colors.white,
                              size: 22,
                            ),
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

  Widget _buildSubPage(
    BuildContext context,
    InventoryManagementProvider provider,
    bool stackedLayout,
    double contentWidth,
  ) {
    switch (provider.currentPage) {
      case InventorySubPage.overview:
        return _InventoryOverviewView(
          provider: provider,
          stackedLayout: stackedLayout,
        );
      case InventorySubPage.createSku:
        return _CreateSkuFormView(
          provider: provider,
          stackedLayout: stackedLayout,
          contentWidth: contentWidth,
        );
      case InventorySubPage.updatingInventory:
        return _UpdatingInventoryFormView(
          provider: provider,
          stackedLayout: stackedLayout,
          contentWidth: contentWidth,
        );
      case InventorySubPage.dangerZone:
        return _SkuDangerZoneView(
          provider: provider,
          stackedLayout: stackedLayout,
          contentWidth: contentWidth,
        );
    }
  }
}

class _InventoryHeader extends StatelessWidget {
  final String companyName;
  final String mainLabel;
  final bool isGreeting;
  final bool showLogo;
  final bool compact;
  final VoidCallback onTitleTap;

  const _InventoryHeader({
    required this.companyName,
    required this.mainLabel,
    required this.isGreeting,
    required this.showLogo,
    required this.compact,
    required this.onTitleTap,
  });

  @override
  Widget build(BuildContext context) {
    final double titleFontSize = compact ? 20.0 : 26.0;
    final double logoHeight = compact ? 36.0 : 48.0;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: InkWell(
            onTap: onTitleTap,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Inventory Management',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: compact ? 14.0 : 16.0,
                    fontWeight: FontWeight.w400,
                    color: const Color(0xFF6BA3D6),
                    height: 1.15,
                  ),
                ),
                const SizedBox(height: 2),
                if (!isGreeting)
                  Text(
                    mainLabel,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: titleFontSize,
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
                      style: TextStyle(
                        fontSize: titleFontSize,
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
        ),
        if (showLogo) ...[
          const SizedBox(width: 10),
          Flexible(
            flex: 0,
            child: Image.asset(
              'assets/images/logo.png',
              height: logoHeight,
              fit: BoxFit.contain,
              errorBuilder: (_, __, ___) => Text(
                companyName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: compact ? 15 : 19,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _InventoryBlackSidebar extends StatelessWidget {
  final InventorySubPage currentPage;
  final String companyName;
  final ValueChanged<InventorySubPage> onSelectPage;
  final VoidCallback onClose;

  const _InventoryBlackSidebar({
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
          for (final p in InventorySubPage.values)
            Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: InkWell(
                onTap: () => onSelectPage(p),
                child: Row(
                  children: [
                    Icon(
                      _iconFor(p),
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

  IconData _iconFor(InventorySubPage p) {
    switch (p) {
      case InventorySubPage.overview:
        return Icons.dashboard_customize_outlined;
      case InventorySubPage.createSku:
        return Icons.add_circle_outline_rounded;
      case InventorySubPage.updatingInventory:
        return Icons.sync_alt_rounded;
      case InventorySubPage.dangerZone:
        return Icons.warning_amber_rounded;
    }
  }
}

class _InventoryOverviewView extends StatelessWidget {
  final InventoryManagementProvider provider;
  final bool stackedLayout;

  const _InventoryOverviewView({
    required this.provider,
    required this.stackedLayout,
  });

  void _showSkuInspectModal(BuildContext context, InventorySkuRecord sku) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          sku.title,
          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(sku.specsSummary, style: const TextStyle(fontSize: 13)),
            const SizedBox(height: 6),
            Text('Stock: ${sku.stockLabel}', style: const TextStyle(fontSize: 13)),
            Text('Brand: ${sku.brand}', style: const TextStyle(fontSize: 13)),
            Text(
              'Unit Price: Rs ${sku.buyingPrice.toStringAsFixed(0)}',
              style: const TextStyle(fontSize: 13),
            ),
            if (sku.storageLocation.isNotEmpty)
              Text(
                'Location: ${sku.storageLocation}',
                style: const TextStyle(fontSize: 13),
              ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              provider.selectSku(sku.id);
              provider.openPage(InventorySubPage.updatingInventory);
            },
            child: const Text('Update Stock'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              provider.selectSku(sku.id);
              provider.openPage(InventorySubPage.dangerZone);
            },
            child: const Text(
              'SKU Actions',
              style: TextStyle(color: Color(0xFFDC2626)),
            ),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF2B88C6),
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  Widget _statCard({
    required String label,
    required String valueText,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: _invCardDecoration(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              valueText,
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

  Widget _actionTileCard({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
        decoration: _invCardDecoration(),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 30, color: AppColors.textPrimary),
            const SizedBox(height: 8),
            Text(
              label,
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final visibleSkus = provider.skus;

    final leftColumn = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: _statCard(
                label: 'Total SKU Count',
                valueText: '${provider.totalSkuCount}',
                onTap: () => provider.openPage(InventorySubPage.createSku),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _statCard(
                label: 'Inventory Current Value',
                valueText: 'Rs ${provider.inventoryCurrentValue}',
                onTap: () =>
                    provider.openPage(InventorySubPage.updatingInventory),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        InkWell(
          onTap: () => provider.openPage(InventorySubPage.updatingInventory),
          borderRadius: BorderRadius.circular(18),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: _invCardDecoration(),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 32,
                  height: 28,
                  decoration: BoxDecoration(
                    color: const Color(0xFFFACC15),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  alignment: Alignment.center,
                  child: const Icon(
                    Icons.priority_high_rounded,
                    size: 19,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(width: 12),
                const Flexible(
                  child: Text(
                    'Low Stock Alerts :',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Text(
                  '${provider.lowStockAlertsCount}',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFFEF4444),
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
              child: _actionTileCard(
                icon: Icons.add_circle_outline_rounded,
                label: 'Create SKU',
                onTap: () => provider.openPage(InventorySubPage.createSku),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _actionTileCard(
                icon: Icons.note_add_outlined,
                label: 'Update Inventory Stock',
                onTap: () =>
                    provider.openPage(InventorySubPage.updatingInventory),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        InkWell(
          onTap: () => provider.openPage(InventorySubPage.dangerZone),
          borderRadius: BorderRadius.circular(18),
          child: Container(
            height: 60,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: const Color(0xFFDFEFFC),
              borderRadius: BorderRadius.circular(18),
            ),
            child: const Text(
              'Manage SKU & Danger Zone',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: Color(0xFF2B88C6),
              ),
            ),
          ),
        ),
      ],
    );

    final rightColumn = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Current Inventory',
              style: TextStyle(
                fontSize: 14.5,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            IconButton(
              onPressed: provider.loadInventory,
              icon: const Icon(Icons.refresh_rounded, size: 20),
              tooltip: 'Refresh inventory',
            ),
          ],
        ),
        const SizedBox(height: 8),
        if (visibleSkus.isEmpty)
          Container(
            padding: const EdgeInsets.all(20),
            decoration: _invCardDecoration(),
            child: const Text(
              'No SKUs in database yet. Tap Create SKU to add your first item.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12.5, color: Color(0xFF64748B)),
            ),
          )
        else
          for (int i = 0; i < visibleSkus.length; i++) ...[
            if (i > 0) const SizedBox(height: 10),
            _CurrentInventorySkuRowCard(
              sku: visibleSkus[i],
              onView: () => _showSkuInspectModal(context, visibleSkus[i]),
            ),
          ],
      ],
    );

    if (stackedLayout) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          leftColumn,
          const SizedBox(height: 18),
          rightColumn,
        ],
      );
    }

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(flex: 52, child: leftColumn),
        const SizedBox(width: 24),
        Expanded(flex: 48, child: rightColumn),
      ],
    );
  }
}

class _CurrentInventorySkuRowCard extends StatelessWidget {
  final InventorySkuRecord sku;
  final VoidCallback onView;

  const _CurrentInventorySkuRowCard({
    required this.sku,
    required this.onView,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: _invCardDecoration(),
      child: Row(
        children: [
          Container(
            width: 72,
            height: 70,
            decoration: BoxDecoration(
              color: const Color(0xFF334155),
              borderRadius: BorderRadius.circular(12),
            ),
            alignment: Alignment.center,
            child: const Icon(
              Icons.view_stream_rounded,
              color: Color(0xFFCBD5E1),
              size: 34,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  sku.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  sku.specsSummary,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    Text(
                      sku.stockLabel,
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: sku.isLowStock
                            ? const Color(0xFFDC2626)
                            : AppColors.textPrimary,
                      ),
                    ),
                    SizedBox(
                      height: 26,
                      width: 72,
                      child: ElevatedButton(
                        onPressed: onView,
                        style: ElevatedButton.styleFrom(
                          padding: EdgeInsets.zero,
                          backgroundColor: const Color(0xFF2B88C6),
                          foregroundColor: Colors.white,
                          elevation: 1,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(7),
                          ),
                        ),
                        child: const Text(
                          'View',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CreateSkuFormView extends StatefulWidget {
  final InventoryManagementProvider provider;
  final bool stackedLayout;
  final double contentWidth;

  const _CreateSkuFormView({
    required this.provider,
    required this.stackedLayout,
    required this.contentWidth,
  });

  @override
  State<_CreateSkuFormView> createState() => _CreateSkuFormViewState();
}

class _CreateSkuFormViewState extends State<_CreateSkuFormView> {
  final _materialTypeCtrl = TextEditingController();
  final _lengthCtrl = TextEditingController();
  final _quantityCtrl = TextEditingController();
  final _weightPrefixCtrl = TextEditingController();
  final _thresholdCtrl = TextEditingController();
  final _supplierCtrl = TextEditingController();
  final _locationCtrl = TextEditingController();
  final _buyingPriceCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();

  String? _selectedBrand;
  String? _selectedSpec;
  String? _selectedGrade;

  @override
  void dispose() {
    _materialTypeCtrl.dispose();
    _lengthCtrl.dispose();
    _quantityCtrl.dispose();
    _weightPrefixCtrl.dispose();
    _thresholdCtrl.dispose();
    _supplierCtrl.dispose();
    _locationCtrl.dispose();
    _buyingPriceCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  Future<void> _onSaveSku() async {
    final ok = await widget.provider.createSku(
      materialType: _materialTypeCtrl.text,
      brand: _selectedBrand ?? 'Tata Tiscon',
      specification: _selectedSpec ?? 'Dia 12',
      grade: _selectedGrade ?? 'FE500D',
      length: _lengthCtrl.text,
      quantityText: _quantityCtrl.text,
      weightPrefix: _weightPrefixCtrl.text,
      lowStockThresholdText: _thresholdCtrl.text,
      supplier: _supplierCtrl.text,
      storageLocation: _locationCtrl.text,
      buyingPriceText: _buyingPriceCtrl.text,
      notes: _notesCtrl.text,
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          ok
              ? 'New SKU saved to database.'
              : (widget.provider.errorMessage ?? 'Failed to save SKU'),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final leftFields = [
      _InvLabeledInput(
        label: 'Material Type',
        controller: _materialTypeCtrl,
        hintText: 'TMT Bar, G.I. Sheet, Binding Wire, Etc.',
      ),
      _InvLabeledDropdown(
        label: 'Brand',
        hintText: 'Choose Brand',
        value: _selectedBrand,
        items: const ['Tata Tiscon', 'JSW Steel', 'SAIL', 'Shyam'],
        onChanged: (v) => setState(() => _selectedBrand = v),
      ),
      _InvLabeledDropdown(
        label: 'Specification',
        hintText: '12mm FE500D TMT Bar',
        value: _selectedSpec,
        items: const ['Dia 12', 'Dia 10', 'Dia 16', 'Dia 8'],
        onChanged: (v) => setState(() => _selectedSpec = v),
      ),
      _InvLabeledDropdown(
        label: 'Grade',
        hintText: 'Choose Grade',
        value: _selectedGrade,
        items: const ['FE500', 'FE500D', 'FE550D'],
        onChanged: (v) => setState(() => _selectedGrade = v),
      ),
      _InvLabeledInput(
        label: 'Length',
        controller: _lengthCtrl,
        hintText: 'e.g. 12m',
      ),
      _InvLabeledInput(
        label: 'Quantity',
        controller: _quantityCtrl,
        hintText: 'Enter Quantity',
        keyboardType: TextInputType.number,
      ),
    ];

    final rightFields = [
      _InvLabeledInput(
        label: 'Weight Pre-fixed',
        controller: _weightPrefixCtrl,
        hintText: 'Auto weight / unit note',
      ),
      _InvLabeledInput(
        label: 'Low Stock Threshold',
        controller: _thresholdCtrl,
        hintText: 'Low Stock Threshold',
        keyboardType: TextInputType.number,
      ),
      _InvLabeledInput(
        label: 'Supplier',
        controller: _supplierCtrl,
        hintText: 'Optional',
      ),
      _InvLabeledInput(
        label: 'Storage Location',
        controller: _locationCtrl,
        hintText: 'Location in warehouse',
      ),
      _InvLabeledInput(
        label: 'Buying Price',
        controller: _buyingPriceCtrl,
        hintText: 'Price per unit',
        keyboardType: TextInputType.number,
      ),
      _InvLabeledInput(
        label: 'Notes',
        controller: _notesCtrl,
        hintText: 'Optional notes',
      ),
    ];

    final double colGap = widget.stackedLayout ? 0 : 28;
    final double buttonWidth = widget.contentWidth.clamp(180.0, 315.0);

    return Column(
      children: [
        if (widget.stackedLayout)
          Column(
            children: [
              for (final f in [...leftFields, ...rightFields]) ...[
                f,
                const SizedBox(height: 10),
              ],
            ],
          )
        else
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  children: [
                    for (int i = 0; i < leftFields.length; i++) ...[
                      if (i > 0) const SizedBox(height: 10),
                      leftFields[i],
                    ],
                  ],
                ),
              ),
              SizedBox(width: colGap),
              Expanded(
                child: Column(
                  children: [
                    for (int i = 0; i < rightFields.length; i++) ...[
                      if (i > 0) const SizedBox(height: 10),
                      rightFields[i],
                    ],
                  ],
                ),
              ),
            ],
          ),
        const SizedBox(height: 18),
        SizedBox(
          width: buttonWidth,
          height: 42,
          child: ElevatedButton(
            onPressed: widget.provider.isLoading ? null : _onSaveSku,
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF2B88C6),
              foregroundColor: Colors.white,
              elevation: 3,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            child: const Text(
              'Save & Create SKU',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
            ),
          ),
        ),
      ],
    );
  }
}

class _UpdatingInventoryFormView extends StatefulWidget {
  final InventoryManagementProvider provider;
  final bool stackedLayout;
  final double contentWidth;

  const _UpdatingInventoryFormView({
    required this.provider,
    required this.stackedLayout,
    required this.contentWidth,
  });

  @override
  State<_UpdatingInventoryFormView> createState() =>
      _UpdatingInventoryFormViewState();
}

class _UpdatingInventoryFormViewState
    extends State<_UpdatingInventoryFormView> {
  final _quantityCtrl = TextEditingController();
  final _supplierCtrl = TextEditingController();
  final _locationCtrl = TextEditingController();
  final _buyingPriceCtrl = TextEditingController();

  String? _adjustmentForm;
  String? _unit;

  @override
  void dispose() {
    _quantityCtrl.dispose();
    _supplierCtrl.dispose();
    _locationCtrl.dispose();
    _buyingPriceCtrl.dispose();
    super.dispose();
  }

  Future<void> _onUpdateStock() async {
    final ok = await widget.provider.updateInventoryStock(
      skuId: widget.provider.selectedSkuId,
      adjustmentForm: _adjustmentForm ?? 'Restock/manual correction',
      unit: _unit ?? 'Rolls',
      quantityText: _quantityCtrl.text,
      supplier: _supplierCtrl.text,
      storageLocation: _locationCtrl.text,
      buyingPriceText: _buyingPriceCtrl.text,
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          ok
              ? 'Inventory stock updated in database.'
              : (widget.provider.errorMessage ?? 'Failed to update stock'),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final skuItems = widget.provider.skus;
    final currentSelected =
        skuItems.any((s) => s.id == widget.provider.selectedSkuId)
            ? widget.provider.selectedSkuId
            : null;

    final selectSkuDropdown = _InvLabeledDropdown(
      label: 'Select SKU',
      hintText: skuItems.isEmpty ? 'No SKUs found' : 'Choose SKU',
      value: currentSelected,
      items: skuItems.map((s) => s.id).toList(),
      itemLabelBuilder: (id) {
        final match = skuItems.firstWhere((s) => s.id == id);
        return '${match.brand} — ${match.title} (${match.quantity})';
      },
      onChanged: widget.provider.selectSku,
    );

    final leftAdjFields = [
      _InvLabeledDropdown(
        label: 'Adjustment Form',
        hintText: 'Restock/manual correction',
        value: _adjustmentForm,
        items: const [
          'Restock/manual correction',
          'Damage/write-off',
          'Return to supplier',
        ],
        onChanged: (v) => setState(() => _adjustmentForm = v),
      ),
      _InvLabeledDropdown(
        label: 'Choose Unit',
        hintText: 'Unit',
        value: _unit,
        items: const ['Rolls', 'Bundles', 'Kg', 'Tonnes', 'MT'],
        onChanged: (v) => setState(() => _unit = v),
      ),
      _InvLabeledInput(
        label: 'Quantity',
        controller: _quantityCtrl,
        hintText: 'Enter Quantity',
        keyboardType: TextInputType.number,
      ),
    ];

    final rightAdjFields = [
      _InvLabeledInput(
        label: 'Supplier',
        controller: _supplierCtrl,
        hintText: 'Optional',
      ),
      _InvLabeledInput(
        label: 'Storage Location',
        controller: _locationCtrl,
        hintText: 'Location in warehouse',
      ),
      _InvLabeledInput(
        label: 'Buying Price',
        controller: _buyingPriceCtrl,
        hintText: 'Buying Price',
        keyboardType: TextInputType.number,
      ),
    ];

    final double buttonWidth = widget.contentWidth.clamp(180.0, 315.0);

    return Column(
      children: [
        if (widget.stackedLayout) ...[
          selectSkuDropdown,
          const SizedBox(height: 12),
          for (final f in [...leftAdjFields, ...rightAdjFields]) ...[
            f,
            const SizedBox(height: 10),
          ],
        ] else ...[
          Row(
            children: [
              Expanded(child: selectSkuDropdown),
              const SizedBox(width: 28),
              const Expanded(child: SizedBox.shrink()),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  children: [
                    for (int i = 0; i < leftAdjFields.length; i++) ...[
                      if (i > 0) const SizedBox(height: 10),
                      leftAdjFields[i],
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 28),
              Expanded(
                child: Column(
                  children: [
                    for (int i = 0; i < rightAdjFields.length; i++) ...[
                      if (i > 0) const SizedBox(height: 10),
                      rightAdjFields[i],
                    ],
                  ],
                ),
              ),
            ],
          ),
        ],
        const SizedBox(height: 18),
        SizedBox(
          width: buttonWidth,
          height: 42,
          child: ElevatedButton(
            onPressed: widget.provider.isLoading ? null : _onUpdateStock,
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF2B88C6),
              foregroundColor: Colors.white,
              elevation: 3,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            child: const Text(
              'Update Stock',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
            ),
          ),
        ),
      ],
    );
  }
}

class _SkuDangerZoneView extends StatelessWidget {
  final InventoryManagementProvider provider;
  final bool stackedLayout;
  final double contentWidth;

  const _SkuDangerZoneView({
    required this.provider,
    required this.stackedLayout,
    required this.contentWidth,
  });

  void _openConfirmDialog(BuildContext context, DangerActionType action) {
    final passwordCtrl = TextEditingController();
    String? errorText;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Dialog(
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 390),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 22, 24, 22),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.black, width: 2.5),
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
                  const SizedBox(height: 14),
                  const Text(
                    'Are you Sure want to do this ?',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: Colors.black,
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'This will permanently wipe chosen data !\nEnter admin password to confirm',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w500,
                      color: AppColors.textPrimary,
                      height: 1.35,
                    ),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: passwordCtrl,
                    obscureText: true,
                    style: const TextStyle(fontSize: 12),
                    decoration: InputDecoration(
                      isDense: true,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      hintText: 'Enter Password :',
                      hintStyle: const TextStyle(
                        fontSize: 11.5,
                        color: Color(0xFF94A3B8),
                      ),
                      errorText: errorText,
                      filled: true,
                      fillColor: Colors.white,
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: const BorderSide(color: Color(0xFF93C5FD)),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: const BorderSide(color: Color(0xFF2B88C6)),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: SizedBox(
                          height: 36,
                          child: ElevatedButton(
                            onPressed: () async {
                              if (passwordCtrl.text.trim().isEmpty) {
                                setModalState(() {
                                  errorText = 'Please enter admin password';
                                });
                                return;
                              }
                              final ok = await provider.confirmDangerAction(
                                actionType: action,
                                password: passwordCtrl.text,
                              );
                              if (!ctx.mounted) return;
                              if (!ok) {
                                setModalState(() {
                                  errorText =
                                      provider.errorMessage ?? 'Action failed';
                                });
                                return;
                              }
                              Navigator.pop(ctx);
                              if (!context.mounted) return;
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content:
                                      Text('${action.buttonLabel} completed.'),
                                ),
                              );
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFFDF3B47),
                              foregroundColor: Colors.white,
                              elevation: 2,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(6),
                              ),
                            ),
                            child: const Text(
                              'Yes',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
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
                                borderRadius: BorderRadius.circular(6),
                              ),
                            ),
                            child: const Text(
                              'No',
                              style: TextStyle(
                                fontSize: 12,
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
    final skuItems = provider.skus;
    final currentSelected =
        skuItems.any((s) => s.id == provider.selectedSkuId)
            ? provider.selectedSkuId
            : null;

    final leftSelect = _InvLabeledDropdown(
      label: 'Select SKU',
      hintText: skuItems.isEmpty ? 'No SKUs found' : 'Choose SKU',
      value: currentSelected,
      items: skuItems.map((s) => s.id).toList(),
      itemLabelBuilder: (id) {
        final match = skuItems.firstWhere((s) => s.id == id);
        return '${match.brand} — ${match.title}';
      },
      onChanged: provider.selectSku,
    );

    final dangerZoneCard = Container(
      width: stackedLayout
          ? double.infinity
          : (contentWidth * 0.45).clamp(260.0, 380.0),
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 22),
      decoration: BoxDecoration(
        color: const Color(0xFFFDE8E8),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFDC2626), width: 1.5),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.warning_rounded,
                color: Color(0xFFFACC15),
                size: 26,
              ),
              SizedBox(width: 8),
              Text(
                'DANGER ZONE',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          for (int i = 0; i < DangerActionType.values.length; i++) ...[
            if (i > 0) const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              height: 40,
              child: ElevatedButton(
                onPressed: () =>
                    _openConfirmDialog(context, DangerActionType.values[i]),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFDF3B47),
                  foregroundColor: Colors.white,
                  elevation: 3,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                child: Text(
                  DangerActionType.values[i].buttonLabel,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    height: 1.15,
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );

    if (stackedLayout) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          leftSelect,
          const SizedBox(height: 20),
          dangerZoneCard,
        ],
      );
    }

    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(flex: 44, child: leftSelect),
          const SizedBox(width: 28),
          Expanded(
            flex: 56,
            child: Align(
              alignment: Alignment.topCenter,
              child: dangerZoneCard,
            ),
          ),
        ],
      ),
    );
  }
}

BoxDecoration _invCardDecoration() {
  return BoxDecoration(
    color: const Color(0xFFFAFAFA),
    borderRadius: BorderRadius.circular(18),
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

class _InvLabeledInput extends StatelessWidget {
  final String label;
  final TextEditingController controller;
  final String hintText;
  final TextInputType? keyboardType;

  const _InvLabeledInput({
    required this.label,
    required this.controller,
    required this.hintText,
    this.keyboardType,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 8, bottom: 3),
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
        ),
        TextField(
          controller: controller,
          keyboardType: keyboardType,
          style: const TextStyle(fontSize: 12),
          decoration: InputDecoration(
            isDense: true,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 9,
            ),
            hintText: hintText,
            hintStyle: const TextStyle(
              fontSize: 11.5,
              color: Color(0xFF94A3B8),
            ),
            filled: true,
            fillColor: Colors.white,
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: const BorderSide(color: Color(0xFF93C5FD)),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: const BorderSide(color: Color(0xFF2B88C6)),
            ),
          ),
        ),
      ],
    );
  }
}

class _InvLabeledDropdown extends StatelessWidget {
  final String label;
  final String hintText;
  final String? value;
  final List<String> items;
  final String Function(String)? itemLabelBuilder;
  final ValueChanged<String?> onChanged;

  const _InvLabeledDropdown({
    required this.label,
    required this.hintText,
    required this.value,
    required this.items,
    this.itemLabelBuilder,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 8, bottom: 3),
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
        ),
        Container(
          constraints: const BoxConstraints(minHeight: 36),
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: const Color(0xFF93C5FD)),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              value: value,
              isExpanded: true,
              hint: Text(
                hintText,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 11.5,
                  color: Color(0xFF94A3B8),
                ),
              ),
              icon: const Icon(
                Icons.arrow_drop_down,
                size: 18,
                color: Colors.black87,
              ),
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.textPrimary,
              ),
              items: items
                  .map(
                    (e) => DropdownMenuItem<String>(
                      value: e,
                      child: Text(
                        itemLabelBuilder != null ? itemLabelBuilder!(e) : e,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  )
                  .toList(),
              onChanged: onChanged,
            ),
          ),
        ),
      ],
    );
  }
}