// ignore_for_file: invalid_use_of_protected_member

part of 'create_booking_dialog.dart';

extension _CreateBookingDialogMethods on _CreateBookingDialogState {
  bool get _hasIdProofImage =>
      _idProofBytes != null ||
      (_idProofImageUrl != null && _idProofImageUrl!.isNotEmpty);

  Widget _buildIdProofUploadSection() {
    final hasError = _idProofError != null && !_hasIdProofImage;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'ID Proof Document Pic *',
          style: AppDesign.bodySmall.copyWith(
            color: hasError ? Colors.red : AppDesign.neutral500,
          ),
        ),
        const SizedBox(height: 8),
        InkWell(
          onTap: _isUploadingIdProof ? null : _pickIdProofImage,
          child: Container(
            height: 120,
            width: double.infinity,
            decoration: BoxDecoration(
              color: AppDesign.neutral100,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: hasError ? Colors.red : AppDesign.neutral300,
              ),
            ),
            child: _hasIdProofImage
                ? Stack(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: _idProofBytes != null
                            ? Image.memory(
                                _idProofBytes!,
                                width: double.infinity,
                                height: 120,
                                fit: BoxFit.cover,
                              )
                            : Image.network(
                                _idProofImageUrl!,
                                width: double.infinity,
                                height: 120,
                                fit: BoxFit.cover,
                              ),
                      ),
                      Positioned(
                        top: 8,
                        right: 8,
                        child: CircleAvatar(
                          backgroundColor: Colors.red,
                          radius: 12,
                          child: IconButton(
                            padding: EdgeInsets.zero,
                            icon: const Icon(
                              Icons.close,
                              size: 16,
                              color: Colors.white,
                            ),
                            onPressed: () => setState(() {
                              _idProofBytes = null;
                              _idProofImageUrl = null;
                              _idProofError =
                                  'ID proof document image is required';
                            }),
                          ),
                        ),
                      ),
                    ],
                  )
                : Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.add_a_photo_outlined,
                        color: hasError ? Colors.red : AppDesign.neutral500,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Upload ID Proof Pic (Camera / Gallery)',
                        style: AppDesign.bodySmall.copyWith(
                          color: hasError ? Colors.red : null,
                        ),
                      ),
                    ],
                  ),
          ),
        ),
        if (hasError) ...[
          const SizedBox(height: 6),
          Text(
            _idProofError!,
            style: AppDesign.bodySmall.copyWith(color: Colors.red),
          ),
        ],
      ],
    );
  }

  Future<void> _pickIdProofImage() async {
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.camera_alt_outlined),
              title: const Text('Take Photo'),
              onTap: () => Navigator.pop(ctx, ImageSource.camera),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Choose from Gallery'),
              onTap: () => Navigator.pop(ctx, ImageSource.gallery),
            ),
          ],
        ),
      ),
    );
    if (source == null) return;

    final picked = await _imagePicker.pickImage(
      source: source,
      imageQuality: 75,
    );
    if (picked == null) return;

    final bytes = await picked.readAsBytes();
    if (!mounted) return;
    setState(() {
      _idProofBytes = bytes;
      _idProofImageUrl = null;
      _idProofError = null;
    });
  }

  void _confirmBooking() async {
    final isFormValid = _formKey.currentState?.saveAndValidate() ?? false;
    final hasImage = _hasIdProofImage;
    if (!hasImage) {
      setState(() {
        _idProofError = 'ID proof document image is required';
      });
    }
    if (!isFormValid || !hasImage) return;

    final data = _formKey.currentState!.value;
    final idProofNumber = data['idProofNumber']?.toString().trim() ?? '';
    if (idProofNumber.isEmpty) return;

    final authState = context.read<AuthCubit>().state;
    if (authState is! AuthVerified) return;

    String? uploadedUrl = _idProofImageUrl;
    if (_idProofBytes != null && (uploadedUrl == null || uploadedUrl.isEmpty)) {
      setState(() => _isUploadingIdProof = true);
      try {
        uploadedUrl = await ImageStorageService().uploadBytes(
          _idProofBytes!,
          'hotels/${widget.room.hotelId}/id_proofs',
        );
        if (!mounted) return;
        setState(() {
          _idProofImageUrl = uploadedUrl;
          _isUploadingIdProof = false;
        });
      } catch (e) {
        if (!mounted) return;
        setState(() {
          _isUploadingIdProof = false;
          _idProofError = 'Failed to upload ID proof. Please try again.';
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to upload ID proof: $e'),
            backgroundColor: Colors.red,
          ),
        );
        return;
      }
    }

    final paidAmount =
        double.tryParse(data['paidAmount']?.toString() ?? '0') ?? 0.0;
    final guestName =
        _selectedCustomer?.name ?? data['guestName']?.toString().trim() ?? '';
    final guestPhone =
        _selectedCustomer?.phone ?? data['guestPhone']?.toString().trim() ?? '';
    final rawEmail = data['guestEmail']?.toString().trim();
    final guestEmail = (rawEmail != null && rawEmail.isNotEmpty)
        ? rawEmail
        : _selectedCustomer?.email;

    String? finalCustomerId = _selectedCustomer?.id;
    if (finalCustomerId == null) {
      final newCustomerId = 'cust_${DateTime.now().millisecondsSinceEpoch}';
      final newCustomer = Customer(
        hotelId: widget.room.hotelId,
        id: newCustomerId,
        name: guestName,
        phone: guestPhone,
        email: guestEmail,
        idProofType: data['idProofType'],
        idProofNumber: idProofNumber,
        idProofImageUrl: uploadedUrl,
      );
      await context.read<CustomerCubit>().saveCustomer(newCustomer);
      finalCustomerId = newCustomerId;
    }

    if (!mounted) return;
    await context.read<RoomCubit>().createBooking(
      hotelId: widget.room.hotelId,
      roomId: widget.room.id,
      guestName: guestName,
      guestPhone: guestPhone,
      guestEmail: guestEmail,
      checkIn: data['checkIn'],
      checkOut: data['checkOut'],
      totalAmount: _calculateTotal(),
      bookedByUserId: authState.userId,
      bookedByUserName: authState.userName,
      bookedByUserRole: authState.role.name,
      idProofType: data['idProofType'],
      idProofNumber: idProofNumber,
      numberOfGuests:
          int.tryParse(data['numberOfGuests']?.toString() ?? '1') ?? 1,
      accompanyingPersons: _accompanyingPersons,
      customerId: finalCustomerId,
      idProofImageUrl: uploadedUrl,
      paidAmount: paidAmount,
      paymentMethod: data['paymentMethod'],
      paymentReference: data['paymentReference'],
    );

    if (mounted) {
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Booking confirmed!'),
          backgroundColor: Colors.green,
        ),
      );
    }
  }

  int _getNights() {
    if (_checkInDate == null || _checkOutDate == null) return 1;
    final diff = _checkOutDate!.difference(_checkInDate!).inDays;
    return diff > 0 ? diff : 1;
  }

  double _calculateTotal() {
    return widget.room.pricePerNight * _getNights();
  }

  void _addPersonDialog() {
    showDialog(
      context: context,
      builder: (context) => AccompanyingGuestDialog(
        existingPersons: _accompanyingPersons,
        onAdd: (person) {
          setState(() {
            _accompanyingPersons.add(person);
          });
        },
      ),
    );
  }

  void _onCustomerSelected(Customer? customer) {
    setState(() {
      _selectedCustomer = customer;
      _idProofBytes = null;
      _idProofImageUrl = customer?.idProofImageUrl;
      _idProofError = null;
    });

    final fields = _formKey.currentState?.fields;
    if (customer == null) {
      fields?['guestName']?.didChange(null);
      fields?['guestPhone']?.didChange(null);
      fields?['guestEmail']?.didChange(null);
      fields?['idProofType']?.didChange(null);
      fields?['idProofNumber']?.didChange(null);
      return;
    }

    fields?['guestName']?.didChange(customer.name);
    fields?['guestPhone']?.didChange(customer.phone);
    fields?['guestEmail']?.didChange(customer.email);
    if (_CreateBookingDialogState._idProofTypes.contains(
      customer.idProofType,
    )) {
      fields?['idProofType']?.didChange(customer.idProofType);
    } else {
      fields?['idProofType']?.didChange(null);
    }
    fields?['idProofNumber']?.didChange(customer.idProofNumber);
  }

  void _showAddCustomerDialog(BuildContext context) async {
    final newCustomer = await showDialog<Customer>(
      context: context,
      builder: (_) => BlocProvider.value(
        value: context.read<CustomerCubit>(),
        child: const AddCustomerDialog(),
      ),
    );

    if (newCustomer != null && mounted) {
      _formKey.currentState?.fields['customer_select']?.didChange(newCustomer);
      _onCustomerSelected(newCustomer);
    }
  }
}
