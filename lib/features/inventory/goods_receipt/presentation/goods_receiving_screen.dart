import 'dart:typed_data';

import 'package:hotel_manager/core/services/storage/image_storage_service.dart';
import 'package:hotel_manager/features/inventory/goods_receipt/presentation/widgets/delivery_details_widget.dart';
import 'package:hotel_manager/features/inventory/goods_receipt/presentation/widgets/receiving_inputs.dart';
import 'package:hotel_manager/features/inventory/goods_receipt/presentation/widgets/receiving_item_card_widget.dart';
import 'package:hotel_manager/features/inventory/purchase_orders/presentation/widgets/po_selection_widget.dart';
import 'package:hotel_manager/features/inventory/vendors/presentation/widgets/vendor_info_widget.dart';
import 'package:image_picker/image_picker.dart';
import 'package:uuid/uuid.dart';

import '../../inventory_index.dart';

class _CapturedImage {
  final String name;
  final Uint8List bytes;

  const _CapturedImage({required this.name, required this.bytes});
}

/// Screen for receiving goods from vendors
///
/// Strictly requires a Purchase Order to receive goods.
class GoodsReceivingScreen extends StatefulWidget {
  final String? purchaseOrderId;

  const GoodsReceivingScreen({super.key, this.purchaseOrderId});

  @override
  State<GoodsReceivingScreen> createState() => _GoodsReceivingScreenState();
}

class _GoodsReceivingScreenState extends State<GoodsReceivingScreen> {
  final _formKey = GlobalKey<FormState>();
  final _deliveryPersonNameController = TextEditingController();
  final _deliveryPersonPhoneController = TextEditingController();
  final _invoiceNumberController = TextEditingController();
  final _vendorNameController = TextEditingController();
  final _notesController = TextEditingController();

  final ImagePicker _picker = ImagePicker();
  final ImageStorageService _storageService = ImageStorageService();

