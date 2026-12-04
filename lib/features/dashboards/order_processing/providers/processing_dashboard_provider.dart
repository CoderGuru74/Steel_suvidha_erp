import 'package:flutter/foundation.dart';
import '../../../../core/network/erp_api_client.dart';
import '../models/processing_models.dart';

class ProcessingDashboardProvider extends ChangeNotifier {
  ProcessingOrderStatus _selectedFilter = ProcessingOrderStatus.all;
  String _searchQuery = '';
  int _currentPage = 1;
  bool _isSidebarOpen = false;
  bool _isLoading = false;
  bool _isSubmittingWeights = false;
  String? _errorMessage;
  String? _activeDetailOrderId;

  List<ProcessingOrderItem> _orders = const [];

  ProcessingDashboardProvider() {
    loadOrders();
  }

  ProcessingOrderStatus get selectedFilter => _selectedFilter;
  String get searchQuery => _searchQuery;
  int get currentPage => _currentPage;
  bool get isSidebarOpen => _isSidebarOpen;
  bool get isLoading => _isLoading;
  bool get isSubmittingWeights => _isSubmittingWeights;
  String? get errorMessage => _errorMessage;
  bool get isDetailView => _activeDetailOrderId != null;

  ProcessingOrderItem? get activeOrder {
    if (_activeDetailOrderId == null) return null;
    for (final order in _orders) {
      if (order.id == _activeDetailOrderId) return order;
    }
    return null;
  }

  List<ProcessingOrderItem> get _filteredOrders {
    final q = _searchQuery.trim().toLowerCase();
    return _orders.where((item) {
      final matchesStatus = switch (_selectedFilter) {
        ProcessingOrderStatus.all => true,
        ProcessingOrderStatus.pending =>
          item.status.toLowerCase() == 'pending',
        ProcessingOrderStatus.inProgress =>
          item.status.toLowerCase() != 'pending',
      };
      final matchesQuery = q.isEmpty ||
          item.orderCode.toLowerCase().contains(q) ||
          item.customerName.toLowerCase().contains(q) ||
          item.companyName.toLowerCase().contains(q) ||
          item.itemsSummary.toLowerCase().contains(q) ||
          item.weightLines.any(
            (l) =>
                l.productNameAndCategory.toLowerCase().contains(q) ||
                l.notes.toLowerCase().contains(q),
          );
      return matchesStatus && matchesQuery;
    }).toList();
  }

  int get totalPages =>
      _filteredOrders.isEmpty ? 1 : (_filteredOrders.length / 6).ceil();

  List<ProcessingOrderItem> get pagedOrders {
    final list = _filteredOrders;
    if (list.isEmpty) return const [];
    const perPage = 6;
    if (_currentPage > totalPages) _currentPage = 1;
    final start = (_currentPage - 1) * perPage;
    final end = (start + perPage).clamp(0, list.length);
    return list.sublist(start, end);
  }

  Future<void> loadOrders({bool silent = false}) async {
    if (!silent) {
      _isLoading = true;
      _errorMessage = null;
      notifyListeners();
    }

    try {
      final res = await ErpApiClient.instance.get('/api/processing/orders');
      final rawOrders = res['orders'];
      final parsed = <ProcessingOrderItem>[];

      if (rawOrders is List) {
        for (final entry in rawOrders) {
          if (entry is Map) {
            parsed.add(
              ProcessingOrderItem.fromJson(Map<String, dynamic>.from(entry)),
            );
          }
        }
      }

      _orders = parsed;
      _errorMessage = null;
      if (_activeDetailOrderId != null &&
          !_orders.any((o) => o.id == _activeDetailOrderId)) {
        _activeDetailOrderId = null;
      }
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

  void setFilter(ProcessingOrderStatus filter) {
    _selectedFilter = filter;
    _currentPage = 1;
    notifyListeners();
  }

  void setSearchQuery(String query) {
    _searchQuery = query;
    _currentPage = 1;
    notifyListeners();
  }

  void setPage(int page) {
    _currentPage = page.clamp(1, totalPages);
    notifyListeners();
  }

  void nextPage() {
    _currentPage = _currentPage >= totalPages ? 1 : _currentPage + 1;
    notifyListeners();
  }

  void openOrderDetails(String orderId) {
    _activeDetailOrderId = orderId;
    notifyListeners();
  }

  void backToOrdersList() {
    _activeDetailOrderId = null;
    notifyListeners();
  }

  Future<bool> submitMeasuredWeights({
    required String orderId,
    required String orderCode,
    required List<String> weights,
    required List<String> notes,
    List<ProcessingWeightLine> sourceLines = const [],
  }) async {
    final hasAnyWeight = weights.any((w) => w.trim().isNotEmpty);
    if (!hasAnyWeight) {
      _errorMessage = 'Please enter at least one measured weight in Kg.';
      notifyListeners();
      return false;
    }

    _isSubmittingWeights = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final cleanWeights = weights.map((w) => w.trim()).toList();
      final cleanNotes = notes.map((n) => n.trim()).toList();

      final detailedLines = List.generate(cleanWeights.length, (idx) {
        final line = idx < sourceLines.length ? sourceLines[idx] : null;
        return {
          'lineIndex': idx,
          'productNameAndCategory':
              line?.productNameAndCategory ?? 'Item ${idx + 1}',
          'estimatedLabel': line?.estimatedLabel ?? '',
          'exactWeightKg': cleanWeights[idx],
          'notes': idx < cleanNotes.length ? cleanNotes[idx] : '',
        };
      });

      final res = await ErpApiClient.instance.post(
        '/api/processing/orders/$orderId/weights',
        {
          'orderCode': orderCode.trim(),
          'statusTag': 'Processed Weight',
          'weights': cleanWeights,
          'notes': cleanNotes,
          'lines': detailedLines,
        },
      );

      final rawOrders = res['orders'];
      if (rawOrders is List) {
        _orders = rawOrders
            .whereType()
            .map(
              (m) => ProcessingOrderItem.fromJson(
                Map<String, dynamic>.from(m),
              ),
            )
            .toList();
      } else {
        await loadOrders(silent: true);
      }

      _activeDetailOrderId = null;
      _errorMessage = null;
      return true;
    } catch (e) {
      _errorMessage = e.toString().replaceFirst('Exception: ', '');
      return false;
    } finally {
      _isSubmittingWeights = false;
      notifyListeners();
    }
  }
}