import 'dart:convert';
import 'dart:io';

import 'package:flutter_gemma/flutter_gemma.dart';

import '../models/vektor_models.dart';
import 'fallback_parser.dart';

class EdgeLlmService {
  EdgeLlmService._internal();
  static final EdgeLlmService instance = EdgeLlmService._internal();

  bool _isModelReady = false;
  InferenceModel? _model;

  bool get isModelReady => _isModelReady;
  String get statusLabel =>
      _isModelReady ? 'On-Device 1B Ready' : 'Offline Rule Engine';

  Future<void> initialize({String? localModelPath}) async {
    _isModelReady = false;
    _model = null;
    if (localModelPath == null) return;

    try {
      if (!await File(localModelPath).exists()) return;
      await FlutterGemma.initialize();
      await FlutterGemma.installModel(
        modelType: ModelType.gemmaIt,
        fileType: localModelPath.toLowerCase().endsWith('.litertlm')
            ? ModelFileType.litertlm
            : ModelFileType.task,
      ).fromFile(localModelPath).install();
      _model = await FlutterGemma.getActiveModel(maxTokens: 1024);
      _isModelReady = true;
    } catch (_) {
      _isModelReady = false;
      _model = null;
    }
  }

  Future<ParsedExtraction> parseProblem(String rawText) async {
    if (!_isModelReady || _model == null) {
      return FallbackParser.parse(rawText);
    }

    try {
      final response = await _generate(rawText).timeout(
        const Duration(seconds: 6),
        onTimeout: () => throw TimeoutException(),
      );
      final json = _extractJson(response);
      final decoded = jsonDecode(json);
      if (decoded is! Map) throw const FormatException('JSON object expected');

      final typeName = (decoded['type'] as String?)?.toLowerCase();
      final type = SimulationType.values.firstWhere(
        (value) => value.name == typeName,
        orElse: () => SimulationType.polynomial,
      );
      final params = Map<String, dynamic>.from(
        decoded['rawParams'] is Map ? decoded['rawParams'] as Map : decoded,
      );
      params.remove('type');
      return ParsedExtraction(
        type: type,
        rawParams: params,
        usedFallbackParser: false,
      );
    } catch (_) {
      return FallbackParser.parse(rawText);
    }
  }

  Future<String> _generate(String rawText) async {
    const system =
        'You extract physics/math problems. Return only strict JSON. '
        'Classify as {"type":"projectile|derivative|polynomial","rawParams":{...}}. '
        'Extract only explicitly given numbers. '
        'Physics keys: v0, angleDeg, height (starting elevation only), givenMaxHeight (maximum reached), gravity, givenRange. '
        'Do not put maximum height in height. '
        'Math keys: coeffs (ascending powers), evalX.';
    final session = await _model!.createSession(
      temperature: 0.0,
      topK: 1,
      systemInstruction: system,
    );
    try {
      await session.addQueryChunk(Message.text(text: rawText, isUser: true));
      return await session.getResponse();
    } finally {
      await session.close();
    }
  }

  String _extractJson(String response) {
    var text = response.trim();
    text = text.replaceFirst(
      RegExp(r'^```(?:json)?\s*', caseSensitive: false),
      '',
    );
    text = text.replaceFirst(RegExp(r'\s*```$'), '');
    final start = text.indexOf('{');
    final end = text.lastIndexOf('}');
    if (start < 0 || end <= start) throw const FormatException('No JSON block');
    return text.substring(start, end + 1);
  }
}

class TimeoutException implements Exception {}
