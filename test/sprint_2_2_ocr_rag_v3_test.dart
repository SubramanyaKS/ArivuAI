import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:arivu_ai/features/chat/service/local_ai_service.dart';
import 'package:arivu_ai/features/document/models/attached_document.dart';
import 'package:arivu_ai/features/document/presentation/document_intelligence_screen.dart';
import 'package:arivu_ai/features/document/service/document_service.dart';
import 'package:arivu_ai/features/document/service/ocr_service.dart';

void main() {
  group('Sprint 2.2 — Hybrid Semantic RAG v3 Unit Tests', () {
    test('stemToken normalizes morphological variants consistently', () {
      expect(DocumentService.stemToken('policies'), equals(DocumentService.stemToken('policy')));
      expect(DocumentService.stemToken('terminating'), equals('terminat'));
      expect(DocumentService.stemToken('terminated'), equals('terminat'));
      expect(DocumentService.stemToken('termination'), equals('terminat'));
      expect(DocumentService.stemToken('deadlines'), equals(DocumentService.stemToken('deadline')));
    });

    test('Conceptual synonym expansion retrieves relevant chunks without exact keyword match', () {
      const chunks = [
        DocumentChunk(index: 0, text: 'Office coffee machines are located on the second floor.'),
        DocumentChunk(index: 1, text: 'Section 4.2: Termination Notice Period is 60 days prior to exit.'),
        DocumentChunk(index: 2, text: 'Quarterly team lunches happen every Friday.'),
        DocumentChunk(index: 3, text: 'Parking permits can be requested from reception.'),
      ];

      // Query uses "quit" (not in text), which expands to "terminat" / "notic" / "exit"
      final top = DocumentService.instance.retrieveRelevantChunks(
        'How do I quit early?',
        chunks,
        maxChunks: 1,
      );

      expect(top.length, 1);
      expect(top.first.index, equals(1));
    });

    test('Conceptual synonym expansion works for billing / invoice queries', () {
      const chunks = [
        DocumentChunk(index: 0, text: 'Company mission statement and core values.'),
        DocumentChunk(index: 1, text: 'Invoice amount due is 450 USD payable within 15 days.'),
        DocumentChunk(index: 2, text: 'Holiday calendar for 2026.'),
        DocumentChunk(index: 3, text: 'IT helpdesk hours are 9 AM to 6 PM.'),
      ];

      final top = DocumentService.instance.retrieveRelevantChunks(
        'What is the total cost of the bill?',
        chunks,
        maxChunks: 1,
      );

      expect(top.first.index, equals(1));
    });

    test('OcrService.normalizeOcrText cleans whitespace while preserving paragraphs', () {
      const messy = 'Receipt   Total:  \$42.50\r\n\r\n\r\nThank   you   for   visiting!  ';
      expect(
        OcrService.normalizeOcrText(messy),
        equals('Receipt Total: \$42.50\n\nThank you for visiting!'),
      );
    });
  });

  group('Sprint 2.2 — Offline OCR UI Widget Tests', () {
    testWidgets('DocumentIntelligenceScreen exposes Offline OCR scan button', (tester) async {
      final aiService = LocalAiService();
      await tester.pumpWidget(
        MaterialApp(
          home: DocumentIntelligenceScreen(
            aiService: aiService,
            initialDocuments: const [],
          ),
        ),
      );

      expect(find.text('Scan Photo / Receipt (Offline OCR)'), findsOneWidget);
      expect(find.byIcon(Icons.document_scanner_rounded), findsWidgets);
    });
  });
}
