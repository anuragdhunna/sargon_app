import 'package:uuid/uuid.dart';
import '../../inventory_index.dart';

/// Cubit for managing goods receipt notes
class GoodsReceiptCubit extends Cubit<GoodsReceiptState> {
  final InventoryCubit inventoryCubit;
  final PurchaseOrderCubit purchaseOrderCubit;
  final IInventoryRepository _repository;
  final IAuditService _auditService;

  GoodsReceiptCubit({
    required this.inventoryCubit,
    required this.purchaseOrderCubit,
    IInventoryRepository? repository,
    IAuditService? auditService,
  }) : _repository = repository ?? InventoryRepository(),
       _auditService = auditService ?? AuditService(),
       super(GoodsReceiptInitial());

  final _uuid = const Uuid();
  final List<GoodsReceiptNote> _receipts = [];

  Future<void> loadGoodsReceipts(String hotelId) async {
    emit(GoodsReceiptLoading());
    try {
      final receipts = await _repository.getGoodsReceipts(hotelId);
      _receipts.clear();
      _receipts.addAll(receipts);
      emit(GoodsReceiptLoaded(List.from(_receipts)));
    } catch (e) {
      emit(GoodsReceiptError('Failed to load goods receipts: ${e.toString()}'));
    }
  }

  Future<void> createGoodsReceipt({
    String? purchaseOrderId,
    String? vendorId,
    String? vendorName,
    required List<GRNLineItem> lineItems,
    required String receivedBy,
    required String receivedByName,
    String? deliveryPersonName,
    String? deliveryPersonPhone,
    String? billImagePath,
    String? goodsImagePath,
    String? invoiceNumber,
    String? notes,
    required String hotelId,
    required String userId,
    required String userName,
    required String userRole,
  }) async {
    try {
      String? poNumber;
      if (purchaseOrderId != null) {
        final po = purchaseOrderCubit.getPOById(purchaseOrderId);
        poNumber = po?.poNumber;
      }

      final grnNumber =
          'GRN-${DateTime.now().year}-${(_receipts.length + 1).toString().padLeft(4, '0')}';

      final grn = GoodsReceiptNote(
        hotelId: hotelId,
        id: _uuid.v4(),
        grnNumber: grnNumber,
        purchaseOrderId: purchaseOrderId,
        purchaseOrderNumber: poNumber,
        vendorId: vendorId,
        vendorName: vendorName,
        lineItems: lineItems,
        receivedAt: DateTime.now(),
        receivedBy: receivedBy,
        receivedByName: receivedByName,
        deliveryPersonName: deliveryPersonName,
        deliveryPersonPhone: deliveryPersonPhone,
        billImagePath: billImagePath,
        goodsImagePath: goodsImagePath,
        invoiceNumber: invoiceNumber,
        notes: notes,
      );

      await _repository.saveGoodsReceipt(grn);
      _receipts.insert(0, grn);

      final passedItems = lineItems
          .where((item) => item.qualityCheckPassed)
          .toList();
      final errors = <String>[];

      // Update inventory stock only for items that passed QC
      for (final item in passedItems) {
        await inventoryCubit.receiveStock(
          hotelId: hotelId,
          inventoryItemId: item.inventoryItemId,
          quantity: item.quantityReceived,
          grnNumber: grn.grnNumber,
          userId: userId,
          userName: userName,
          userRole: userRole,
        );
        final invState = inventoryCubit.state;
        if (invState is InventoryError) {
          errors.add('Stock update (${item.itemName}): ${invState.message}');
        }
      }

      // Update PO line item received quantity only for items that passed QC
      if (purchaseOrderId != null) {
        for (final item in passedItems) {
          await purchaseOrderCubit.receivePOLineItem(
            purchaseOrderId,
            item.inventoryItemId,
            item.quantityReceived,
          );
          final poState = purchaseOrderCubit.state;
          if (poState is PurchaseOrderError) {
            errors.add('PO update (${item.itemName}): ${poState.message}');
          }
        }
      }

      _auditService.log(
        hotelId: hotelId,
        performedBy: userId,
        performedByRole: userRole,
        action: AuditAction.receive,
        targetUserId: grn.id,
        description:
            'Received goods ${grn.grnNumber} ${poNumber != null ? '(against $poNumber)' : ''} from ${vendorName ?? 'Unknown Vendor'} with ${lineItems.length} items (${passedItems.length} passed QC)',
      );

      if (errors.isNotEmpty) {
        emit(
          GoodsReceiptError(
            'GRN ${grn.grnNumber} saved, but some follow-up updates failed: ${errors.join('; ')}',
          ),
        );
        return;
      }

      emit(GoodsReceiptLoaded(List.from(_receipts)));
    } catch (e) {
      emit(
        GoodsReceiptError('Failed to create goods receipt: ${e.toString()}'),
      );
    }
  }

  GoodsReceiptNote? getGRNById(String id) {
    try {
      return _receipts.firstWhere((grn) => grn.id == id);
    } catch (e) {
      return null;
    }
  }

  List<GoodsReceiptNote> getGRNsByPO(String poId) {
    return _receipts.where((grn) => grn.purchaseOrderId == poId).toList();
  }

  List<GoodsReceiptNote> getGRNsByVendor(String vendorId) {
    return _receipts.where((grn) => grn.vendorId == vendorId).toList();
  }
}
