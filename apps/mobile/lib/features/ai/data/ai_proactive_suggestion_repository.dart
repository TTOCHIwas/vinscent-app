import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/config/app_config.dart';
import '../application/ai_current_location_service.dart';
import 'ai_proactive_suggestion.dart';

final aiProactiveSuggestionRepositoryProvider =
    Provider<AiProactiveSuggestionRepository>(
      (ref) => const SupabaseAiProactiveSuggestionRepository(),
    );

Map<String, double> suggestionLocationBody(AiCurrentLocation? location) {
  if (location == null ||
      !location.latitude.isFinite ||
      location.latitude.abs() > 90 ||
      !location.longitude.isFinite ||
      location.longitude.abs() > 180) {
    return const {};
  }
  return {
    'latitude': (location.latitude * 100).round() / 100,
    'longitude': (location.longitude * 100).round() / 100,
  };
}

abstract interface class AiProactiveSuggestionRepository {
  Future<AiProactiveSuggestion> generate({
    required AiCurrentLocation? location,
  });

  Future<bool> claimImpression({
    required String contextDate,
    required String sessionId,
  });
}

class SupabaseAiProactiveSuggestionRepository
    implements AiProactiveSuggestionRepository {
  const SupabaseAiProactiveSuggestionRepository();

  static const requestTimeout = Duration(seconds: 45);

  @override
  Future<AiProactiveSuggestion> generate({
    required AiCurrentLocation? location,
  }) async {
    if (!AppConfig.isSupabaseConfigured) {
      throw const AiProactiveSuggestionException(
        AiProactiveSuggestionFailureReason.configMissing,
      );
    }

    try {
      final response = await Supabase.instance.client.functions
          .invoke(
            'generate-ai-proactive-suggestion',
            body: suggestionLocationBody(location),
          )
          .timeout(requestTimeout);
      final data = response.data;
      if (data is Map<String, dynamic>) {
        return AiProactiveSuggestion.fromJson(data);
      }
      if (data is Map) {
        return AiProactiveSuggestion.fromJson(Map<String, dynamic>.from(data));
      }
      throw const FormatException('Invalid proactive suggestion');
    } on TimeoutException {
      throw const AiProactiveSuggestionException(
        AiProactiveSuggestionFailureReason.requestTimeout,
      );
    } on FunctionException {
      throw const AiProactiveSuggestionException(
        AiProactiveSuggestionFailureReason.functionRequestFailed,
      );
    } on FormatException {
      throw const AiProactiveSuggestionException(
        AiProactiveSuggestionFailureReason.invalidResponse,
      );
    }
  }

  @override
  Future<bool> claimImpression({
    required String contextDate,
    required String sessionId,
  }) async {
    if (!AppConfig.isSupabaseConfigured) {
      throw const AiProactiveSuggestionException(
        AiProactiveSuggestionFailureReason.configMissing,
      );
    }

    try {
      final data = await Supabase.instance.client
          .rpc(
            'claim_my_ai_proactive_suggestion_impression',
            params: {
              'requested_context_date': contextDate,
              'requested_session_id': sessionId,
            },
          )
          .timeout(AppConfig.supabaseRpcTimeout);
      if (data is bool) {
        return data;
      }
      throw const FormatException('Invalid proactive impression claim');
    } on TimeoutException {
      throw const AiProactiveSuggestionException(
        AiProactiveSuggestionFailureReason.requestTimeout,
      );
    } on PostgrestException {
      throw const AiProactiveSuggestionException(
        AiProactiveSuggestionFailureReason.rpcRequestFailed,
      );
    } on FormatException {
      throw const AiProactiveSuggestionException(
        AiProactiveSuggestionFailureReason.invalidResponse,
      );
    }
  }
}

enum AiProactiveSuggestionFailureReason {
  configMissing,
  requestTimeout,
  functionRequestFailed,
  rpcRequestFailed,
  invalidResponse,
  unknown,
}

class AiProactiveSuggestionException implements Exception {
  const AiProactiveSuggestionException([
    this.reason = AiProactiveSuggestionFailureReason.unknown,
  ]);

  final AiProactiveSuggestionFailureReason reason;

  @override
  String toString() => reason.name;
}
