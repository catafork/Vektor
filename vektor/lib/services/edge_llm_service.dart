import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_gemma/flutter_gemma.dart';
import 'package:path_provider/path_provider.dart';

import '../models/vektor_models.dart';
import 'fallback_parser.dart';

class EdgeLlmService {
  EdgeLlmService._internal();
  static final EdgeLlmService instance = EdgeLlmService._internal();

  bool _isModelReady = false;
  bool _isDownloading = false;
  InferenceModel? _model;

  static const _modelFileName = 'gemma-4-E2B-it.litertlm';
  static const _modelUrl =
      'https://huggingface.co/litert-community/gemma-4-E2B-it-litert-lm/resolve/main/gemma-4-E2B-it.litertlm';

  bool get isModelReady => _isModelReady;
  String get statusLabel =>
      _isModelReady
          ? 'Gemma 4 E2B Ready'
          : _isDownloading
              ? 'Downloading Gemma 4 E2B'
              : 'Offline Rule Engine';

  Future<void> initialize({String? localModelPath}) async {
    _isModelReady = false;
    _model = null;
    try {
      final modelPath = localModelPath ?? await _ensureModelDownloaded();
      if (modelPath == null || !await File(modelPath).exists()) return;
      await FlutterGemma.initialize();
      await FlutterGemma.installModel(
        modelType: ModelType.gemmaIt,
        fileType: ModelFileType.litertlm,
      ).fromFile(modelPath).install();
      _model = await FlutterGemma.getActiveModel(maxTokens: 1024);
      _isModelReady = true;
    } catch (_) {
      _isModelReady = false;
      _model = null;
    } finally {
      _isDownloading = false;
    }
  }

  Future<String?> _ensureModelDownloaded() async {
    final directory = await getApplicationSupportDirectory();
    final modelFile = File('${directory.path}/LLM/$_modelFileName');
    if (await modelFile.exists() && await modelFile.length() > 0) {
      return modelFile.path;
    }

    _isDownloading = true;
    await modelFile.parent.create(recursive: true);
    final partialFile = File('${modelFile.path}.part');
    final client = HttpClient();
    try {
      final request = await client.getUrl(Uri.parse(_modelUrl));
      final response = await request.close();
      if (response.statusCode != HttpStatus.ok) {
        throw HttpException('Model download returned ${response.statusCode}');
      }
      await response.pipe(partialFile.openWrite());
      if (await partialFile.length() == 0) {
        throw const HttpException('Downloaded model file is empty');
      }
      final downloaded = await partialFile.rename(modelFile.path);
      return downloaded.path;
    } catch (_) {
      if (await partialFile.exists()) await partialFile.delete();
      rethrow;
    } finally {
      client.close(force: true);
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
      final extraction = ParsedExtraction(
        type: type,
        rawParams: params,
        usedFallbackParser: false,
      );
      if (kDebugMode) {
        debugPrint(
          '[Vektor parseProblem] engine=Gemma 4 E2B type=${extraction.type.name} '
          'rawParams=${extraction.rawParams}',
        );
      }
      return extraction;
    } catch (_) {
      final extraction = FallbackParser.parse(rawText);
      if (kDebugMode) {
        debugPrint(
          '[Vektor parseProblem] engine=fallback type=${extraction.type.name} '
          'rawParams=${extraction.rawParams}',
        );
      }
      return extraction;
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
