import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/errors/app_exception.dart';
import '../../core/router/app_router.dart';
import '../../core/theme/app_colors.dart';
import '../../models/address.dart';
import '../../models/order.dart';
import '../../state/checkout/checkout_controller.dart';
import '../../state/payment/payment_controller.dart';
import '../../state/providers.dart';
import '../../utils/formatters.dart';
import '../../widgets/common/empty_state.dart';

class CheckoutScreen extends ConsumerStatefulWidget {
  const CheckoutScreen({super.key});

  @override
  ConsumerState<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends ConsumerState<CheckoutScreen> {
  final TextEditingController _couponController = TextEditingController();
  bool _placing = false;

  @override
  void dispose() {
    _couponController.dispose();
    super.dispose();
  }

  Future<void> _placeOrder() async {
    if (_placing) return;
    final options = ref.read(checkoutControllerProvider);
    if (options.orderType == OrderType.delivery && options.addressId == null) {
      _toast('Please choose a delivery address first');
      return;
    }
    if (options.paymentMethod.isOnline &&
        !ref.read(razorpayServiceProvider).isConfigured) {
      _toast('Online payments are not configured. Choose Cash on Delivery.');
      return;
    }

    setState(() => _placing = true);
    try {
      final created =
          await ref.read(checkoutControllerProvider.notifier).placeOrder();
      final payment = ref.read(paymentControllerProvider.notifier);
      await payment.pay(created);

      if (!mounted) return;
      ref.invalidate(cartControllerProvider);
      context.go(AppRoutes.orderStatus(created.orderId));
    } on AppException catch (error) {
      _toast(error.message);
    } on Exception catch (error) {
      _toast(AppException.friendly(error));
    } finally {
      if (mounted) setState(() => _placing = false);
    }
  }

  void _toast(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cartAsync = ref.watch(cartControllerProvider);
    final options = ref.watch(checkoutControllerProvider);
    final addresses = ref.watch(addressesControllerProvider);
    final previewAsync = ref.watch(checkoutPreviewProvider);
    final razorpayConfigured =
        ref.watch(razorpayServiceProvider).isConfigured;

    return Scaffold(
      appBar: AppBar(title: const Text('Checkout')),
      body: cartAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => ErrorView(error: error),
        data: (cart) {
          if (cart.isEmpty) {
            return const EmptyState(
              icon: Icons.shopping_cart_outlined,
              title: 'Nothing to checkout',
              subtitle: 'Your cart is empty.',
            );
          }
          return _buildCheckout(
            itemCount: cart.items.length,
            options: options,
            addresses: addresses,
            previewAsync: previewAsync,
            razorpayConfigured: razorpayConfigured,
          );
        },
      ),
      bottomNavigationBar: previewAsync.when(
        loading: () =>
            const _PlaceOrderBar(total: null, busy: false, onPlaceOrder: null),
        error: (error, _) => _PlaceOrderBar(
          total: null,
          busy: _placing,
          onPlaceOrder: _placeOrder,
          error: AppException.friendly(error),
        ),
        data: (preview) => _PlaceOrderBar(
          total: preview.total,
          busy: _placing,
          onPlaceOrder: _placeOrder,
        ),
      ),
    );
  }

