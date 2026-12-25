/// Configuration parameters for on-device local LLM execution.
class InferenceConfig {
  /// Number of CPU worker threads used during token generation.
  final int numberOfThreads;

  /// Context window size in tokens allocated in the KV cache.
  final int contextSize;

  /// Generation sampling temperature (0.0 = deterministic/strict, 1.0 = creative).
  final double temperature;

  /// Maximum tokens to generate per response turn.
  final int maxTokens;

  /// Enables GPU layer offloading (Vulkan on Android / Metal on iOS) with automatic CPU fallback.
  final bool useGpuAcceleration;

  const InferenceConfig({
    this.numberOfThreads = 4,
    this.contextSize = 2048,
    this.temperature = 0.3,
    this.maxTokens = 256,
    this.useGpuAcceleration = false,
  });

  static const defaults = InferenceConfig();

  /// Number of layers to offload to GPU (`99` = full offload, `0` = CPU only).
  int get gpuLayers => useGpuAcceleration ? 99 : 0;

  InferenceConfig copyWith({
    int? numberOfThreads,
    int? contextSize,
    double? temperature,
    int? maxTokens,
    bool? useGpuAcceleration,
  }) {
    return InferenceConfig(
      numberOfThreads: numberOfThreads ?? this.numberOfThreads,
      contextSize: contextSize ?? this.contextSize,
      temperature: temperature ?? this.temperature,
      maxTokens: maxTokens ?? this.maxTokens,
      useGpuAcceleration: useGpuAcceleration ?? this.useGpuAcceleration,
    );
  }

  Map<String, dynamic> toJson() => {
    'numberOfThreads': numberOfThreads,
    'contextSize': contextSize,
    'temperature': temperature,
    'maxTokens': maxTokens,
    'useGpuAcceleration': useGpuAcceleration,
  };

  factory InferenceConfig.fromJson(Map<String, dynamic> json) => InferenceConfig(
    numberOfThreads: json['numberOfThreads'] as int? ?? 4,
    contextSize: json['contextSize'] as int? ?? 2048,
    temperature: (json['temperature'] as num?)?.toDouble() ?? 0.3,
    maxTokens: json['maxTokens'] as int? ?? 256,
    useGpuAcceleration: json['useGpuAcceleration'] as bool? ?? false,
  );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is InferenceConfig &&
          runtimeType == other.runtimeType &&
          numberOfThreads == other.numberOfThreads &&
          contextSize == other.contextSize &&
          temperature == other.temperature &&
          maxTokens == other.maxTokens &&
          useGpuAcceleration == other.useGpuAcceleration;

  @override
  int get hashCode =>
      numberOfThreads.hashCode ^
      contextSize.hashCode ^
      temperature.hashCode ^
      maxTokens.hashCode ^
      useGpuAcceleration.hashCode;
}
