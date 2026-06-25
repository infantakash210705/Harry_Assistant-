// lib/features/auth/domain/entities/user.dart
import 'package:equatable/equatable.dart';

class HarryUser extends Equatable {
  final String id;
  final String email;
  final String? displayName;
  final String? avatarUrl;
  final bool onboardingCompleted;
  final DateTime createdAt;

  const HarryUser({
    required this.id,
    required this.email,
    this.displayName,
    this.avatarUrl,
    this.onboardingCompleted = false,
    required this.createdAt,
  });

  @override
  List<Object?> get props => [id, email, displayName, onboardingCompleted];
}