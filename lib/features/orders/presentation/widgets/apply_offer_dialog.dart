import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:hotel_manager/core/auth/discount_guard.dart';
import 'package:hotel_manager/core/models/models.dart';
import 'package:hotel_manager/features/auth/logic/auth_cubit.dart';
import 'package:hotel_manager/features/auth/logic/auth_state.dart';
import 'package:hotel_manager/features/offers/logic/offer_cubit.dart';
import 'package:hotel_manager/features/offers/logic/offer_state.dart';
import 'package:hotel_manager/theme/app_design.dart';

class ApplyOfferDialog extends StatelessWidget {
  final String orderId;
  final Function(Offer) onApply;

  const ApplyOfferDialog({
    super.key,
    required this.orderId,
    required this.onApply,
  });

  @override
  Widget build(BuildContext context) {
    final authState = context.read<AuthCubit>().state;
    final role = authState is AuthVerified ? authState.role : null;

    return AlertDialog(
      title: const Text('Available Offers'),
      content: SizedBox(
        width: 400,
        child: BlocBuilder<OfferCubit, OfferState>(
          builder: (context, state) {
            if (state is OfferLoading) {
              return const Center(child: CircularProgressIndicator());
            }
            if (state is OfferLoaded) {
              final activeOffers = state.offers
                  .where((o) => o.isActive)
                  .toList();
              if (activeOffers.isEmpty) {
                return const Center(child: Text('No active offers available.'));
              }
              return ListView.builder(
                shrinkWrap: true,
                itemCount: activeOffers.length,
                itemBuilder: (context, index) {
                  final offer = activeOffers[index];
                  final isPercent = offer.discountType == DiscountType.percent;
                  final needsApproval =
                      isPercent &&
                      role != null &&
                      !DiscountGuard.canApplyPercent(role, offer.discountValue);
                  final approverLabel = needsApproval
                      ? DiscountGuard.requiredApproverLabel(offer.discountValue)
                      : null;

                  return ListTile(
                    enabled: !needsApproval,
                    title: Text(offer.name),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (offer.description != null &&
                            offer.description!.isNotEmpty)
                          Text(offer.description!),
                        if (needsApproval) ...[
                          const SizedBox(height: 4),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.amber.withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(
                                color: Colors.amber.withValues(alpha: 0.5),
                              ),
                            ),
                            child: Text(
                              'Needs $approverLabel approval',
                              style: TextStyle(
                                color: Colors.amber.shade900,
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    trailing: Text(
                      isPercent
                          ? '${offer.discountValue}% OFF'
                          : '₹${offer.discountValue} OFF',
                      style: TextStyle(
                        color: needsApproval
                            ? AppDesign.neutral400
                            : AppDesign.primaryStart,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    onTap: needsApproval
                        ? null
                        : () {
                            onApply(offer);
                            Navigator.pop(context);
                          },
                  );
                },
              );
            }
            return const Center(child: Text('Failed to load offers.'));
          },
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Close'),
        ),
      ],
    );
  }
}