  PurchaseOrder? _selectedPO;
  List<ReceivingItemInput> _receivingItems = [];
  _CapturedImage? _billImage;
  final List<_CapturedImage> _goodsImages = [];
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    if (widget.purchaseOrderId != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final po = context.read<PurchaseOrderCubit>().getPOById(
          widget.purchaseOrderId!,
        );
        if (po != null) {
          setState(() {
            _selectedPO = po;
            _vendorNameController.text = po.vendorName ?? '';
            _initializeReceivingItems(po);
          });
        }
      });
    }
  }

  void _disposeReceivingItems() {
    for (final input in _receivingItems) {
      input.dispose();
    }
    _receivingItems.clear();
  }

  void _initializeReceivingItems(PurchaseOrder po) {
    _disposeReceivingItems();
    _receivingItems = po.lineItems
        .where((item) => !item.isCancelled && item.pendingQuantity > 0)
        .map((item) {
          return ReceivingItemInput(
            lineItem: item,
            maxQuantity: item.pendingQuantity,
          );
        })
        .toList();
  }

  @override
  void dispose() {
    _vendorNameController.dispose();
    _deliveryPersonNameController.dispose();
    _deliveryPersonPhoneController.dispose();
    _invoiceNumberController.dispose();
    _notesController.dispose();
    _disposeReceivingItems();
    super.dispose();
  }

  /// Capture image from camera (or gallery) and read bytes for web-safe preview
  Future<void> _captureImage(
    bool isBill, {
    ImageSource source = ImageSource.camera,
  }) async {
    try {
      final XFile? picked = await _picker.pickImage(
        source: source,
        imageQuality: 75,
      );
      if (picked == null || !mounted) return;

      final Uint8List bytes = await picked.readAsBytes();
      if (!mounted) return;

      final String fileName = picked.name.isNotEmpty
          ? picked.name
          : '${isBill ? 'bill' : 'goods'}_${DateTime.now().millisecondsSinceEpoch}.jpg';
      final image = _CapturedImage(name: fileName, bytes: bytes);

      setState(() {
        if (isBill) {
          _billImage = image;
        } else {
          _goodsImages.add(image);
        }
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${isBill ? 'Bill' : 'Goods'} image captured')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Could not capture image: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  /// Show Camera / Gallery selector sheet
  void _showImageSourceSheet(bool isBill) {
    showModalBottomSheet<void>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Wrap(
          children: [
            ListTile(
              leading: const Icon(Icons.camera_alt),
              title: const Text('Take Photo'),
              onTap: () {
                Navigator.pop(ctx);
                _captureImage(isBill, source: ImageSource.camera);
              },
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Choose from Gallery'),
              onTap: () {
                Navigator.pop(ctx);
                _captureImage(isBill, source: ImageSource.gallery);
              },
            ),
          ],
        ),
      ),
    );
  }

  /// Uploads captured bytes to Firebase Storage; falls back to filename if upload fails
  Future<String> _uploadOrName(_CapturedImage image, String folder) async {
    try {
      return await _storageService.uploadBytes(image.bytes, folder);
    } catch (_) {
      return image.name;
    }
  }

  /// Submit the goods receipt note
  void _submitGRN() async {
    if (!_formKey.currentState!.validate()) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please fix the errors in the form'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    if (_selectedPO == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select a Purchase Order first'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    final hasPoorQuality = _receivingItems.any((i) => !i.qualityCheckPassed);

    if (hasPoorQuality && _goodsImages.length < 3) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Minimum 3 photos required for poor quality items'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    if (_isSubmitting) return;

    final authState = context.read<AuthCubit>().state;
    if (authState is! AuthVerified) return;

    /// Collect line items with received quantities
    final grnLineItems = <GRNLineItem>[];

    for (var input in _receivingItems) {
      final quantity = double.tryParse(input.quantityController.text) ?? 0;
      if (quantity > 0) {
        grnLineItems.add(
          GRNLineItem(
            id: const Uuid().v4(),
            inventoryItemId: input.lineItem.inventoryItemId,
            itemName: input.lineItem.itemName,
            unit: input.lineItem.unit,
            quantityReceived: quantity,
            pricePerUnit: input.lineItem.pricePerUnit,
            qualityCheckPassed: input.qualityCheckPassed,
            notes: input.notesController.text,
          ),
        );
      }
    }

    if (grnLineItems.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please add at least one item with quantity'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    setState(() {
      _isSubmitting = true;
    });

    final String? billImageUrl = _billImage != null
        ? await _uploadOrName(_billImage!, 'grn/bills')
        : null;
    final String? goodsImageUrl = _goodsImages.isNotEmpty
        ? await _uploadOrName(_goodsImages.first, 'grn/goods')
        : null;
    if (!mounted) return;

    /// Create GRN
    await context.read<GoodsReceiptCubit>().createGoodsReceipt(
      purchaseOrderId: _selectedPO?.id,
      vendorId: _selectedPO?.vendorId,
      vendorName: _selectedPO?.vendorName,
      lineItems: grnLineItems,
      receivedBy: authState.userId,
      receivedByName: authState.userName,
      deliveryPersonName: _deliveryPersonNameController.text.isNotEmpty
          ? _deliveryPersonNameController.text
          : null,
      deliveryPersonPhone: _deliveryPersonPhoneController.text.isNotEmpty
          ? _deliveryPersonPhoneController.text
          : null,
      billImagePath: billImageUrl,
      goodsImagePath: goodsImageUrl,
      invoiceNumber: _invoiceNumberController.text.isNotEmpty
          ? _invoiceNumberController.text
          : null,
      notes: _notesController.text.isNotEmpty ? _notesController.text : null,
      hotelId: authState.hotelId,
      userId: authState.userId,
      userName: authState.userName,
      userRole: authState.role.name,
    );

    if (!mounted) return;

    final grnState = context.read<GoodsReceiptCubit>().state;
    setState(() {
      _isSubmitting = false;
    });

    if (grnState is GoodsReceiptError) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(grnState.message),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    Navigator.pop(context);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Goods received successfully! Inventory updated.'),
        backgroundColor: Colors.green,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Receive Goods'),
        centerTitle: true,
        backgroundColor: Colors.transparent,
        elevation: 0,
        actions: [
          if (_selectedPO != null)
            Padding(
              padding: const EdgeInsets.only(right: AppDesign.space4),
              child: Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppDesign.space3,
                    vertical: AppDesign.space1,
                  ),
                  decoration: BoxDecoration(
                    color: AppDesign.primaryStart.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(AppDesign.radiusFull),
                    border: Border.all(
                      color: AppDesign.primaryStart.withOpacity(0.2),
                    ),
                  ),
                  child: Text(
                    _selectedPO!.poNumber,
                    style: AppDesign.labelMedium.copyWith(
                      color: AppDesign.primaryStart,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (widget.purchaseOrderId == null)
                POSelectionWidget(
                  selectedPO: _selectedPO,
                  onChanged: (po) {
                    setState(() {
                      _selectedPO = po;
                      if (po != null) {
                        _initializeReceivingItems(po);
                        _vendorNameController.text = po.vendorName ?? '';
                      } else {
                        _disposeReceivingItems();
                        _vendorNameController.clear();
                      }
                    });
                  },
                ),

              if (_selectedPO != null) ...[
                const SizedBox(height: 24),
                AppCard(
                  child: VendorInfoWidget(
                    controller: _vendorNameController,
                    enabled: false,
                  ),
                ),

                const SizedBox(height: 24),
                DeliveryDetailsWidget(
                  nameController: _deliveryPersonNameController,
                  phoneController: _deliveryPersonPhoneController,
                ),

                const SizedBox(height: 24),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: _CaptureCard(
                        label: 'Bill/Invoice Image',
                        images: _billImage != null ? [_billImage!] : const [],
                        onCapture: () => _captureImage(true),
                        onLongPress: () => _showImageSourceSheet(true),
                        onPickGallery: () =>
                            _captureImage(true, source: ImageSource.gallery),
                        onRemove: (_) => setState(() => _billImage = null),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _CaptureCard(
                        label: 'Goods Images (${_goodsImages.length})',
                        images: _goodsImages,
                        onCapture: () => _captureImage(false),
                        onLongPress: () => _showImageSourceSheet(false),
                        onPickGallery: () =>
                            _captureImage(false, source: ImageSource.gallery),
                        onRemove: (index) =>
                            setState(() => _goodsImages.removeAt(index)),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: AppDesign.space6),
                Text(
                  'Items Received',
                  style: AppDesign.headlineSmall.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: AppDesign.space3),

                ..._receivingItems.map(
                  (input) => ReceivingItemCardWidget(
                    input: input,
                    onRemove: () {},
                    onQualityChanged: (value) {
                      setState(() {
                        input.qualityCheckPassed = value;
                      });
                    },
                  ),
                ),

                const SizedBox(height: 32),
                PremiumButton.primary(
                  onPressed: _submitGRN,
                  label: 'Complete Receiving',
                  isLoading: _isSubmitting,
                ),
                const SizedBox(height: 32),
              ] else ...[
                const SizedBox(height: 100),
                Center(
                  child: Column(
                    children: [
                      Icon(
                        Icons.inventory_2_outlined,
                        size: 64,
                        color: AppDesign.neutral300,
                      ),
                      const SizedBox(height: AppDesign.space3),
                      Text(
                        'Select a Purchase Order to start receiving goods',
                        style: AppDesign.bodyMedium.copyWith(
                          color: AppDesign.neutral500,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _CaptureCard extends StatelessWidget {
  final String label;
  final List<_CapturedImage> images;
  final VoidCallback onCapture;
  final VoidCallback onLongPress;
  final VoidCallback onPickGallery;
  final ValueChanged<int> onRemove;

  const _CaptureCard({
    required this.label,
    required this.images,
    required this.onCapture,
    required this.onLongPress,
    required this.onPickGallery,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    final ColorScheme colorScheme = Theme.of(context).colorScheme;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Text(
            label,
            style: AppDesign.labelLarge.copyWith(fontWeight: FontWeight.w500),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AppDesign.space3),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Flexible(
                child: OutlinedButton.icon(
                  onPressed: onCapture,
                  onLongPress: onLongPress,
                  icon: Icon(
                    Icons.camera_alt,
                    size: 18,
                    color: colorScheme.primary,
                  ),
                  label: const Text('Capture'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: colorScheme.primary,
                    side: BorderSide(
                      color: colorScheme.primary.withValues(alpha: 0.6),
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppDesign.space3,
                      vertical: AppDesign.space2,
                    ),
                  ),
                ),
              ),
              IconButton(
                onPressed: onPickGallery,
                tooltip: 'Choose from gallery',
                icon: Icon(
                  Icons.photo_library_outlined,
                  size: 18,
                  color: colorScheme.primary,
                ),
                visualDensity: VisualDensity.compact,
              ),
            ],
          ),
          if (images.isNotEmpty) ...[
            const SizedBox(height: AppDesign.space2),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              alignment: WrapAlignment.center,
              children: List.generate(images.length, (int i) {
                return Stack(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: Image.memory(
                        images[i].bytes,
                        width: 56,
                        height: 56,
                        fit: BoxFit.cover,
                      ),
                    ),
                    Positioned(
                      top: 2,
                      right: 2,
                      child: GestureDetector(
                        onTap: () => onRemove(i),
                        child: Container(
                          padding: const EdgeInsets.all(2),
                          decoration: const BoxDecoration(
                            color: Colors.black54,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.close,
                            size: 12,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                  ],
                );
              }),
            ),
          ],
        ],
      ),
    );
  }
}
