import '../../domain/entities/salah_log.dart';

class SalahLogModel extends SalahLog {
  const SalahLogModel({
    required super.id,
    required super.userId,
    required super.waqtName,
    required super.logDate,
    required super.status,
  });

  factory SalahLogModel.fromJson(Map<String, dynamic> json) {
    return SalahLogModel(
      id: json['id'] as String,
      userId: json['user_id'] as String,
      waqtName: WaqtName.fromString(json['waqt_name'] as String),
      logDate: DateTime.parse(json['log_date'] as String),
      status: SalahStatus.fromString(json['status'] as String),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'user_id': userId,
      'waqt_name': waqtName.name,
      'log_date': logDate.toIso8601String().split('T').first,
      'status': status.value,
    };
  }
}
