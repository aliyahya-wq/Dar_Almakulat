import 'package:flutter_test/flutter_test.dart';
import 'package:dar_almakulat/services/security_monitoring_service.dart';

void main() {
  group('SecurityMonitoringService Attack Detection Tests', () {
    test('SQL Injection Detection', () {
      expect(SecurityMonitoringService.detectSqlInjection("' OR '1'='1"), isTrue);
      expect(SecurityMonitoringService.detectSqlInjection("UNION SELECT * FROM profiles"), isTrue);
      expect(SecurityMonitoringService.detectSqlInjection("admin'; DROP TABLE recipes; --"), isTrue);
      expect(SecurityMonitoringService.detectSqlInjection("كيكة شوكولاتة لذيذة"), isFalse);
      expect(SecurityMonitoringService.detectSqlInjection("وصفة بيتزا إيطالية"), isFalse);
    });

    test('XSS Detection', () {
      expect(SecurityMonitoringService.detectXss("<script>alert('pwned')</script>"), isTrue);
      expect(SecurityMonitoringService.detectXss("<img src=x onerror=alert(1)>"), isTrue);
      expect(SecurityMonitoringService.detectXss("javascript:alert(document.cookie)"), isTrue);
      expect(SecurityMonitoringService.detectXss("نص طبيعي للتعليق على الوصفة"), isFalse);
    });

    test('Path Traversal Detection', () {
      expect(SecurityMonitoringService.detectPathTraversal("../../../../etc/passwd"), isTrue);
      expect(SecurityMonitoringService.detectPathTraversal("..\\..\\windows\\system32"), isTrue);
      expect(SecurityMonitoringService.detectPathTraversal("recipes/desserts/cake.png"), isFalse);
    });

    test('Malicious File Detection', () {
      expect(SecurityMonitoringService.detectMaliciousFile("exploit.php"), isTrue);
      expect(SecurityMonitoringService.detectMaliciousFile("shell.exe"), isTrue);
      expect(SecurityMonitoringService.detectMaliciousFile("trojan.bat"), isTrue);
      expect(SecurityMonitoringService.detectMaliciousFile("recipe_image.jpg"), isFalse);
      expect(SecurityMonitoringService.detectMaliciousFile("dish.png"), isFalse);
    });

    test('SHA-256 Cryptographic Hash Verification', () {
      const data = 'Forensic Evidence Sample 2026';
      final hash1 = SecurityMonitoringService.calculateSha256(data);
      final hash2 = SecurityMonitoringService.calculateSha256(data);
      expect(hash1, equals(hash2));
      expect(hash1.length, equals(64));
    });
  });
}
