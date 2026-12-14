enum UserRole {
  student('student', 'Student', 'STUDENT'),
  warden('warden', 'Warden', 'WARDEN'),
  maintenance('maintenance', 'Maintenance Staff', 'MAINTENANCE STAFF'),
  messManager('mess_manager', 'Mess Manager', 'MESS MANAGER'),
  superAdmin('super_admin', 'Super Admin', 'SUPER ADMIN');

  const UserRole(this.dbValue, this.displayLabel, this.badgeLabel);

  final String dbValue;
  final String displayLabel;
  final String badgeLabel;

  static UserRole fromDb(String? raw) {
    return UserRole.values.firstWhere(
      (r) => r.dbValue == raw,
      orElse: () => UserRole.student,
    );
  }

  String get homeRoute => switch (this) {
    UserRole.student => '/student/home',
    UserRole.warden => '/warden/home',
    UserRole.maintenance => '/maintenance/home',
    UserRole.messManager => '/mess/overview',
    UserRole.superAdmin => '/admin/overview',
  };

  bool get isStaff => this != UserRole.student;
}

enum MembershipStatus {
  pending('pending', 'Pending Approval'),
  active('active', 'Active'),
  suspended('suspended', 'Suspended'),
  revoked('revoked', 'Revoked');

  const MembershipStatus(this.dbValue, this.label);
  final String dbValue;
  final String label;

  static MembershipStatus fromDb(String? raw) {
    return MembershipStatus.values.firstWhere(
      (s) => s.dbValue == raw,
      orElse: () => MembershipStatus.pending,
    );
  }
}
