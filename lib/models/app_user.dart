import 'package:equatable/equatable.dart';

import 'profile.dart';
import 'user_role.dart';

/// Authenticated application user: Supabase auth user + `profiles` row.
class AppUser extends Equatable {
  const AppUser({
    required this.id,
    required this.role,
    this.email,
    this.phone,
    this.fullName,
    this.avatarUrl,
    this.profile,
  });

  final String id;
  final UserRole role;
  final String? email;
  final String? phone;
  final String? fullName;
  final String? avatarUrl;
  final Profile? profile;

  String get displayName =>
      fullName?.trim().isNotEmpty == true ? fullName! : (email ?? 'User');

  factory AppUser.fromProfile(Profile profile) {
    return AppUser(
      id: profile.id,
      role: profile.role,
      email: profile.email,
      phone: profile.phone,
      fullName: profile.fullName,
      avatarUrl: profile.avatarUrl,
      profile: profile,
    );
  }

  AppUser copyWith({Profile? profile}) {
    return AppUser(
      id: id,
      role: profile?.role ?? role,
      email: profile?.email ?? email,
      phone: profile?.phone ?? phone,
      fullName: profile?.fullName ?? fullName,
      avatarUrl: profile?.avatarUrl ?? avatarUrl,
      profile: profile ?? this.profile,
    );
  }

  @override
  List<Object?> get props =>
      [id, role, email, phone, fullName, avatarUrl, profile];
}
