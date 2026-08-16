import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/address.dart';
import '../providers.dart';

/// Owns the current user's saved addresses and all mutations.
class AddressesController extends AsyncNotifier<List<Address>> {
  @override
  Future<List<Address>> build() =>
      ref.watch(addressRepositoryProvider).fetchAddresses();

  Future<void> add(Address address) async {
    final repo = ref.read(addressRepositoryProvider);
    await repo.create(address);
    state = AsyncValue.data(await repo.fetchAddresses());
  }

  Future<void> edit(Address address) async {
    final repo = ref.read(addressRepositoryProvider);
    await repo.update(address);
    state = AsyncValue.data(await repo.fetchAddresses());
  }

  Future<void> remove(String id) async {
    final repo = ref.read(addressRepositoryProvider);
    await repo.delete(id);
    state = AsyncValue.data(await repo.fetchAddresses());
  }

  Future<void> setDefault(String id) async {
    final repo = ref.read(addressRepositoryProvider);
    await repo.setDefault(id);
    state = AsyncValue.data(await repo.fetchAddresses());
  }
}
