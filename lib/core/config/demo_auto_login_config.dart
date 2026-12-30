/// TEMPORARY DEMO AUTO-LOGIN CONFIG
///
/// Flip [enabled] to `false` (or delete this file and its references)
/// to disable all demo auto-logins across the app in one change.
class DemoAutoLoginConfig {
  DemoAutoLoginConfig._();

  static const bool enabled = true;

  static const Map<String, String> jobSeekerPasswords = {
    '9369258014': 'Tiger@90',
  };

  static const String subcontractorOtpPhone = '9878261754';

  static const String companyOtpPhone = '9988001122';

  static const Map<String, String> companyRolePasswords = {
    '9638052147': 'pass1234', // Project Manager
    '9876500011': 'pass1234', // HR
    '9876500099': 'pass1234', // Accountant
  };

  static String normalizePhone(String raw) {
    var digits = raw.replaceAll(RegExp(r'\D'), '');
    if (digits.length == 12 && digits.startsWith('91')) {
      digits = digits.substring(2);
    } else if (digits.length == 11 && digits.startsWith('0')) {
      digits = digits.substring(1);
    }
    return digits;
  }

  static String? jobSeekerPasswordFor(String rawPhone) {
    if (!enabled) return null;
    return jobSeekerPasswords[normalizePhone(rawPhone)];
  }

  static bool isSubcontractorDemo(String rawPhone) {
    return enabled && normalizePhone(rawPhone) == subcontractorOtpPhone;
  }

  static bool isCompanyDemo(String rawPhone) {
    return enabled && normalizePhone(rawPhone) == companyOtpPhone;
  }

  static String? companyRolePasswordFor(String rawPhone) {
    if (!enabled) return null;
    return companyRolePasswords[normalizePhone(rawPhone)];
  }
}
