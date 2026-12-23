import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme.dart';
import '../../core/validators.dart';
import '../../models/user.dart';
import '../../providers/auth_provider.dart';
import '../../providers/basket_provider.dart';
import '../../providers/orders_provider.dart';
import '../../providers/service_providers.dart';
import '../../services/api_client.dart';
import '../../widgets/app_text_field.dart';
import '../../widgets/common.dart';
import '../../widgets/network_image.dart';
import '../../widgets/primary_button.dart';

class CheckoutScreen extends ConsumerStatefulWidget {
  const CheckoutScreen({super.key});

  @override
  ConsumerState<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends ConsumerState<CheckoutScreen> {
  final _formKey = GlobalKey<FormState>();
  final _phoneController = TextEditingController();
  final _addressController = TextEditingController();

  bool _placing = false;
  bool _saveToProfile = false;

  /// "Place order" stays disabled until both delivery fields are valid.
  bool _detailsValid = false;
  String? _prefilledForId;

  @override
  void initState() {
    super.initState();
    _phoneController.addListener(_updateValidity);
    _addressController.addListener(_updateValidity);
  }

  @override
  void dispose() {
    _phoneController.removeListener(_updateValidity);
    _addressController.removeListener(_updateValidity);
    _phoneController.dispose();
    _addressController.dispose();
    super.dispose();
  }

  void _updateValidity() {
    final valid = phoneValidator(_phoneController.text) == null &&
        addressValidator(_addressController.text) == null;
    if (valid != _detailsValid) {
      setState(() => _detailsValid = valid);
    }
  }

  /// Prefills phone + address from the profile, once per signed-in user.
  void _prefillFromProfile(AppUser? user) {
    if (user == null || _prefilledForId == user.id) return;
    _prefilledForId = user.id;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _phoneController.text = user.phone;
      _addressController.text = user.address;
    });
  }

  Future<void> _placeOrder() async {
    final items = ref.read(basketProvider);
    if (items.isEmpty) {
      _showMessage('Your basket is empty.');
      return;
    }
    if (_placing) return;

    final auth = ref.read(authProvider);
    if (auth.isLoading) return;

    final user = auth.value?.user;

    // Basket works without login — placing an order does not.
    if (user == null) {
      await _askSignIn();
      return;
    }

    // Show inline errors under invalid fields before sending anything.
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final phone = _phoneController.text.trim();
    final address = _addressController.text.trim();

    setState(() => _placing = true);
    try {
      // Optional: keep these details for the next order.
      if (_saveToProfile) {
        final error = await ref.read(authProvider.notifier).saveDeliveryDetails(
              phone: phone,
              address: address,
            );
        if (error != null) {
          if (mounted) _showMessage(error);
          return;
        }
      }

      final order = await ref.read(orderServiceProvider).placeOrder(
            items: items,
            phone: phone,
            address: address,
          );

      ref.read(lastOrderProvider.notifier).state = order;
      ref.invalidate(ordersProvider);
      ref.read(basketProvider.notifier).clear();

      if (!mounted) return;
      context.go('/order-confirmed');
    } catch (error) {
      if (!mounted) return;

      if (ApiClient.codeOf(error) == 'MISSING_DELIVERY_DETAILS') {
        await _askDeliveryDetails();
      } else if (error is DioException && error.response?.statusCode == 401) {
        await _askSignIn(message: 'Your session has expired. Sign in again.');
      } else {
        _showMessage(ApiClient.messageOf(error));
      }
    } finally {
      if (mounted) setState(() => _placing = false);
    }
  }

  Future<void> _askSignIn({String? message}) => showDialog<void>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          backgroundColor: AppColors.surface,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: const Text('Sign in to continue',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
          content: Text(
            message ??
                'Your basket is saved. Sign in to place your order.',
            style: const TextStyle(
              fontSize: 14,
              color: AppColors.textSecondary,
              height: 1.4,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Not now',
                  style: TextStyle(color: AppColors.textSecondary)),
            ),
            FilledButton(
              onPressed: () {
                Navigator.of(dialogContext).pop();
                context.push('/sign-in?from=/checkout');
              },
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.primary,
                minimumSize: const Size(110, 44),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10)),
              ),
              child: const Text('Sign in',
                  style: TextStyle(
                      color: Colors.white,
                      fontSize: 14,
                      fontWeight: FontWeight.w600)),
            ),
          ],
        ),
      );

  Future<void> _askDeliveryDetails() => showDialog<void>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          backgroundColor: AppColors.surface,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: const Text('Add your delivery details',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
          content: const Text(
            'Enter your phone number and delivery address above '
            'before placing this order.',
            style: TextStyle(
              fontSize: 14,
              color: AppColors.textSecondary,
              height: 1.4,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Close',
                  style: TextStyle(color: AppColors.textSecondary)),
            ),
          ],
        ),
      );

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final items = ref.watch(basketProvider);
    final count = ref.watch(basketCountProvider);
    final subtotal = ref.watch(basketSubtotalProvider);
    final auth = ref.watch(authProvider);

    _prefillFromProfile(auth.value?.user);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        automaticallyImplyLeading: false,
        toolbarHeight: 52,
        titleSpacing: 4,
        title: Row(
          children: [
            IconButton(
              onPressed: () => context.pop(),
              icon: const Icon(Icons.arrow_back_ios_new, size: 18),
            ),
            const Text(
              'Checkout',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: AppColors.textPrimary,
              ),
            ),
          ],
        ),
      ),
      body: items.isEmpty
          ? EmptyView(
              icon: Icons.shopping_basket_outlined,
              title: 'Your basket is empty',
              subtitle: 'Add a drink before checking out.',
              actionLabel: 'Back to home',
              onAction: () => context.go('/'),
            )
          : Column(
              children: [
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                    children: [
                      const Text(
                        'Checkout',
                        style: TextStyle(
                          fontSize: 26,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                          letterSpacing: -0.5,
                        ),
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'Review your order before placing it.',
                        style: TextStyle(
                          fontSize: 14,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 20),

                      // ---------- Delivery details card ----------
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Form(
                          key: _formKey,
                          autovalidateMode:
                              AutovalidateMode.onUserInteraction,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Delivery details',
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                              const SizedBox(height: 4),
                              const Text(
                                'Pre-filled from your profile — edit them for '
                                'this order if you need to.',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: AppColors.textSecondary,
                                  height: 1.4,
                                ),
                              ),
                              const SizedBox(height: 14),
                              AppTextField(
                                label: 'Phone number',
                                controller: _phoneController,
                                hint: 'Enter your phone number',
                                prefixIcon: Icons.call_outlined,
                                keyboardType: TextInputType.phone,
                                textInputAction: TextInputAction.next,
                                autofillHints: const [
                                  AutofillHints.telephoneNumber
                                ],
                                validator: (value) =>
                                    phoneValidator(value ?? ''),
                              ),
                              const SizedBox(height: 16),
                              AppTextField(
                                label: 'Delivery address',
                                controller: _addressController,
                                hint: 'Enter a delivery address',
                                prefixIcon: Icons.location_on_outlined,
                                textInputAction: TextInputAction.done,
                                maxLines: 2,
                                validator: (value) =>
                                    addressValidator(value ?? ''),
                              ),
                              const SizedBox(height: 6),
                              Row(
                                children: [
                                  Checkbox(
                                    value: _saveToProfile,
                                    activeColor: AppColors.primary,
                                    onChanged: (value) => setState(
                                      () => _saveToProfile = value ?? false,
                                    ),
                                  ),
                                  Expanded(
                                    child: GestureDetector(
                                      onTap: () => setState(
                                        () => _saveToProfile =
                                            !_saveToProfile,
                                      ),
                                      child: const Text(
                                        'Save these details to my profile',
                                        style: TextStyle(
                                          fontSize: 13.5,
                                          color: AppColors.textPrimary,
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

                      const SizedBox(height: 16),

                      // Payment note card
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: const Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Pickup with our delivery',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            SizedBox(height: 5),
                            Text(
                              'Pay with delivery when you pick up your order.',
                              style: TextStyle(
                                fontSize: 13,
                                color: AppColors.textSecondary,
                                height: 1.4,
                              ),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 26),
                      SectionHeader(
                        title: 'Order summary',
                        trailing: CountBadge(label: '$count items'),
                      ),

                      // Summary card
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Column(
                          children: [
                            for (var i = 0; i < items.length; i++) ...[
                              if (i > 0) const SizedBox(height: 14),
                              Row(
                                children: [
                                  AppNetworkImage(
                                    url: items[i].product.imageUrl,
                                    width: 40,
                                    height: 40,
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          items[i].product.name,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            fontSize: 14,
                                            fontWeight: FontWeight.w600,
                                            color: AppColors.textPrimary,
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          'Qty ${items[i].qty}',
                                          style: const TextStyle(
                                            fontSize: 12,
                                            color: AppColors.textSecondary,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Text(
                                    '\$${items[i].lineTotal.toStringAsFixed(2)}',
                                    style: const TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.textPrimary,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                            const SizedBox(height: 16),
                            const Divider(height: 1),
                            const SizedBox(height: 14),
                            Row(
                              mainAxisAlignment:
                                  MainAxisAlignment.spaceBetween,
                              children: [
                                const Text(
                                  'Total',
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                                Text(
                                  '\$${subtotal.toStringAsFixed(2)}',
                                  style: const TextStyle(
                                    fontSize: 20,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),

                      if (auth.isLoading) ...[
                        const SizedBox(height: 16),
                        const Center(
                          child: Text(
                            'Checking your session…',
                            style: TextStyle(
                              fontSize: 13,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),

                // ---------- Bottom CTA ----------
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 18),
                  decoration: const BoxDecoration(
                    color: AppColors.surface,
                    border:
                        Border(top: BorderSide(color: AppColors.border)),
                  ),
                  child: PrimaryButton(
                    label:
                        'Place order - \$${subtotal.toStringAsFixed(2)}',
                    loading: _placing,
                    // Disabled until phone + address are both valid.
                    onPressed: _detailsValid ? _placeOrder : null,
                  ),
                ),
              ],
            ),
    );
  }
}