  Widget _buildCheckout({
    required int itemCount,
    required CheckoutState options,
    required AsyncValue<List<Address>> addresses,
    required AsyncValue<OrderPreview> previewAsync,
    required bool razorpayConfigured,
  }) {
    ref.listen(addressesControllerProvider, (previous, next) {
      final list = next.valueOrNull;
      if (list != null && list.isNotEmpty) {
        final currentOptions = ref.read(checkoutControllerProvider);
        if (currentOptions.addressId == null) {
          final fallback = list.firstWhere(
              (address) => address.isDefault,
              orElse: () => list.first);
          ref
              .read(checkoutControllerProvider.notifier)
              .setAddressId(fallback.id);
        }
      }
    });

    Address? selectedAddress;
    for (final address in addresses.valueOrNull ?? const <Address>[]) {
      if (address.id == options.addressId) {
        selectedAddress = address;
        break;
      }
    }

    return RefreshIndicator(
      onRefresh: () async => ref.invalidate(checkoutPreviewProvider),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        children: [
          const _SectionTitle('Fulfilment'),
          SegmentedButton<OrderType>(
            segments: const [
              ButtonSegment(
                value: OrderType.delivery,
                icon: Icon(Icons.delivery_dining_rounded),
                label: Text('Delivery'),
              ),
              ButtonSegment(
                value: OrderType.pickup,
                icon: Icon(Icons.storefront_rounded),
                label: Text('Pickup'),
              ),
            ],
            selected: {options.orderType},
            onSelectionChanged: (selection) => ref
                .read(checkoutControllerProvider.notifier)
                .setOrderType(selection.first),
          ),
          const SizedBox(height: 20),
          const _SectionTitle('Delivery address'),
          if (options.orderType == OrderType.delivery) ...[
            if (selectedAddress != null)
              _AddressCard(
                address: selectedAddress,
                onTap: () => _pickAddress(),
                onEdit: () => context.push(
                  AppRoutes.editAddress(selectedAddress!.id),
                  extra: selectedAddress,
                ),
              )
            else
              OutlinedButton.icon(
                onPressed: _pickAddress,
                icon: const Icon(Icons.add_location_alt_outlined),
                label: const Text('Add or choose delivery address'),
              ),
          ] else
            const _InfoLine(
              icon: Icons.storefront_rounded,
              text: 'You will pick this order up from the seller.',
            ),
          const SizedBox(height: 20),
          _SectionTitle('Items ($itemCount)'),
          previewAsync.maybeWhen(
            data: (preview) => Column(
              children: [
                for (final item in preview.items)
                  _ItemRow(
                    name: item.foodName,
                    quantity: item.quantity,
                    price: item.lineTotal,
                  ),
              ],
            ),
            orElse: () => const SizedBox.shrink(),
          ),
          const SizedBox(height: 20),
          const _SectionTitle('Coupon'),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _couponController,
                  textCapitalization: TextCapitalization.characters,
                  decoration: const InputDecoration(
                    hintText: 'Enter coupon code',
                    isDense: true,
                  ),
                  onSubmitted: (_) => _applyCoupon(),
                ),
              ),
              const SizedBox(width: 8),
              FilledButton.tonal(
                onPressed: _applyCoupon,
                child: const Text('Apply'),
              ),
            ],
          ),
          if (previewAsync.hasError)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.error.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.error_outline,
                        size: 18, color: AppColors.error),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        AppException.friendly(previewAsync.error!),
                        style: const TextStyle(
                            fontSize: 13, color: AppColors.error),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          const SizedBox(height: 20),
          const _SectionTitle('Bill'),
          previewAsync.when(
            loading: () => const LinearProgressIndicator(),
            error: (_, __) => const SizedBox.shrink(),
            data: (preview) => Column(
              children: [
                _BillRow(
                    label: 'Subtotal',
                    value: Formatters.price(preview.subtotal)),
                if (options.orderType == OrderType.delivery)
                  _BillRow(
                    label: 'Delivery fee',
                    value: options.addressId == null
                        ? 'Select address'
                        : Formatters.price(preview.deliveryFee),
                  ),
                if (preview.discount > 0)
                  _BillRow(
                    label: 'Coupon discount',
                    value: '-${Formatters.price(preview.discount)}',
                    valueColor: AppColors.success,
                  ),
                const Divider(height: 20),
                _BillRow(
                    label: 'Total',
                    value: Formatters.price(preview.total),
                    bold: true),
              ],
            ),
          ),
          const SizedBox(height: 20),
          const _SectionTitle('Payment'),
          _PaymentOption(
            value: PaymentMethod.upi,
            groupValue: options.paymentMethod,
            enabled: razorpayConfigured,
            title: 'Pay online',
            subtitle: razorpayConfigured
                ? 'UPI, cards and net banking via Razorpay'
                : 'Needs RAZORPAY_KEY_ID (configure at build time)',
            icon: Icons.account_balance_wallet_outlined,
            onChanged: (value) => ref
                .read(checkoutControllerProvider.notifier)
                .setPaymentMethod(value),
          ),
          _PaymentOption(
            value: PaymentMethod.cashOnDelivery,
            groupValue: options.paymentMethod,
            enabled: options.orderType == OrderType.delivery,
            title: 'Cash on Delivery',
            subtitle: options.orderType == OrderType.delivery
                ? 'Pay when your order arrives'
                : 'Only available for delivery orders',
            icon: Icons.payments_outlined,
            onChanged: (value) => ref
                .read(checkoutControllerProvider.notifier)
                .setPaymentMethod(value),
          ),
        ],
      ),
    );
  }

  void _applyCoupon() {
    ref
        .read(checkoutControllerProvider.notifier)
        .setCouponCode(_couponController.text.trim());
  }

  Future<void> _pickAddress() async {
    final selected = await context.push<Address>(AppRoutes.addresses, extra: true);
    if (selected != null) {
      ref
          .read(checkoutControllerProvider.notifier)
          .setAddressId(selected.id);
    }
  }
}

