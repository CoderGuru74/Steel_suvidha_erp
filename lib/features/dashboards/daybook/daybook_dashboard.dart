import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/utils/responsive.dart';
import 'models/daybook_models.dart';
import 'providers/daybook_management_provider.dart';

class DaybookManagementDashboard extends DaybookDashboard {
  const DaybookManagementDashboard({
    super.key,
    super.title = 'Daybook Management',
  });
}

class DaybookDashboard extends StatelessWidget {
  final String title;

  const DaybookDashboard({super.key, this.title = 'Daybook Management'});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => DaybookManagementProvider(),
      child: const _DaybookDashboardScaffold(),
    );
  }
}

class _DaybookDashboardScaffold extends StatelessWidget {
  const _DaybookDashboardScaffold();

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<DaybookManagementProvider>();
    final bool isMobile = Responsive.isMobile(context);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final horizontalPad = controller.isSidebarOpen && !isMobile
                ? 20.0
                : (isMobile ? 12.0 : 58.0);
            final availHeight =
                (constraints.maxHeight - 28).clamp(460.0, 1200.0);

            return Stack(
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (controller.isSidebarOpen && !isMobile)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(12, 12, 0, 12),
                        child: _DaybookBlackSidebar(
                          currentPage: controller.currentPage,
                          onSelectPage: (page) {
                            controller.openPage(page);
                            controller.setSidebarOpen(false);
                          },
                          onClose: () => controller.setSidebarOpen(false),
                        ),
                      ),
                    Expanded(
                      child: SingleChildScrollView(
                        padding: EdgeInsets.fromLTRB(
                          horizontalPad,
                          12,
                          isMobile ? 12 : 24,
                          14,
                        ),
                        child: ConstrainedBox(
                          constraints: BoxConstraints(minHeight: availHeight),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              _DaybookTopHeader(
                                showLogo: !controller.isSidebarOpen,
                                onTitleTap: () {
                                  controller.openPage(DaybookSubPage.overview);
                                  controller.loadDaybook();
                                },
                              ),
                              const SizedBox(height: 12),
                              if (controller.currentPage ==
                                  DaybookSubPage.overview)
                                _DaybookOverviewBody(
                                  controller: controller,
                                  isMobile: isMobile,
                                  bodyHeight:
                                      (availHeight - 74).clamp(400.0, 760.0),
                                )
                              else
                                _DaybookDeletionBody(
                                  controller: controller,
                                  isMobile: isMobile,
                                  bodyHeight:
                                      (availHeight - 74).clamp(360.0, 680.0),
                                ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),

                if (!controller.isSidebarOpen)
                  Positioned(
                    top: 12,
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
                        onTap: controller.toggleSidebar,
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

                if (controller.isSidebarOpen && isMobile)
                  Positioned.fill(
                    child: GestureDetector(
                      onTap: () => controller.setSidebarOpen(false),
                      child: Container(
                        color: Colors.black54,
                        alignment: Alignment.centerLeft,
                        padding: const EdgeInsets.all(12),
                        child: GestureDetector(
                          onTap: () {},
                          child: _DaybookBlackSidebar(
                            currentPage: controller.currentPage,
                            onSelectPage: (page) {
                              controller.openPage(page);
                              controller.setSidebarOpen(false);
                            },
                            onClose: () => controller.setSidebarOpen(false),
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

class _DaybookTopHeader extends StatelessWidget {
  final bool showLogo;
  final VoidCallback onTitleTap;

  const _DaybookTopHeader({
    required this.showLogo,
    required this.onTitleTap,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        InkWell(
          onTap: onTitleTap,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Daybook Management',
                style: TextStyle(
                  fontSize: 15.5,
                  fontWeight: FontWeight.w400,
                  color: Color(0xFF6BA3D6),
                  height: 1.15,
                ),
              ),
              const SizedBox(height: 2),
              RichText(
                text: const TextSpan(
                  style: TextStyle(
                    fontSize: 25,
                    color: AppColors.textPrimary,
                    height: 1.15,
                  ),
                  children: [
                    TextSpan(
                      text: 'Welcome back, ',
                      style: TextStyle(fontWeight: FontWeight.w400),
                    ),
                    TextSpan(
                      text: 'Rupesh!',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        if (showLogo)
          Image.asset(
            'assets/images/logo.png',
            height: 46,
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
      ],
    );
  }
}

class _DaybookBlackSidebar extends StatelessWidget {
  final DaybookSubPage currentPage;
  final ValueChanged<DaybookSubPage> onSelectPage;
  final VoidCallback onClose;

  const _DaybookBlackSidebar({
    required this.currentPage,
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
          const SizedBox(height: 24),
          for (final p in DaybookSubPage.values)
            Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: InkWell(
                onTap: () => onSelectPage(p),
                child: Row(
                  children: [
                    Icon(
                      p == DaybookSubPage.overview
                          ? Icons.menu_book_outlined
                          : Icons.delete_sweep_outlined,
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
}

class _DaybookOverviewBody extends StatelessWidget {
  final DaybookManagementProvider controller;
  final bool isMobile;
  final double bodyHeight;

  const _DaybookOverviewBody({
    required this.controller,
    required this.isMobile,
    required this.bodyHeight,
  });

  Future<void> _showExportPreviewDialog(
    BuildContext context, {
    required String title,
    required String content,
    required String formatBadge,
  }) async {
    await controller.copyReportToClipboard(content);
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
                title,
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
              ),
            ),
            Chip(
              label: Text(formatBadge, style: const TextStyle(fontSize: 11)),
            ),
          ],
        ),
        content: SizedBox(
          width: 480,
          child: SingleChildScrollView(
            child: SelectableText(
              content,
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

  Future<void> _openExternalDbDialog(BuildContext context) async {
    final hostCtrl = TextEditingController();
    final dbCtrl = TextEditingController();

    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text(
          'Export to External DB',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: hostCtrl,
              decoration: const InputDecoration(
                labelText: 'Target DB Host / URI',
                hintText: 'db.example.com:5432',
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: dbCtrl,
              decoration: const InputDecoration(
                labelText: 'Database Name',
                hintText: 'daybook_archive',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(ctx);
              final ok = await controller.exportToExternalDatabase(
                targetHost: hostCtrl.text,
                targetDatabase: dbCtrl.text,
              );
              if (!context.mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    ok
                        ? 'Daybook exported to external database.'
                        : (controller.errorMessage ??
                            'External DB export endpoint not configured.'),
                  ),
                ),
              );
            },
            child: const Text('Export'),
          ),
        ],
      ),
    );
  }

  Widget _topKpiCard({
    required String title,
    required String value,
  }) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      decoration: _daybookCardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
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
              fontSize: 19,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
              height: 1.15,
            ),
          ),
        ],
      ),
    );
  }

  Widget _cashKpiCard({
    required String label,
    required String value,
  }) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      decoration: _daybookCardDecoration(),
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
              fontWeight: FontWeight.w600,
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
              fontSize: 19,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
              height: 1.15,
            ),
          ),
        ],
      ),
    );
  }

  Widget _exportActionButton({
    required Widget leading,
    required String label,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        height: 44,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        decoration: _daybookCardDecoration(radius: 14),
        child: Row(
          children: [
            SizedBox(width: 24, child: Center(child: leading)),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final orders = controller.filteredOrders;

    final topRowKpis = Row(
      children: [
        Expanded(
          child: _topKpiCard(
            title: 'Total\nSales',
            value: controller.totalSalesFormatted,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _topKpiCard(
            title: 'Orders\n(in items)',
            value: '${controller.ordersInItems}',
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _topKpiCard(
            title: 'Orders\n(in tonns)',
            value: controller.ordersInTonnsFormatted,
          ),
        ),
      ],
    );

    final lowerLeftExports = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _DateSelectField(
          label: 'Date From',
          value: controller.dateFrom,
          items: controller.availableDates,
          onChanged: controller.setDateFrom,
        ),
        const SizedBox(height: 8),
        _DateSelectField(
          label: 'Date To',
          value: controller.dateTo,
          items: controller.availableDates,
          onChanged: controller.setDateTo,
        ),
        const SizedBox(height: 12),
        _exportActionButton(
          leading: const Icon(
            Icons.print_outlined,
            size: 20,
            color: AppColors.textPrimary,
          ),
          label: 'Print Daybook',
          onTap: () => _showExportPreviewDialog(
            context,
            title: 'Print Daybook (Copied to Clipboard)',
            content: controller.buildPlainTextReport(),
            formatBadge: 'PRINT / TEXT',
          ),
        ),
        const SizedBox(height: 8),
        _exportActionButton(
          leading: const Icon(
            Icons.storage_rounded,
            size: 20,
            color: Color(0xFF2563EB),
          ),
          label: 'Export to External DB',
          onTap: () => _openExternalDbDialog(context),
        ),
        const SizedBox(height: 8),
        _exportActionButton(
          leading: const Icon(
            Icons.picture_as_pdf_rounded,
            size: 20,
            color: Color(0xFFDC2626),
          ),
          label: 'Export in .PDF',
          onTap: () => _showExportPreviewDialog(
            context,
            title: 'Daybook PDF Payload (Copied to Clipboard)',
            content: controller.buildPdfDocumentText(),
            formatBadge: '.PDF',
          ),
        ),
        const SizedBox(height: 8),
        _exportActionButton(
          leading: const Icon(
            Icons.table_chart_rounded,
            size: 20,
            color: Color(0xFF15803D),
          ),
          label: 'Export in .xlsx',
          onTap: () => _showExportPreviewDialog(
            context,
            title: 'Daybook Spreadsheet XML (Copied to Clipboard)',
            content: controller.buildSpreadsheetXml(),
            formatBadge: '.XLSX',
          ),
        ),
      ],
    );

    final lowerMiddleCashAndDelete = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _cashKpiCard(
          label: 'Cash\nReceived',
          value: controller.cashSalesTopFormatted,
        ),
        const SizedBox(height: 10),
        _cashKpiCard(
          label: 'Sales\nReceivable',
          value: controller.cashSalesBottomFormatted,
        ),
        const SizedBox(height: 10),
        InkWell(
          onTap: () => controller.openPage(DaybookSubPage.deletion),
          borderRadius: BorderRadius.circular(14),
          child: Container(
            height: 76,
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(horizontal: 10),
            decoration: BoxDecoration(
              color: const Color(0xFFFDE8E8),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFFFCA5A5)),
            ),
            child: const Text(
              'Daybook\ndeletion',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
                height: 1.25,
              ),
            ),
          ),
        ),
      ],
    );

    final rightOrdersColumn = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          height: 36,
          child: TextField(
            onChanged: controller.setSearchQuery,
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
                borderRadius: BorderRadius.circular(10),
                borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: const BorderSide(color: Color(0xFF2B88C6)),
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        if (controller.isLoading)
          Container(
            padding: const EdgeInsets.all(28),
            decoration: _daybookCardDecoration(),
            child: const Center(child: CircularProgressIndicator()),
          )
        else if (orders.isEmpty)
          Container(
            padding: const EdgeInsets.all(24),
            decoration: _daybookCardDecoration(),
            child: Column(
              children: [
                Text(
                  controller.errorMessage ?? 'No daybook entries in database yet.',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  onPressed: () => controller.loadDaybook(),
                  icon: const Icon(Icons.refresh_rounded, size: 16),
                  label: const Text('Refresh Daybook'),
                ),
              ],
            ),
          )
        else
          for (int i = 0; i < orders.take(3).length; i++) ...[
            if (i > 0) const SizedBox(height: 10),
            _DaybookOrderSummaryCard(order: orders[i]),
          ],
      ],
    );

    if (isMobile) {
      return Column(
        children: [
          topRowKpis,
          const SizedBox(height: 14),
          lowerLeftExports,
          const SizedBox(height: 14),
          lowerMiddleCashAndDelete,
          const SizedBox(height: 14),
          rightOrdersColumn,
        ],
      );
    }

    return SizedBox(
      height: bodyHeight,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 64,
            child: Column(
              children: [
                topRowKpis,
                const SizedBox(height: 12),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(flex: 52, child: lowerLeftExports),
                    const SizedBox(width: 12),
                    Expanded(flex: 48, child: lowerMiddleCashAndDelete),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 22),
          Expanded(
            flex: 36,
            child: rightOrdersColumn,
          ),
        ],
      ),
    );
  }
}

