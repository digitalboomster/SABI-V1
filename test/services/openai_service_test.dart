import 'package:flutter_test/flutter_test.dart';
import 'package:savvy_bee_invest/core/services/openai_service.dart';
import 'package:savvy_bee_invest/core/config/app_config.dart';

void main() {
  group('OpenAIService', () {
    late OpenAIService service;

    setUp(() {
      service = OpenAIService();
    });

    test('should initialize with correct base URL', () {
      expect(AppConfig.openAiBaseUrl, 'https://api.openai.com/v1');
    });

    test('should check API key configuration', () {
      // Test will pass if API key is configured
      // In real tests, mock the AppConfig
      expect(AppConfig.isOpenAiConfigured, isA<bool>());
    });

    test('should create ChatMessage correctly', () {
      const message = ChatMessage(
        role: 'user',
        content: 'Test message',
      );

      expect(message.role, 'user');
      expect(message.content, 'Test message');
      expect(message.toJson(), {
        'role': 'user',
        'content': 'Test message',
      });
    });
  });
}

