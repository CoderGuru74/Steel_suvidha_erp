import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/utils/responsive.dart';
import 'models/processing_models.dart';
import 'providers/processing_dashboard_provider.dart';

class OrderProcessingTeamDashboard extends ProcessingDashboard {
  const OrderProcessingTeamDashboard({
    super.key,
    super.title = 'Order Processing Team',
  });
}

class OrderProcessingDashboard extends ProcessingDashboard {
  const OrderProcessingDashboard({
    super.key,
    super.title = 'Order Processing',
  });
}

class ProcessingDashboard extends StatelessWidget {
  final String title;

  const ProcessingDashboard({super.key, this.title = 'Order Processing'});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => ProcessingDashboardProvider(),
      child: const _ProcessingDashboardScaffold(),
    );
  }
}

class _ProcessingDashboardScaffold extends StatefulWidget {
  const _ProcessingDashboardScaffold();

  @override
  State<_ProcessingDashboardScaffold> createState() =>
      _ProcessingDashboardScaffoldState();
}

class _ProcessingDashboardScaffoldState
    extends State<_ProcessingDashboardScaffold> {
  static const double _buttonSize = 48.0;

  double _nx = 0.0;
  double _ny = 0.03;
  bool _hasCustomPosition = false;
  bool _isDragging = false;

  Offset _resolveOffset(Size size) {
    final maxX = (size.width - _buttonSize).clamp(0.0, double.infinity);
    final maxY = (size.height - _buttonSize).clamp(0.0, double.infinity);
    if (!_hasCustomPosition) {
      return const Offset(0.0, 16.0);
    }
    return Offset(
      (_nx * maxX).clamp(0.0, maxX),
      (_ny * maxY).clamp(0.0, maxY),
    );
  }

  void _updatePositionFromDelta(Offset delta, Size size) {
    final maxX = (size.width - _buttonSize).clamp(0.0, double.infinity);
    final maxY = (size.height - _buttonSize).clamp(0.0, double.infinity);
    final current = _resolveOffset(size);
    final nextX = (current.dx + delta.dx).clamp(0.0, maxX);
    final nextY = (current.dy + delta.dy).clamp(0.0, maxY);

    setState(() {
      _hasCustomPosition = true;
      _nx = maxX == 0 ? 0.0 : nextX / maxX;
      _ny = maxY == 0 ? 0.0 : nextY / maxY;
    });
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ProcessingDashboardProvider>();
    final bool isMobile = Responsive.isMobile(context);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final horizontalPad = provider.isSidebarOpen && !isMobile
                ? 22.0
                : (isMobile ? 14.0 : 62.0);
            final viewportSize =
                Size(constraints.maxWidth, constraints.maxHeight);
            final fabOffset = _resolveOffset(viewportSize);
            final minScrollHeight =
                (constraints.maxHeight - 36).clamp(0.0, double.infinity);

            return Stack(
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (provider.isSidebarOpen && !isMobile)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(12, 12, 0, 12),
                        child: _ProcessingBlackSidebar(
                          onSelectOrders: () {
                            provider.backToOrdersList();
                            provider.loadOrders();
                            provider.setSidebarOpen(false);
                          },
                          onClose: () => provider.setSidebarOpen(false),
                        ),
                      ),
                    Expanded(
                      child: SingleChildScrollView(
                        padding: EdgeInsets.fromLTRB(
                          horizontalPad,
                          16,
                          isMobile ? 14 : 28,
                          20,
                        ),
                        child: ConstrainedBox(
                          constraints: BoxConstraints(
                            minHeight: minScrollHeight,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  _ProcessingHeaderBar(
                                    showLogo: !provider.isSidebarOpen,
                                    isDetailView: provider.isDetailView,
                                    onBackTap: provider.backToOrdersList,
                                    onTitleTap: () {
                                      provider.backToOrdersList();
                                      provider.loadOrders();
                                    },
                                  ),
                                  const SizedBox(height: 16),
                                  if (provider.isDetailView &&
                                      provider.activeOrder != null)
                                    _OrderWeightDetailsView(
                                      key: ValueKey(provider.activeOrder!.id),
                                      order: provider.activeOrder!,
                                      provider: provider,
                                      isMobile: isMobile,
                                      viewportHeight: constraints.maxHeight,
                                    )
                                  else
                                    _OrdersQueueGridView(
                                      provider: provider,
                                      isMobile: isMobile,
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

                // Movable Floating Hamburger Button
                if (!provider.isSidebarOpen)
                  Positioned(
                    left: fabOffset.dx,
                    top: fabOffset.dy,
                    child: GestureDetector(
                      onPanStart: (_) => setState(() => _isDragging = true),
                      onPanUpdate: (details) =>
                          _updatePositionFromDelta(details.delta, viewportSize),
                      onPanEnd: (_) => setState(() => _isDragging = false),
                      onPanCancel: () => setState(() => _isDragging = false),
                      child: Material(
                        color: Colors.black,
                        elevation: _isDragging ? 8 : 4,
                        borderRadius: BorderRadius.circular(14),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(14),
                          onTap: provider.toggleSidebar,
                          child: const SizedBox(
                            width: _buttonSize,
                            height: _buttonSize,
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
                          child: _ProcessingBlackSidebar(
                            onSelectOrders: () {
                              provider.backToOrdersList();
                              provider.loadOrders();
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
}

class _ProcessingHeaderBar extends StatelessWidget {
  final bool showLogo;
  final bool isDetailView;
  final VoidCallback onBackTap;
  final VoidCallback onTitleTap;

  const _ProcessingHeaderBar({
    required this.showLogo,
    required this.isDetailView,
    required this.onBackTap,
    required this.onTitleTap,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Flexible(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              if (isDetailView) ...[
                IconButton(
                  onPressed: onBackTap,
                  tooltip: 'Back to Orders',
                  icon: const Icon(
                    Icons.arrow_back_rounded,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(width: 4),
              ],
              Flexible(
                child: InkWell(
                  onTap: onTitleTap,
                  child: const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Order Processing Team',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w400,
                          color: Color(0xFF6BA3D6),
                          height: 1.15,
                        ),
                      ),
                      SizedBox(height: 2),
                      Text(
                        'Orders',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 26,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                          height: 1.15,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        if (showLogo)
          Padding(
            padding: const EdgeInsets.only(left: 8),
            child: Image.asset(
              'assets/images/logo.png',
              height: 48,
              fit: BoxFit.contain,
              errorBuilder: (_, __, ___) => const Text(
                'Steel suvidha',
                style: TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _ProcessingBlackSidebar extends StatelessWidget {
  final VoidCallback onSelectOrders;
  final VoidCallback onClose;

  const _ProcessingBlackSidebar({
    required this.onSelectOrders,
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
                child: Image.asset(
                  'assets/images/logo.png',
                  height: 36,
                  fit: BoxFit.contain,
                  errorBuilder: (_, __, ___) => const Text(
                    'Steel suvidha',
                    style: TextStyle(
                      color: Colors.white,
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
          InkWell(
            onTap: onSelectOrders,
            child: const Row(
              children: [
                Icon(Icons.inventory_rounded, color: Color(0xFF60A5FA), size: 18),
                SizedBox(width: 12),
                Text(
                  'Orders Queue',
                  style: TextStyle(
                    color: Color(0xFF60A5FA),
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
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
}

/// ---------------------------------------------------------------------------
/// 1. ORDERS QUEUE VIEW
/// ---------------------------------------------------------------------------
class _OrdersQueueGridView extends StatelessWidget {
  final ProcessingDashboardProvider provider;
  final bool isMobile;

  const _OrdersQueueGridView({
    required this.provider,
    required this.isMobile,
  });

  @override
  Widget build(BuildContext context) {
    final orders = provider.pagedOrders;
    final screenWidth = MediaQuery.sizeOf(context).width;
    final isCompactGrid = isMobile || screenWidth < 960;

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
                    for (int i = 0; i < ProcessingOrderStatus.values.length; i++) ...[
                      if (i > 0) const SizedBox(width: 10),
                      _ProcessingFilterChip(
                        label: ProcessingOrderStatus.values[i].label,
                        isSelected:
                            provider.selectedFilter == ProcessingOrderStatus.values[i],
                        onTap: () =>
                            provider.setFilter(ProcessingOrderStatus.values[i]),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(width: 14),
            SizedBox(
              width: isMobile ? 150 : 275,
              height: 36,
              child: TextField(
                onChanged: provider.setSearchQuery,
                style: const TextStyle(fontSize: 12),
                decoration: InputDecoration(
                  prefixIcon: const Icon(
                    Icons.search_rounded,
                    size: 17,
                    color: Color(0xFF94A3B8),
                  ),
                  hintText: 'Search orders',
                  hintStyle: const TextStyle(
                    fontSize: 12,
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
                    borderSide: const BorderSide(color: Color(0xFF3B82F6)),
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 18),
        if (provider.isLoading)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(36),
            decoration: _processingCardDecoration(),
            child: const Center(
              child: CircularProgressIndicator(),
            ),
          )
        else if (orders.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(32),
            decoration: _processingCardDecoration(),
            child: Column(
              children: [
                Text(
                  provider.errorMessage ??
                      'No orders in processing queue yet. Create an order in the Sales Panel to see it here.',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 13,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: () => provider.loadOrders(),
                  icon: const Icon(Icons.refresh_rounded, size: 16),
                  label: const Text('Refresh Queue'),
                ),
              ],
            ),
          )
        else
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: orders.length,
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: isMobile ? 1 : (isCompactGrid ? 2 : 3),
              crossAxisSpacing: 16,
              mainAxisSpacing: 16,
              mainAxisExtent: isMobile ? 172 : 168,
            ),
            itemBuilder: (context, idx) => _ProcessingOrderCard(
              order: orders[idx],
              onViewDetails: () => provider.openOrderDetails(orders[idx].id),
            ),
          ),
        const SizedBox(height: 18),
        _ProcessingPaginationBar(
          currentPage: provider.currentPage,
          totalPages: provider.totalPages,
          onSelectPage: provider.setPage,
          onNext: provider.nextPage,
        ),
      ],
    );
  }
}

class _ProcessingOrderCard extends StatelessWidget {
  final ProcessingOrderItem order;
  final VoidCallback onViewDetails;

  const _ProcessingOrderCard({
    required this.order,
    required this.onViewDetails,
  });

  (Color bg, Color fg) _badgeColors(String status) {
    if (status.toLowerCase() == 'pending') {
      return (const Color(0xFFFCA5A5), const Color(0xFF991B1B));
    }
    return (const Color(0xFFBEF264), const Color(0xFF365314));
  }

  @override
  Widget build(BuildContext context) {
    final badge = _badgeColors(order.status);

    return Container(
      decoration: _processingCardDecoration(),
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  order.orderCode,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                    height: 1.2,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 2.5,
                    ),
                    decoration: BoxDecoration(
                      color: badge.$1,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      order.status,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                        color: badge.$2,
                        height: 1.15,
                      ),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    order.timeAgo,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 9.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                      height: 1.15,
                    ),
                  ),
                ],
              ),
            ],
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                order.customerName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.textPrimary,
                  height: 1.25,
                ),
              ),
              Text(
                order.companyName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.textPrimary,
                  height: 1.25,
                ),
              ),
              Text(
                order.itemsSummary,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.textPrimary,
                  height: 1.25,
                ),
              ),
            ],
          ),
          SizedBox(
            width: double.infinity,
            height: 34,
            child: ElevatedButton(
              onPressed: onViewDetails,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF3B82F6),
                foregroundColor: Colors.white,
                elevation: 2,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              child: const Text(
                'View Details',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// ---------------------------------------------------------------------------
/// 2. ORDER DETAILS & MEASURED WEIGHTS VIEW
/// ---------------------------------------------------------------------------
class _OrderWeightDetailsView extends StatefulWidget {
  final ProcessingOrderItem order;
  final ProcessingDashboardProvider provider;
  final bool isMobile;
  final double viewportHeight;

  const _OrderWeightDetailsView({
    super.key,
    required this.order,
    required this.provider,
    required this.isMobile,
    required this.viewportHeight,
  });

  @override
  State<_OrderWeightDetailsView> createState() =>
      _OrderWeightDetailsViewState();
}

class _OrderWeightDetailsViewState extends State<_OrderWeightDetailsView> {
  late final List<TextEditingController> _weightControllers;
  late final List<TextEditingController> _notesControllers;

  @override
  void initState() {
    super.initState();
    _weightControllers = widget.order.weightLines
        .map((line) => TextEditingController(text: line.exactWeightKg))
        .toList();
    _notesControllers = widget.order.weightLines
        .map((line) => TextEditingController(text: line.notes))
        .toList();
  }

  @override
  void dispose() {
    for (final c in _weightControllers) {
      c.dispose();
    }
    for (final c in _notesControllers) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _onSubmitWeights() async {
    final ok = await widget.provider.submitMeasuredWeights(
      orderId: widget.order.id,
      orderCode: widget.order.orderCode,
      weights: _weightControllers.map((c) => c.text).toList(),
      notes: _notesControllers.map((c) => c.text).toList(),
      sourceLines: widget.order.weightLines,
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          ok
              ? 'Processed Weight submitted & sent to Sales Team for ${widget.order.orderCode}.'
              : (widget.provider.errorMessage ??
                  'Failed to save measured weights.'),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tableMinHeight = (widget.viewportHeight - 235).clamp(280.0, 440.0);

    return Column(
      children: [
        Align(
          alignment: Alignment.centerRight,
          child: Container(
            width: widget.isMobile ? double.infinity : 470,
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            decoration: _processingCardDecoration(),
            child: Row(
              children: [
                Expanded(
                  flex: 45,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Order',
                        style: TextStyle(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                          height: 1.15,
                        ),
                      ),
                      Text(
                        widget.order.orderCode.replaceFirst('Order ', ''),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                          height: 1.15,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFDBEAFE),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          widget.order.status,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF1D4ED8),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  width: 1,
                  height: 58,
                  color: const Color(0xFFCBD5E1),
                ),
                const SizedBox(width: 18),
                Expanded(
                  flex: 55,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.order.customerName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        widget.order.companyName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        widget.order.itemsSummary,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        Container(
          width: double.infinity,
          constraints: BoxConstraints(minHeight: tableMinHeight),
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 20),
          decoration: _processingCardDecoration(),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Padding(
                padding: EdgeInsets.only(bottom: 14),
                child: Row(
                  children: [
                    Expanded(
                      flex: 34,
                      child: Text(
                        'Product name and category',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                    Expanded(
                      flex: 18,
                      child: Text(
                        'Estimated',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                    Expanded(
                      flex: 22,
                      child: Text(
                        'Exact Weight',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                    Expanded(
                      flex: 26,
                      child: Text(
                        'Notes',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              for (int i = 0; i < widget.order.weightLines.length; i++)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Row(
                    children: [
                      Expanded(
                        flex: 34,
                        child: Text(
                          widget.order.weightLines[i].productNameAndCategory,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ),
                      Expanded(
                        flex: 18,
                        child: Text(
                          widget.order.weightLines[i].estimatedLabel,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ),
                      Expanded(
                        flex: 22,
                        child: Center(
                          child: SizedBox(
                            width: 145,
                            height: 28,
                            child: TextField(
                              controller: _weightControllers[i],
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                decimal: true,
                              ),
                              style: const TextStyle(fontSize: 11.5),
                              decoration: InputDecoration(
                                isDense: true,
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 6,
                                ),
                                suffixText: 'Kg',
                                suffixStyle: const TextStyle(
                                  fontSize: 11,
                                  color: AppColors.textPrimary,
                                ),
                                filled: true,
                                fillColor: Colors.white,
                                enabledBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(8),
                                  borderSide: const BorderSide(
                                    color: AppColors.textPrimary,
                                    width: 1,
                                  ),
                                ),
                                focusedBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(8),
                                  borderSide: const BorderSide(
                                    color: Color(0xFF3B82F6),
                                    width: 1.5,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                      Expanded(
                        flex: 26,
                        child: Center(
                          child: SizedBox(
                            width: 165,
                            height: 28,
                            child: TextField(
                              controller: _notesControllers[i],
                              style: const TextStyle(fontSize: 11.5),
                              decoration: InputDecoration(
                                isDense: true,
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 6,
                                ),
                                filled: true,
                                fillColor: Colors.white,
                                enabledBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(8),
                                  borderSide: const BorderSide(
                                    color: AppColors.textPrimary,
                                    width: 1,
                                  ),
                                ),
                                focusedBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(8),
                                  borderSide: const BorderSide(
                                    color: Color(0xFF3B82F6),
                                    width: 1.5,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        SizedBox(
          width: 245,
          height: 38,
          child: ElevatedButton(
            onPressed:
                widget.provider.isSubmittingWeights ? null : _onSubmitWeights,
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF3B82F6),
              foregroundColor: Colors.white,
              elevation: 3,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            child: widget.provider.isSubmittingWeights
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Text(
                    'Submit Measured Weights',
                    style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
                  ),
          ),
        ),
      ],
    );
  }
}

/// ---------------------------------------------------------------------------
/// SHARED PROCESSING WIDGETS
/// ---------------------------------------------------------------------------
BoxDecoration _processingCardDecoration() {
  return BoxDecoration(
    color: const Color(0xFFFAFAFA),
    borderRadius: BorderRadius.circular(18),
    border: Border.all(color: const Color(0xFFE2E8F0)),
    boxShadow: [
      BoxShadow(
        color: Colors.black.withOpacity(0.06),
        blurRadius: 8,
        offset: const Offset(0, 3),
      ),
    ],
  );
}

class _ProcessingFilterChip extends StatelessWidget {
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const _ProcessingFilterChip({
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

class _ProcessingPaginationBar extends StatelessWidget {
  final int currentPage;
  final int totalPages;
  final ValueChanged<int> onSelectPage;
  final VoidCallback onNext;

  const _ProcessingPaginationBar({
    required this.currentPage,
    required this.totalPages,
    required this.onSelectPage,
    required this.onNext,
  });

  @override
  Widget build(BuildContext context) {
    final pagesCount = totalPages.clamp(1, 2);
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        for (int p = 1; p <= pagesCount; p++) ...[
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
                      ? const Color(0xFF3B82F6)
                      : const Color(0xFFCBD5E1),
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.06),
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
                  color: Colors.black.withOpacity(0.06),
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