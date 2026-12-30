import '../domain/business_profile.dart';

enum BusinessStatus { initial, loading, ready, saving, saved, failure }

class BusinessState {
  final BusinessStatus status;
  final BusinessProfile? profile;
  final bool logoBusy;
  final String? error;
  const BusinessState({
    this.status = BusinessStatus.initial,
    this.profile,
    this.logoBusy = false,
    this.error,
  });
}
