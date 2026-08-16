import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/errors/app_exception.dart';
import '../../models/seller_draft.dart';
import '../../state/seller/seller_controller.dart';
import '../../widgets/common/primary_button.dart';

/// First-time setup for a seller who has no shop record yet.
class SellerSetupScreen extends ConsumerStatefulWidget {
  const SellerSetupScreen({super.key});

  @override
  ConsumerState<SellerSetupScreen> createState() => _SellerSetupScreenState();
}

class _SellerSetupScreenState extends ConsumerState<SellerSetupScreen> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _shopName;
  late final TextEditingController _description;
  late final TextEditingController _phone;
  late final TextEditingController _addressLine;
  late final TextEditingController _city;
  late final TextEditingController _state;
  late final TextEditingController _pincode;
  late final TextEditingController _fssai;
  bool _saving = false;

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

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      final draft = SellerDraft(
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
        fssaiLicenseNumber:
            _fssai.text.trim().isEmpty ? null : _fssai.text.trim(),
      );
      await ref.read(sellerProvider.notifier).createSeller(draft);
      // Dashboard switches to the tabbed layout automatically.
    } on AppException catch (error) {
      _toast(error.message);
    } catch (_) {
      _toast('Could not save your shop. Try again.');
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
    return Scaffold(
      appBar: AppBar(title: const Text('Set up your shop')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(
              'Welcome, seller!',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                color: Theme.of(context).colorScheme.onSurface,
              ),
            ),
            const SizedBox(height: 4),
            const Text(
              'Add your kitchen details. Our team will verify them before '
              'your food goes live.',
              style: TextStyle(color: Colors.grey),
            ),
            const SizedBox(height: 20),
            TextFormField(
              controller: _shopName,
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(
                labelText: 'Shop name *',
                border: OutlineInputBorder(),
              ),
              validator: (value) => (value == null || value.trim().isEmpty)
                  ? 'Enter your shop name'
                  : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _description,
              maxLines: 3,
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(
                labelText: 'About your kitchen',
                hintText: 'Cuisine, specialities, timings…',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _phone,
              keyboardType: TextInputType.phone,
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(
                labelText: 'Phone',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _addressLine,
              maxLines: 2,
              textInputAction: TextInputAction.next,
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
                    textInputAction: TextInputAction.next,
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
                    textInputAction: TextInputAction.next,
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
            const SizedBox(height: 12),
            TextFormField(
              controller: _fssai,
              textInputAction: TextInputAction.done,
              onFieldSubmitted: (_) => _save(),
              decoration: const InputDecoration(
                labelText: 'FSSAI licence number (optional)',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 20),
            PrimaryButton(
              label: _saving ? 'Saving…' : 'Save shop',
              onPressed: _saving ? null : _save,
              loading: _saving,
            ),
          ],
        ),
      ),
    );
  }
}
