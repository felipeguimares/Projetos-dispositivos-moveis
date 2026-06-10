/// Enforces the institutional domain rule (rule DOMAIN):
/// only @souunit.com.br accounts may use the app.
class DomainValidator {
  DomainValidator._();

  static const String allowedDomain = '@souunit.com.br';

  static bool isAllowedDomain(String? email) {
    if (email == null || email.trim().isEmpty) return false;
    return email.trim().toLowerCase().endsWith(allowedDomain);
  }
}
