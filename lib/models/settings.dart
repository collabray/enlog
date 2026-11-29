import 'constants.dart';

class UserSettings {
  final String name;
  final String regNo;
  final String regDate; // YYYY-MM-DD
  final String supervisor;
  final String supNo;
  final String employer;
  final List<String> competencies;

  const UserSettings({
    this.name = '',
    this.regNo = '',
    this.regDate = '',
    this.supervisor = '',
    this.supNo = '',
    this.employer = '',
    this.competencies = AppConstants.defaultCompetencies,
  });

  Map<String, dynamic> toJson() => {
        'name': name,
        'regNo': regNo,
        'regDate': regDate,
        'supervisor': supervisor,
        'supNo': supNo,
        'employer': employer,
        'competencies': competencies,
      };

  factory UserSettings.fromJson(Map<String, dynamic>? json) {
    if (json == null) return const UserSettings();
    final compList = json['competencies'];
    List<String> comps = AppConstants.defaultCompetencies;
    if (compList is List && compList.isNotEmpty) {
      comps = compList.map((e) => e.toString().trim()).where((s) => s.isNotEmpty).toList();
    }
    return UserSettings(
      name: (json['name'] ?? '').toString().trim(),
      regNo: (json['regNo'] ?? '').toString().trim(),
      regDate: (json['regDate'] ?? '').toString().trim(),
      supervisor: (json['supervisor'] ?? '').toString().trim(),
      supNo: (json['supNo'] ?? '').toString().trim(),
      employer: (json['employer'] ?? '').toString().trim(),
      competencies: comps.isEmpty ? AppConstants.defaultCompetencies : comps,
    );
  }

  UserSettings copyWith({
    String? name,
    String? regNo,
    String? regDate,
    String? supervisor,
    String? supNo,
    String? employer,
    List<String>? competencies,
  }) {
    return UserSettings(
      name: name ?? this.name,
      regNo: regNo ?? this.regNo,
      regDate: regDate ?? this.regDate,
      supervisor: supervisor ?? this.supervisor,
      supNo: supNo ?? this.supNo,
      employer: employer ?? this.employer,
      competencies: competencies ?? this.competencies,
    );
  }
}