class ErrorView extends StatelessWidget {
  const ErrorView({super.key, required this.error});

  final Object error;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Text(
          AppException.friendly(error),
          textAlign: TextAlign.center,
          style: const TextStyle(color: AppColors.textSecondary),
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.title);

  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Text(
        title,
        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
      ),
    );
  }
}

class _InfoLine extends StatelessWidget {
  const _InfoLine({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 18, color: AppColors.textSecondary),
        const SizedBox(width: 8),
        Expanded(
          child: Text(text,
              style: const TextStyle(color: AppColors.textSecondary)),
        ),
      ],
    );
  }
}

class _AddressCard extends StatelessWidget {
  const _AddressCard({
    required this.address,
    required this.onTap,
    required this.onEdit,
  });

  final Address address;
  final VoidCallback onTap;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              const Icon(Icons.location_on_outlined, color: AppColors.primary),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          address.label,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        if (address.isDefault) ...[
                          const SizedBox(width: 6),
                          const Chip(
                            label: Text('Default'),
                            visualDensity: VisualDensity.compact,
                            materialTapTargetSize:
                                MaterialTapTargetSize.shrinkWrap,
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      address.fullLine,
                      style: const TextStyle(
                          fontSize: 13, color: AppColors.textSecondary),
                    ),
                  ],
                ),
              ),
              IconButton(
                icon: const Icon(Icons.edit_outlined, size: 20),
                onPressed: onEdit,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ItemRow extends StatelessWidget {
  const _ItemRow({
    required this.name,
    required this.quantity,
    required this.price,
  });

  final String name;
  final int quantity;
  final double price;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Text('$quantity ×',
              style: const TextStyle(fontWeight: FontWeight.w700)),
          const SizedBox(width: 8),
          Expanded(
            child: Text(name,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: AppColors.textSecondary)),
          ),
          Text(Formatters.price(price)),
        ],
      ),
    );
  }
}

class _BillRow extends StatelessWidget {
  const _BillRow({
    required this.label,
    required this.value,
    this.valueColor,
    this.bold = false,
  });

  final String label;
  final String value;
  final Color? valueColor;
  final bool bold;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
                color: AppColors.textSecondary,
                fontWeight: bold ? FontWeight.w800 : FontWeight.w400,
                fontSize: bold ? 16 : 14),
          ),
          Text(
            value,
            style: TextStyle(
              color: valueColor ?? AppColors.textPrimary,
              fontWeight: bold ? FontWeight.w800 : FontWeight.w600,
              fontSize: bold ? 16 : 14,
            ),
          ),
        ],
      ),
    );
  }
}

class _PlaceOrderBar extends StatelessWidget {
  const _PlaceOrderBar({
    required this.total,
    required this.busy,
    this.onPlaceOrder,
    this.error,
  });

  final double? total;
  final bool busy;
  final VoidCallback? onPlaceOrder;
  final String? error;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
        decoration: const BoxDecoration(
          color: AppColors.surface,
          border: Border(top: BorderSide(color: AppColors.divider)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (error != null) ...[
              Row(
                children: [
                  const Icon(Icons.error_outline,
                      size: 16, color: AppColors.error),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      error!,
                      style: const TextStyle(
                          fontSize: 12, color: AppColors.error),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
            ],
            Row(
              children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Total',
                      style: TextStyle(
                          fontSize: 12, color: AppColors.textSecondary)),
                  Text(
                    total == null ? '—' : Formatters.price(total!),
                    style: const TextStyle(
                        fontSize: 18, fontWeight: FontWeight.w800),
                  ),
                ],
              ),
            ),
            Expanded(
              flex: 2,
              child: FilledButton(
                onPressed: busy ? null : onPlaceOrder,
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(48),
                ),
                child: busy
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Place Order'),
              ),
            ),
            ],
          ),
          ],
        ),
      ),
    );
  }
}

class _PaymentOption extends StatelessWidget {
  const _PaymentOption({
    required this.value,
    required this.groupValue,
    required this.enabled,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.onChanged,
  });

  final PaymentMethod value;
  final PaymentMethod groupValue;
  final bool enabled;
  final String title;
  final String subtitle;
  final IconData icon;
  final ValueChanged<PaymentMethod> onChanged;

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: enabled ? 1 : 0.5,
      child: RadioListTile<PaymentMethod>(
        value: value,
        groupValue: groupValue,
        onChanged: enabled ? (v) { if (v != null) onChanged(v); } : null,
        title: Text(title),
        subtitle: Text(subtitle),
        secondary: Icon(icon),
      ),
    );
  }
}
