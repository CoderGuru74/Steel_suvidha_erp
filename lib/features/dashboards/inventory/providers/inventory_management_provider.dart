import 'package:flutter/foundation.dart';
import '../../../../core/network/erp_api_client.dart';
import '../models/inventory_models.dart';

class InventoryManagementProvider extends ChangeNotifier {
  InventorySubPage _currentPage = InventorySubPage.overview;
  bool _isSidebarOpen = false;
  bool _isLoading = false;
  String? _errorMessage;
  String? _selectedSkuId;
  InventorySkuRecord? _inspectedSku;
  final List<InventorySkuRecord> _skus = [];

  InventoryManagementProvider() {
    loadInventory();
  }

  InventorySubPage get currentPage => _currentPage;
  bool get isSidebarOpen => _isSidebarOpen;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  int get totalSkuCount => _skus.length;

  int get inventoryCurrentValue {
    final total = _skus.fold<double>(
      0,
      (sum, item) => sum + (item.quantity * item.buyingPrice),
    );
    return total.round();
  }

  int get lowStockAlertsCount =>
      _skus.where((item) => item.isLowStock).length;

  String? get selectedSkuId => _selectedSkuId;
  InventorySkuRecord? get inspectedSku => _inspectedSku;
  List<InventorySkuRecord> get skus => List.unmodifiable(_skus);

  Future<void> loadInventory() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final data = await ErpApiClient.instance.get('/api/inventory');
      final rawList = (data['items'] as List<dynamic>? ?? const []);
      final parsedItems = <InventorySkuRecord>[];

      for (final entry in rawList) {
        if (entry is Map<String, dynamic>) {
          parsedItems.add(InventorySkuRecord.fromJson(entry));
        } else if (entry is Map) {
          parsedItems.add(
            InventorySkuRecord.fromJson(Map<String, dynamic>.from(entry)),
          );
        }
      }

      _skus
        ..clear()
        ..addAll(parsedItems);

