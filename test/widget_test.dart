import 'package:flutter_test/flutter_test.dart';

import 'package:myapp/core/utils/domain_validator.dart';

void main() {
  group('DomainValidator', () {
    test('accepts institutional emails', () {
      expect(DomainValidator.isAllowedDomain('aluno@souunit.com.br'), isTrue);
      expect(DomainValidator.isAllowedDomain('ALUNO@SOUUNIT.COM.BR'), isTrue);
    });

    test('rejects external, empty and null emails', () {
      expect(DomainValidator.isAllowedDomain('aluno@gmail.com'), isFalse);
      expect(DomainValidator.isAllowedDomain(''), isFalse);
      expect(DomainValidator.isAllowedDomain(null), isFalse);
    });
  });
}
