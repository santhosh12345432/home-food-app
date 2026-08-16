import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/errors/app_exception.dart';
import '../../models/delivery_partner.dart';
import '../../state/delivery/delivery_controller.dart';
import '../../widgets/common/primary_button.dart';

/// First-time onboarding for a delivery partner.
class DeliverySetupScreen extends ConsumerStatefulWidget {
  const DeliverySetupScreen({super.key});

  @override
  ConsumerState<DeliverySetupScreen> createState() =>
      _DeliverySetupScreenState();
}

class _DeliverySetupScreenState extends ConsumerState<DeliverySetupScreen> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _vehicleType;
  late final TextEditingController _vehicleNumber;
  late final TextEditingController _license;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _vehicleType = TextEditingController();
    _vehicleNumber = TextEditingController();
    _license = TextEditingController();
  }

  @override
  void dispose() {
    _vehicleType.dispose();
    _vehicleNumber.dispose();
    _license.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      await ref.read(deliveryPartnerProvider.notifier).createPartner(
            DeliveryPartnerDraft(
              vehicleType: _vehicleType.text.trim(),
              vehicleNumber: _vehicleNumber.text.trim(),
              drivingLicenseNumber: _license.text.trim().isEmpty
                  ? null
                  : _license.text.trim(),
            ),
          );
      // Dashboard switches to the tabbed layout automatically.
    } on AppException catch (error) {
      _toast(error.message);
    } catch (_) {
      _toast('Could not save your profile. Try again.');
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
      appBar: AppBar(title: const Text('Join as delivery partner')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(
              'Welcome!',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                color: Theme.of(context).colorScheme.onSurface,
              ),
            ),
            const SizedBox(height: 4),
            const Text(
              'Add your vehicle and licence details to start delivering.',
              style: TextStyle(color: Colors.grey),
            ),
            const SizedBox(height: 20),
            TextFormField(
              controller: _vehicleType,
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(
                labelText: 'Vehicle type *',
                hintText: 'e.g. Bicycle, Scooter, Car',
                border: OutlineInputBorder(),
              ),
              validator: (value) => (value == null || value.trim().isEmpty)
                  ? 'Enter your vehicle type'
                  : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _vehicleNumber,
              textInputAction: TextInputAction.next,
              textCapitalization: TextCapitalization.characters,
              decoration: const InputDecoration(
                labelText: 'Vehicle number *',
                border: OutlineInputBorder(),
              ),
              validator: (value) => (value == null || value.trim().isEmpty)
                  ? 'Enter your vehicle number'
                  : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _license,
              textInputAction: TextInputAction.done,
              onFieldSubmitted: (_) => _save(),
              textCapitalization: TextCapitalization.characters,
              inputFormatters: [LengthLimitingTextInputFormatter(20)],
              decoration: const InputDecoration(
                labelText: 'Driving licence number (optional)',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 20),
            PrimaryButton(
              label: _saving ? 'Saving…' : 'Start delivering',
              onPressed: _saving ? null : _save,
              loading: _saving,
            ),
          ],
        ),
      ),
    );
  }
}
