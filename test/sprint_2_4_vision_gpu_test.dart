import 'package:flutter_test/flutter_test.dart';
import 'package:arivu_ai/features/model/models/inference_config.dart';
import 'package:arivu_ai/features/model/models/model_catalog.dart';
import 'package:arivu_ai/features/model/models/model_spec.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Sprint 2.4 — GPU Acceleration & Vision Model Catalog Unit Tests', () {
    test('InferenceConfig supports GPU acceleration toggle and gpuLayers mapping', () {
      const cpuCfg = InferenceConfig();
      expect(cpuCfg.useGpuAcceleration, isFalse);
      expect(cpuCfg.gpuLayers, equals(0));

      final gpuCfg = cpuCfg.copyWith(useGpuAcceleration: true);
      expect(gpuCfg.useGpuAcceleration, isTrue);
      expect(gpuCfg.gpuLayers, equals(99));

      final roundTrip = InferenceConfig.fromJson(gpuCfg.toJson());
      expect(roundTrip, equals(gpuCfg));
      expect(roundTrip.gpuLayers, equals(99));
    });

    test('ModelCatalog loads all 8 ungated models including Vision VLM with mmproj', () async {
      await ModelCatalog.loadFromAsset();
      final models = ModelCatalog.allModels;

      expect(models.length, greaterThanOrEqualTo(8));
      expect(models.any((m) => m.id == 'qwen3-1.7b-q4'), isTrue);
      expect(models.any((m) => m.id == 'qwen2.5-coder-1.5b-q4'), isTrue);

      final visionModel = models.firstWhere((m) => m.id == 'smolvlm-500m-vision');
      expect(visionModel.supportsVision, isTrue);
      expect(visionModel.mmprojFileName, isNotNull);
      expect(visionModel.mmprojDownloadUrl, contains('ggml-org/SmolVLM-500M-Instruct-GGUF'));
      expect(visionModel.totalSizeBytes, greaterThan(visionModel.sizeBytes));
    });

    test('ModelSpec serializes and deserializes vision metadata accurately', () {
      const spec = ModelSpec(
        id: 'test-vlm',
        name: 'Test VLM',
        description: 'Vision test',
        category: 'Vision',
        fileName: 'test.gguf',
        downloadUrl: 'https://example.com/test.gguf',
        sizeBytes: 400 * 1024 * 1024,
        recommendedRam: '2.5GB+ RAM',
        supportsVision: true,
        mmprojFileName: 'mmproj-test.gguf',
        mmprojDownloadUrl: 'https://example.com/mmproj-test.gguf',
        mmprojSizeBytes: 200 * 1024 * 1024,
      );

      final restored = ModelSpec.fromJson(spec.toJson());
      expect(restored.supportsVision, isTrue);
      expect(restored.mmprojFileName, equals('mmproj-test.gguf'));
      expect(restored.totalSizeBytes, equals(600 * 1024 * 1024));
    });
  });
}