      if (_selectedSkuId != null &&
          !_skus.any((item) => item.id == _selectedSkuId)) {
        _selectedSkuId = _skus.isNotEmpty ? _skus.first.id : null;
      } else if (_selectedSkuId == null && _skus.isNotEmpty) {
        _selectedSkuId = _skus.first.id;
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

  void openPage(InventorySubPage page) {
    _currentPage = page;
    notifyListeners();
  }

  void inspectSku(InventorySkuRecord sku) {
    _inspectedSku = sku;
    _selectedSkuId = sku.id;
    notifyListeners();
  }

  void clearInspectedSku() {
    _inspectedSku = null;
    notifyListeners();
  }

  void selectSku(String? skuId) {
    _selectedSkuId = skuId;
    notifyListeners();
  }

  Future<bool> createSku({
    required String materialType,
    required String brand,
    required String specification,
    required String grade,
    required String length,
    required String quantityText,
    required String weightPrefix,
    required String lowStockThresholdText,
    required String supplier,
    required String storageLocation,
    required String buyingPriceText,
    required String notes,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    final cleanType =
        materialType.trim().isEmpty ? 'TMT Bar' : materialType.trim();
    final cleanBrand = brand.trim().isEmpty ? 'Tata Tiscon' : brand.trim();
    final cleanSpec =
        specification.trim().isEmpty ? 'Dia 12' : specification.trim();
    final cleanGrade = grade.trim().isEmpty ? 'FE500D' : grade.trim();
    final cleanLength = length.trim().isEmpty ? '12m' : length.trim();
    final parsedQty = int.tryParse(quantityText.trim()) ?? 0;
    final parsedThreshold = int.tryParse(lowStockThresholdText.trim()) ?? 10;
    final parsedPrice = double.tryParse(buyingPriceText.trim()) ?? 0;
    final suffix = (DateTime.now().millisecondsSinceEpoch % 1000000)
        .toString()
        .padLeft(6, '0');
    final generatedCode = 'SKU-$suffix';

    try {
      final res = await ErpApiClient.instance.post(
        '/api/inventory',
        <String, dynamic>{
          'sku': generatedCode,
          'name': '$cleanType $cleanSpec $cleanGrade',
          'category': cleanBrand,
          'brand': cleanBrand,
          'materialType': cleanType,
          'specification': cleanSpec,
          'grade': cleanGrade,
          'length': cleanLength,
          'unit': 'Rolls',
          'stockQty': parsedQty,
          'reorderLevel': parsedThreshold,
          'unitPrice': parsedPrice,
          'supplier': supplier.trim(),
          'storageLocation': storageLocation.trim(),
          'notes': notes.trim(),
          'weightPrefix': weightPrefix.trim(),
        },
      );

      final created = res['item'] is Map<String, dynamic>
          ? InventorySkuRecord.fromJson(res['item'] as Map<String, dynamic>)
              .copyWith(
              brand: cleanBrand,
              materialType: cleanType,
              specification: cleanSpec,
              grade: cleanGrade,
              length: cleanLength,
              specsSummary: 'Specs : $cleanSpec, $cleanGrade, L $cleanLength',
              stockLabel: '$parsedQty rolls',
              supplier: supplier.trim(),
              storageLocation: storageLocation.trim(),
              notes: notes.trim(),
              weightPrefix: weightPrefix.trim(),
            )
          : InventorySkuRecord(
              id: generatedCode,
              skuCode: generatedCode,
              title: '$cleanType $cleanSpec $cleanGrade',
              specsSummary: 'Specs : $cleanSpec, $cleanGrade, L $cleanLength',
              stockLabel: '$parsedQty rolls',
              brand: cleanBrand,
              materialType: cleanType,
              specification: cleanSpec,
              grade: cleanGrade,
              length: cleanLength,
              quantity: parsedQty,
              lowStockThreshold: parsedThreshold,
              supplier: supplier.trim(),
              storageLocation: storageLocation.trim(),
              buyingPrice: parsedPrice,
              notes: notes.trim(),
              weightPrefix: weightPrefix.trim(),
            );

      _skus.insert(0, created);
      _selectedSkuId = created.id;
      _currentPage = InventorySubPage.overview;
      return true;
    } catch (e) {
      _errorMessage = e.toString().replaceFirst('Exception: ', '');
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> updateInventoryStock({
    required String? skuId,
    required String adjustmentForm,
    required String unit,
    required String quantityText,
    required String supplier,
    required String storageLocation,
    required String buyingPriceText,
  }) async {
    if (_skus.isEmpty) {
      _errorMessage = 'No SKU available to update';
      notifyListeners();
      return false;
    }

    final targetId = skuId ?? _selectedSkuId ?? _skus.first.id;
    final idx = _skus.indexWhere((s) => s.id == targetId);
    if (idx == -1) {
      _errorMessage = 'Selected SKU not found';
      notifyListeners();
      return false;
    }

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    final current = _skus[idx];
    final delta = int.tryParse(quantityText.trim()) ?? 0;
    final parsedPrice = double.tryParse(buyingPriceText.trim());
    final cleanUnit = unit.trim().isEmpty ? current.unit : unit.trim();
    final isDeduction = adjustmentForm.toLowerCase().contains('deduct') ||
        adjustmentForm.toLowerCase().contains('damage') ||
        adjustmentForm.toLowerCase().contains('return');
    final nextQty = isDeduction
        ? (current.quantity - delta).clamp(0, 999999999)
        : (current.quantity + delta).clamp(0, 999999999);
    final nextPrice = parsedPrice ?? current.buyingPrice;
    final nextSupplier =
        supplier.trim().isEmpty ? current.supplier : supplier.trim();
    final nextLocation = storageLocation.trim().isEmpty
        ? current.storageLocation
        : storageLocation.trim();

    try {
      final res = await ErpApiClient.instance.post(
        '/api/inventory',
        <String, dynamic>{
          'sku': current.skuCode.isNotEmpty ? current.skuCode : current.id,
          'name': current.title,
          'category': current.brand,
          'brand': current.brand,
          'materialType': current.materialType,
          'specification': current.specification,
          'grade': current.grade,
          'length': current.length,
          'unit': cleanUnit,
          'stockQty': nextQty,
          'reorderLevel': current.lowStockThreshold,
          'unitPrice': nextPrice,
          'supplier': nextSupplier,
          'storageLocation': nextLocation,
          'notes': current.notes,
          'weightPrefix': current.weightPrefix,
        },
      );

      final updatedFromServer = res['item'] is Map<String, dynamic>
          ? InventorySkuRecord.fromJson(res['item'] as Map<String, dynamic>)
          : current;

      _skus[idx] = current.copyWith(
        id: updatedFromServer.id.isNotEmpty ? updatedFromServer.id : current.id,
        skuCode: updatedFromServer.skuCode.isNotEmpty
            ? updatedFromServer.skuCode
            : current.skuCode,
        quantity: nextQty,
        stockLabel: '$nextQty ${cleanUnit.toLowerCase()}',
        unit: cleanUnit,
        buyingPrice: nextPrice,
        supplier: nextSupplier,
        storageLocation: nextLocation,
      );
      _selectedSkuId = _skus[idx].id;
      _currentPage = InventorySubPage.overview;
      return true;
    } catch (e) {
      _errorMessage = e.toString().replaceFirst('Exception: ', '');
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> confirmDangerAction({
    required DangerActionType actionType,
    required String password,
    String? skuId,
  }) async {
    if (password.trim().isEmpty) {
      _errorMessage = 'Please enter admin password';
      notifyListeners();
      return false;
    }

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    final targetId = skuId ?? _selectedSkuId;

    try {
      switch (actionType) {
        case DangerActionType.deleteSku:
        case DangerActionType.deleteEverythingForSku:
          if (targetId != null) {
            final match = _skus.where((s) => s.id == targetId).toList();
            if (match.isNotEmpty) {
              await ErpApiClient.instance.delete(
                '/api/inventory/${Uri.encodeComponent(match.first.id)}',
              );
            }
            _skus.removeWhere((s) => s.id == targetId);
            if (_selectedSkuId == targetId) {
              _selectedSkuId = _skus.isNotEmpty ? _skus.first.id : null;
            }
            if (_inspectedSku?.id == targetId) {
              _inspectedSku = null;
            }
          }
          break;
        case DangerActionType.clearSalesHistory:
          await ErpApiClient.instance.post(
            '/api/daybook/danger',
            <String, dynamic>{'action': 'clearDaybookHistory'},
          );
          break;
      }
      return true;
    } catch (e) {
      _errorMessage = e.toString().replaceFirst('Exception: ', '');
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
}