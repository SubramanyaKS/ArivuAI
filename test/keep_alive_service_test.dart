import 'package:flutter_test/flutter_test.dart';
import 'package:arivu_ai/features/chat/service/keep_alive_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('KeepAliveService Unit Tests', () {
    setUp(() {
      KeepAliveService.instance.resetForTesting();
    });

    test('Reference counting tracks nested start and stop calls accurately', () async {
      final service = KeepAliveService.instance;
      expect(service.isActive, isFalse);
      expect(service.activeOperations, equals(0));

      await service.start(title: 'Arivu AI', text: 'Downloading...');
      expect(service.isActive, isTrue);
      expect(service.activeOperations, equals(1));

      await service.start(title: 'Arivu AI', text: 'Generating...');
      expect(service.activeOperations, equals(2));

      await service.stop();
      expect(service.isActive, isTrue);
      expect(service.activeOperations, equals(1));

      await service.stop();
      expect(service.isActive, isFalse);
      expect(service.activeOperations, equals(0));

      // Extra stop calls clamp safely at 0
      await service.stop();
      expect(service.activeOperations, equals(0));
    });

    test('runProtected releases lock on both success and thrown exception', () async {
      final service = KeepAliveService.instance;

      final result = await service.runProtected(() async {
        expect(service.isActive, isTrue);
        return 42;
      });
      expect(result, equals(42));
      expect(service.isActive, isFalse);

      await expectLater(
        service.runProtected(() async {
          expect(service.isActive, isTrue);
          throw StateError('Simulated failure');
        }),
        throwsStateError,
      );
      expect(service.isActive, isFalse);
    });
  });
}
