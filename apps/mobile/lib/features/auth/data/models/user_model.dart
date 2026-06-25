// lib/features/auth/data/models/user_model.dart
import 'package:supabase_flutter/supabase_flutter.dart' as sb;
import '../../domain/entities/user.dart';

/// Data-layer representation of a user. Knows how to serialize to/from
/// JSON (for caching) and how to convert to/from Supabase's [sb.User]
/// and Harry's plain domain entity [HarryUser].
///
/// Keeping this separate from [HarryUser] means the domain layer never
/// has a dependency on `supabase_flutter` or JSON shape — only the data
/// layer does.
class UserModel extends HarryUser {
  const UserModel({
    required super.id,
    required super.email,
    super.displayName,
    super.avatarUrl,
    super.onboardingCompleted,
    required super.createdAt,
    this.timezone,
    this.harryPersona,
  });

  final String? timezone;
  final String? harryPersona;

  /// Builds a [UserModel] from Supabase's raw auth [sb.User] object.
  /// `onboarding_completed` lives in `user_metadata` (set via the
  /// `/auth/onboarding` endpoint and mirrored to Supabase user metadata).
  factory UserModel.fromSupabaseUser(sb.User user) {
    final metadata = user.userMetadata ?? {};
    return UserModel(
      id: user.id,
      email: user.email ?? '',
      displayName: metadata['full_name'] as String? ??
          metadata['display_name'] as String?,
      avatarUrl: metadata['avatar_url'] as String?,
      onboardingCompleted: metadata['onboarding_completed'] as bool? ?? false,
      createdAt: DateTime.tryParse(user.createdAt) ?? DateTime.now(),
      timezone: metadata['timezone'] as String?,
      harryPersona: metadata['harry_persona'] as String?,
    );
  }

  /// Builds a [UserModel] from the backend's `/auth/profile` JSON response
  /// (the `profiles` table row, optionally joined with `user_preferences`).
  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      id: json['id'] as String,
      email: json['email'] as String? ?? '',
      displayName: json['display_name'] as String?,
      avatarUrl: json['avatar_url'] as String?,
      onboardingCompleted: json['onboarding_completed'] as bool? ?? false,
      createdAt: DateTime.tryParse(json['created_at'] as String? ?? '') ??
          DateTime.now(),
      timezone: json['timezone'] as String?,
      harryPersona: json['harry_persona'] as String?,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'email': email,
        'display_name': displayName,
        'avatar_url': avatarUrl,
        'onboarding_completed': onboardingCompleted,
        'created_at': createdAt.toIso8601String(),
        'timezone': timezone,
        'harry_persona': harryPersona,
      };

  /// Converts this data model into the plain domain entity used by
  /// BLoCs and use-cases.
  HarryUser toEntity() => HarryUser(
        id: id,
        email: email,
        displayName: displayName,
        avatarUrl: avatarUrl,
        onboardingCompleted: onboardingCompleted,
        createdAt: createdAt,
      );

  UserModel copyWith({
    String? id,
    String? email,
    String? displayName,
    String? avatarUrl,
    bool? onboardingCompleted,
    DateTime? createdAt,
    String? timezone,
    String? harryPersona,
  }) {
    return UserModel(
      id: id ?? this.id,
      email: email ?? this.email,
      displayName: displayName ?? this.displayName,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      onboardingCompleted: onboardingCompleted ?? this.onboardingCompleted,
      createdAt: createdAt ?? this.createdAt,
      timezone: timezone ?? this.timezone,
      harryPersona: harryPersona ?? this.harryPersona,
    );
  }
}