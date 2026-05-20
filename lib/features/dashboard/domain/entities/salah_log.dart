/// The five daily Islamic prayers in order.
enum WaqtName {
  fajr,
  dhuhr,
  asr,
  maghrib,
  isha;

  String get displayName {
    switch (this) {
      case WaqtName.fajr:
        return 'Fajr';
      case WaqtName.dhuhr:
        return 'Dhuhr';
      case WaqtName.asr:
        return 'Asr';
      case WaqtName.maghrib:
        return 'Maghrib';
      case WaqtName.isha:
        return 'Isha';
    }
  }

  static WaqtName fromString(String value) {
    return WaqtName.values.firstWhere(
      (e) => e.name == value.toLowerCase(),
      orElse: () => WaqtName.fajr,
    );
  }
}

/// Status of a single Salah log entry.
enum SalahStatus {
  unlogged,
  pending,
  verified;

  static SalahStatus fromString(String value) {
    switch (value.toLowerCase()) {
      case 'pending':
        return SalahStatus.pending;
      case 'verified':
        return SalahStatus.verified;
      default:
        return SalahStatus.unlogged;
    }
  }

  String get value {
    switch (this) {
      case SalahStatus.unlogged:
        return 'unlogged';
      case SalahStatus.pending:
        return 'pending';
      case SalahStatus.verified:
        return 'verified';
    }
  }
}

/// Domain entity for a single prayer log record.
class SalahLog {
  final String id;
  final String userId;
  final WaqtName waqtName;
  final DateTime logDate;
  final SalahStatus status;

  const SalahLog({
    required this.id,
    required this.userId,
    required this.waqtName,
    required this.logDate,
    required this.status,
  });
}
