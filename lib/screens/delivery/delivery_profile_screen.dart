import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/errors/app_exception.dart';
import '../../models/delivery_partner.dart';
import '../../state/auth/auth_state.dart';
import '../../state/delivery/delivery_controller.dart';
import '../../state/providers.dart';
import '../../utils/formatters.dart';
import '../../widgets/common/primary_button.dart';

/// Partner profile: earnings summary, vehicle details and sign out.
class DeliveryProfileScreen extends ConsumerStatefulWidget {
  const DeliveryProfileScreen({super.key});

  @override
  ConsumerState<DeliveryProfileScreen> createState() =>
      _DeliveryProfileScreenState();
}

class _DeliveryProfileScreenState extends ConsumerState<DeliveryProfileScreen> {
  late final TextEditingController _vehicleType;
  late final TextEditingController _vehicleNumber;
  late final TextEditingController _license;
  bool _saving = false;
  bool _loaded = false;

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

  void _prefill(DeliveryPartner? partner) {
    if (_loaded || partner == null) return;
    _vehicleType.text = partner.vehicleType ?? '';
    _vehicleNumber.text = partner.vehicleNumber ?? '';
    _license.text = partner.drivingLicenseNumber ?? '';
    _loaded = true;
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    try {
      await ref.read(deliveryPartnerProvider.notifier).updatePartner(
            DeliveryPartnerDraft(
              vehicleType: _vehicleType.text.trim(),
              vehicleNumber: _vehicleNumber.text.trim(),
              drivingLicenseNumber:
                  _license.text.trim().isEmpty ? null : _license.text.trim(),
            ),
          );
      _toast('Profile saved');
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
    final partner = ref.watch(deliveryPartnerProvider).valueOrNull;
    final auth = ref.watch(authControllerProvider).valueOrNull;
    final email = auth is AuthAuthenticated ? auth.user.email : null;
    final earningsAsync = ref.watch(deliveryEarningsProvider);
    _prefill(partner);

    return Scaffold(
      appBar: AppBar(title: const Text('My profile')),
      body: partner == null
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Center(
                  child: CircleAvatar(
                    radius: 36,
                    child: Icon(
                      partner.isOnline
                          ? Icons.delivery_dining
                          : Icons.delivery_dining_outlined,
                      size: 34,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Center(
                  child: Text(
                    email ?? 'Delivery partner',
                    style: const TextStyle(
                        fontSize: 16, fontWeight: FontWeight.w800),
                  ),
                ),
                const SizedBox(height: 4),
                Center(
                  child: Text(
                    partner.isVerified
                        ? 'Verified partner'
                        : 'Profile pending verification',
                    style: const TextStyle(
                        fontSize: 13, color: Colors.grey),
                  ),
                ),
                const SizedBox(height: 20),

                earningsAsync.when(
                  loading: () => const SizedBox(
                    height: 90,
                    child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
                  ),
                  error: (_, __) => const SizedBox.shrink(),
                  data: (earnings) => Row(
                    children: [
                      _StatCard(
                        label: 'Trips',
                        value: '${earnings.totalTrips}',
                      ),
                      const SizedBox(width: 10),
                      _StatCard(
                        label: 'Completed',
                        value: '${earnings.completedCount}',
                      ),
                      const SizedBox(width: 10),
                      _StatCard(
                        label: 'Earned',
                        value: Formatters.price(earnings.totalEarned),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 24),
                const Text('Vehicle',
                    style:
                        TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _vehicleType,
                  decoration: const InputDecoration(
                    labelText: 'Vehicle type',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _vehicleNumber,
                  textCapitalization: TextCapitalization.characters,
                  decoration: const InputDecoration(
                    labelText: 'Vehicle number',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _license,
                  textCapitalization: TextCapitalization.characters,
                  inputFormatters: [LengthLimitingTextInputFormatter(20)],
                  decoration: const InputDecoration(
                    labelText: 'Driving licence number',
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
                  onPressed: () =>
                      ref.read(authControllerProvider.notifier).signOut(),
                  style: OutlinedButton.styleFrom(foregroundColor: Colors.red),
                  icon: const Icon(Icons.logout),
                  label: const Text('Sign out'),
                ),
              ],
            ),
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          color: const Color(0xFFF7F7F9),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          children: [
            Text(
              value,
              style: const TextStyle(
                  fontSize: 18, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: const TextStyle(
                  fontSize: 12, color: Color(0xFF6B7280)),
            ),
          ],
        ),
      ),
    );
  }
}
