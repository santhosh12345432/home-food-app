import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/errors/app_exception.dart';
import '../../models/seller.dart';
import '../../models/seller_draft.dart';
import '../../state/auth/auth_state.dart';
import '../../state/providers.dart';
import '../../state/seller/seller_controller.dart';
import '../../widgets/common/primary_button.dart';

/// View and edit the seller's shop details, plus sign out.
class SellerShopScreen extends ConsumerStatefulWidget {
  const SellerShopScreen({super.key});

  @override
  ConsumerState<SellerShopScreen> createState() => _SellerShopScreenState();
}

class _SellerShopScreenState extends ConsumerState<SellerShopScreen> {
  late final TextEditingController _shopName;
  late final TextEditingController _description;
  late final TextEditingController _phone;
  late final TextEditingController _addressLine;
  late final TextEditingController _city;
  late final TextEditingController _state;
  late final TextEditingController _pincode;
  late final TextEditingController _fssai;
  bool _saving = false;
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    _shopName = TextEditingController();
    _description = TextEditingController();
    _phone = TextEditingController();
    _addressLine = TextEditingController();
    _city = TextEditingController();
    _state = TextEditingController();
    _pincode = TextEditingController();
    _fssai = TextEditingController();
  }

  @override
  void dispose() {
    _shopName.dispose();
    _description.dispose();
    _phone.dispose();
    _addressLine.dispose();
    _city.dispose();
    _state.dispose();
    _pincode.dispose();
    _fssai.dispose();
    super.dispose();
  }

  void _prefill(Seller? seller) {
    if (_loaded || seller == null) return;
    _shopName.text = seller.shopName;
    _description.text = seller.description ?? '';
    _phone.text = seller.phone ?? '';
    _addressLine.text = seller.addressLine ?? '';
    _city.text = seller.city ?? '';
    _state.text = seller.state ?? '';
    _pincode.text = seller.pincode ?? '';
    _fssai.text = seller.fssaiLicenseNumber ?? '';
    _loaded = true;
  }

  Future<void> _save() async {
    final seller = ref.read(sellerProvider).valueOrNull;
    if (seller == null) return;

    setState(() => _saving = true);
    try {
      await ref.read(sellerProvider.notifier).updateSeller(
            seller.id,
            SellerDraft(
            shopName: _shopName.text.trim(),
            description: _description.text.trim().isEmpty
                ? null
                : _description.text.trim(),
            phone: _phone.text.trim().isEmpty ? null : _phone.text.trim(),
            addressLine: _addressLine.text.trim().isEmpty
                ? null
                : _addressLine.text.trim(),
            city: _city.text.trim().isEmpty ? null : _city.text.trim(),
            state: _state.text.trim().isEmpty ? null : _state.text.trim(),
            pincode: _pincode.text.trim().isEmpty ? null : _pincode.text.trim(),
            fssaiLicenseNumber: _fssai.text.trim().isEmpty
                ? null
                : _fssai.text.trim(),
          ));
      _toast('Shop details saved');
    } on AppException catch (error) {
      _toast(error.message);
    } catch (_) {
      _toast('Could not save. Please try again.');
    } finally {
      if (mounted) setState(() => _saving = false);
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
    final seller = ref.watch(sellerProvider).valueOrNull;
    final auth = ref.watch(authControllerProvider).valueOrNull;
    final email = auth is AuthAuthenticated ? auth.user.email : null;
    _prefill(seller);

    return Scaffold(
      appBar: AppBar(title: const Text('My shop')),
      body: seller == null
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Center(
                  child: CircleAvatar(
                    radius: 36,
                    child: Text(
                      (seller.shopName.isNotEmpty
                              ? seller.shopName[0]
                              : 'S')
                          .toUpperCase(),
                      style: const TextStyle(
                          fontSize: 26, fontWeight: FontWeight.w800),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Center(
                  child: Text(
                    seller.shopName,
                    style: const TextStyle(
                        fontSize: 20, fontWeight: FontWeight.w800),
                  ),
                ),
                if (email != null)
                  Center(
                    child: Text(
                      email,
                      style: const TextStyle(color: Colors.grey),
                    ),
                  ),
                const SizedBox(height: 24),
                const Text('Shop details',
                    style:
                        TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _shopName,
                  decoration: const InputDecoration(
                    labelText: 'Shop name *',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _description,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'About your kitchen',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _phone,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(
                    labelText: 'Phone',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _addressLine,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'Shop address',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _city,
                        decoration: const InputDecoration(
                          labelText: 'City',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextFormField(
                        controller: _state,
                        decoration: const InputDecoration(
                          labelText: 'State',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _pincode,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  maxLength: 6,
                  decoration: const InputDecoration(
                    labelText: 'Pincode',
                    border: OutlineInputBorder(),
                  ),
                ),
                TextFormField(
                  controller: _fssai,
                  decoration: const InputDecoration(
                    labelText: 'FSSAI licence number',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 20),
                PrimaryButton(
                  label: _saving ? 'Saving…' : 'Save changes',
                  onPressed: _saving ? null : _save,
                  loading: _saving,
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: () => ref.read(authControllerProvider.notifier).signOut(),
                  style: OutlinedButton.styleFrom(foregroundColor: Colors.red),
                  icon: const Icon(Icons.logout),
                  label: const Text('Sign out'),
                ),
              ],
            ),
    );
  }
}
