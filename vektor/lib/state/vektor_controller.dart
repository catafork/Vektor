library vektor_controller;

import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/vektor_models.dart';
import '../services/ocr_service.dart';
import '../services/edge_llm_service.dart';
import '../solver/math_physics_solver.dart';

/// Single source of truth for the Vektor workbench.
///
/// - currentResult / history persisted to SharedPreferences as JSON (last 20)
/// - isProcessing / statusMessage / errorMessage for UI status
/// - engineStatusLabel mirrored from EdgeLlmService for the header pill
/// - Synchronous slider updaters (zero AI calls) for 60 FPS canvas updates
class VektorController extends ChangeNotifier {
  SolutionResult? _currentResult;
  SolutionResult? get currentResult => _currentResult;

  final List<SolutionResult> _history = [];
  List<SolutionResult> get history => List.unmodifiable(_history);

  bool _isProcessing = false;
  bool get isProcessing => _isProcessing;

  String _statusMessage = 'Idle';
  String get statusMessage => _statusMessage;

  String? _errorMessage;
  String? get errorMessage => _errorMessage;

  /// Mirrored from EdgeLlmService for the header status pill
  /// ('Gemma 4 E2B Ready' / 'Offline Rule Engine').
  String get engineStatusLabel => EdgeLlmService.instance.statusLabel;

  static const String _historyKey = 'vektor_history';
  static const int _maxHistory = 20;

  Future<void> initialize() async {
    await _loadHistory();
    _statusMessage = 'Offline Ready • 0 Cloud';
    // Download and initialize Gemma 4 E2B in the background (non-blocking).
    unawaited(
      EdgeLlmService.instance.initialize().then((_) {
        _statusMessage = 'Offline Ready • 0 Cloud';
        notifyListeners();
      }),
    );
    notifyListeners();
  }

  Future<void> _loadHistory() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getStringList(_historyKey) ?? <String>[];
    _history
      ..clear()
      ..addAll(
        raw.reversed.map((item) {
          try {
            return SolutionResult.fromJson(jsonDecode(item) as Map<String, dynamic>);
          } catch (_) {
            return null;
          }
        }).whereType<SolutionResult>(),
      );
  }

  Future<void> _persistHistory() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(
      _historyKey,
      _history.reversed.map((item) => jsonEncode(item.toJson())).toList(),
    );
  }

  void _setProcessing(bool processing, [String? status]) {
    _isProcessing = processing;
    if (status != null) _statusMessage = status;
    notifyListeners();
  }

  void _setError(String? message) {
    _errorMessage = message;
    notifyListeners();
  }

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  void _applyResult(SolutionResult result) {
    _currentResult = result;
    _history.insert(0, result);
    if (_history.length > _maxHistory) _history.removeLast();
    unawaited(_persistHistory());
    notifyListeners();
  }

  /// Text submission: EdgeLlmService.parseProblem → MathPhysicsSolver.solve.
  Future<void> submitText(String prompt) async {
    if (prompt.trim().isEmpty) return;
    clearError();
    _setProcessing(true, 'Extracting parameters...');
    try {
      final extraction = await EdgeLlmService.instance.parseProblem(prompt);
      final result = MathPhysicsSolver.solve(extraction, prompt);
      _applyResult(result);
    } catch (e, stack) {
      debugPrint('$e\n$stack');
      _setError(e.toString());
    } finally {
      _setProcessing(false);
    }
  }

  /// Image submission: pick image → OCR → show extracted text briefly → solve.
  Future<void> submitImage(ImageSource source) async {
    clearError();
    try {
      final picked = await ImagePicker().pickImage(source: source);
      if (picked == null) return;
      _setProcessing(true, 'Reading textbook photo...');
      final extracted = await OcrService.extractTextFromImage(picked.path);
      // Show extracted OCR text briefly, then pass it straight into solve.
      _statusMessage = 'OCR: $extracted';
      notifyListeners();
      await submitText(extracted);
    } catch (e) {
      _setError(e.toString());
    } finally {
      _setProcessing(false);
    }
  }

  /// Live 60 FPS slider updater — synchronous Dart recalculation, zero AI.
  void updateProjectileParams(ProjectileParams updated) {
    if (_currentResult == null) return;
    _currentResult = MathPhysicsSolver.solveProjectile(
      updated,
      rawInput: _currentResult!.rawInput,
    );
    notifyListeners();
  }

  /// Live 60 FPS slider updater — synchronous Dart recalculation, zero AI.
  void updateDerivativeParams(DerivativeParams updated) {
    if (_currentResult == null) return;
    _currentResult = MathPhysicsSolver.solveDerivative(
      updated,
      rawInput: _currentResult!.rawInput,
    );
    notifyListeners();
  }

  /// Live 60 FPS slider updater — synchronous Dart recalculation, zero AI.
  void updatePolynomialParams(PolynomialParams updated) {
    if (_currentResult == null) return;
    _currentResult = MathPhysicsSolver.solvePolynomial(
      updated,
      rawInput: _currentResult!.rawInput,
    );
    notifyListeners();
  }

  void loadFromHistory(SolutionResult item) {
    _currentResult = item;
    notifyListeners();
  }
}