class _DaybookOrderSummaryCard extends StatelessWidget {
  final DaybookOrderEntry order;

  const _DaybookOrderSummaryCard({required this.order});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: _daybookCardDecoration(radius: 14),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(14),
        child: Row(
          children: [
            Container(width: 5, height: 124, color: const Color(0xFF2B88C6)),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 9, 12, 9),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            order.companyName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          order.orderCode,
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFBBF7D0),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            order.statusLabel,
                            style: const TextStyle(
                              fontSize: 9,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFF166534),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              for (final line in order.lines)
                                Text(
                                  '${line.itemLabel}    ${line.qtyLabel}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 10.5,
                                    color: AppColors.textPrimary,
                                    height: 1.35,
                                  ),
                                ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              order.customerName,
                              style: const TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w600,
                                color: AppColors.textPrimary,
                                height: 1.3,
                              ),
                            ),
                            if (order.phone.isNotEmpty)
                              Text(
                                order.phone,
                                style: const TextStyle(
                                  fontSize: 10,
                                  color: AppColors.textPrimary,
                                  height: 1.3,
                                ),
                              ),
                            if (order.referenceCode.isNotEmpty)
                              Text(
                                order.referenceCode,
                                style: const TextStyle(
                                  fontSize: 10,
                                  color: AppColors.textPrimary,
                                  height: 1.3,
                                ),
                              ),
                            Text(
                              order.amountLabel,
                              style: const TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w700,
                                color: AppColors.textPrimary,
                                height: 1.3,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    if (order.timestampLabel.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        order.timestampLabel,
                        style: const TextStyle(
                          fontSize: 9.5,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DaybookDeletionBody extends StatelessWidget {
  final DaybookManagementProvider controller;
  final bool isMobile;
  final double bodyHeight;

  const _DaybookDeletionBody({
    required this.controller,
    required this.isMobile,
    required this.bodyHeight,
  });

  void _openConfirmDialog(BuildContext context, DaybookDangerAction action) {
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
          child: Container(
            width: 390,
            padding: const EdgeInsets.fromLTRB(28, 24, 28, 24),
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
                const SizedBox(height: 16),
                SizedBox(
                  height: 54,
                  child: TextField(
                    controller: passwordCtrl,
                    obscureText: true,
                    style: const TextStyle(fontSize: 12),
                    decoration: InputDecoration(
                      isDense: true,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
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
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    Expanded(
                      child: SizedBox(
                        height: 34,
                        child: ElevatedButton(
                          onPressed: controller.isBusyAction
                              ? null
                              : () async {
                                  final ok = await controller.confirmDangerAction(
                                    action: action,
                                    password: passwordCtrl.text,
                                  );
                                  if (!ctx.mounted || !context.mounted) return;
                                  if (!ok) {
                                    setModalState(() {
                                      errorText = controller.errorMessage ??
                                          'Please enter admin password';
                                    });
                                    return;
                                  }
                                  Navigator.pop(ctx);
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        '${action.buttonLabel} completed in database.',
                                      ),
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
                    const SizedBox(width: 14),
                    Expanded(
                      child: SizedBox(
                        height: 34,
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
    );
  }

  @override
  Widget build(BuildContext context) {
    final deletionCard = Container(
      padding: const EdgeInsets.fromLTRB(22, 20, 22, 26),
      decoration: _daybookCardDecoration(radius: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text(
            'Daybook Deletion',
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 16),
          _DateSelectField(
            label: 'Date From',
            value: controller.deletionDateFrom,
            items: controller.availableDates,
            onChanged: controller.setDeletionDateFrom,
          ),
          const SizedBox(height: 14),
          _DateSelectField(
            label: 'Date To',
            value: controller.deletionDateTo,
            items: controller.availableDates,
            onChanged: controller.setDeletionDateTo,
          ),
        ],
      ),
    );

    final dangerZoneCard = Container(
      padding: const EdgeInsets.fromLTRB(28, 22, 28, 26),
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
                size: 28,
              ),
              SizedBox(width: 10),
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
          const SizedBox(height: 22),
          for (int i = 0; i < DaybookDangerAction.values.length; i++) ...[
            if (i > 0) const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              height: 44,
              child: ElevatedButton(
                onPressed: () =>
                    _openConfirmDialog(context, DaybookDangerAction.values[i]),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFDF3B47),
                  foregroundColor: Colors.white,
                  elevation: 3,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                child: Text(
                  DaybookDangerAction.values[i].buttonLabel,
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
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
          deletionCard,
          const SizedBox(height: 18),
          dangerZoneCard,
        ],
      );
    }

    return SizedBox(
      height: bodyHeight,
      child: Padding(
        padding: const EdgeInsets.only(top: 42, left: 32, right: 32),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(flex: 46, child: deletionCard),
            const SizedBox(width: 48),
            Expanded(flex: 50, child: dangerZoneCard),
          ],
        ),
      ),
    );
  }
}

BoxDecoration _daybookCardDecoration({double radius = 16}) {
  return BoxDecoration(
    color: const Color(0xFFFAFAFA),
    borderRadius: BorderRadius.circular(radius),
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

class _DateSelectField extends StatelessWidget {
  final String label;
  final String? value;
  final List<String> items;
  final ValueChanged<String?> onChanged;

  const _DateSelectField({
    required this.label,
    required this.value,
    required this.items,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final safeValue = items.contains(value) ? value : null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 4),
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
        ),
        Container(
          height: 36,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: const Color(0xFF93C5FD)),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              value: safeValue,
              isExpanded: true,
              hint: Text(
                items.isEmpty ? 'No dates in DB' : 'Select Date',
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
                fontSize: 11.5,
                color: AppColors.textPrimary,
              ),
              items: items
                  .map((d) => DropdownMenuItem(value: d, child: Text(d)))
                  .toList(),
              onChanged: onChanged,
            ),
          ),
        ),
      ],
    );
  }
}