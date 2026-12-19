enum SimulationType { projectile, derivative, polynomial }

class ProjectileParams {
  const ProjectileParams({
    this.v0 = 25.0,
    this.angleDeg = 45.0,
    this.height = 0.0,
    this.gravity = 9.8,
    this.givenMaxHeight,
    this.givenRange,
  });

  final double v0;
  final double angleDeg;
  final double height;
  final double gravity;
  final double? givenMaxHeight;
  final double? givenRange;

  ProjectileParams copyWith({
    double? v0,
    double? angleDeg,
    double? height,
    double? gravity,
    double? givenMaxHeight,
    double? givenRange,
  }) => ProjectileParams(
    v0: v0 ?? this.v0,
    angleDeg: angleDeg ?? this.angleDeg,
    height: height ?? this.height,
    gravity: gravity ?? this.gravity,
    givenMaxHeight: givenMaxHeight ?? this.givenMaxHeight,
    givenRange: givenRange ?? this.givenRange,
  );

  Map<String, dynamic> toJson() => {
    'v0': v0,
    'angleDeg': angleDeg,
    'height': height,
    'gravity': gravity,
    'givenMaxHeight': givenMaxHeight,
    'givenRange': givenRange,
  };

  factory ProjectileParams.fromJson(Map<String, dynamic> json) =>
      ProjectileParams(
        v0: (json['v0'] as num?)?.toDouble() ?? 25.0,
        angleDeg: (json['angleDeg'] as num?)?.toDouble() ?? 45.0,
        height: (json['height'] as num?)?.toDouble() ?? 0.0,
        gravity: (json['gravity'] as num?)?.toDouble() ?? 9.8,
        givenMaxHeight: (json['givenMaxHeight'] as num?)?.toDouble(),
        givenRange: (json['givenRange'] as num?)?.toDouble(),
      );
}

class DerivativeParams {
  const DerivativeParams({
    required this.coeffs,
    this.evalX = 1.0,
    this.secantH = 1.0,
    this.expressionLabel = 'f(x)',
  });

  final List<double> coeffs;
  final double evalX;
  final double secantH;
  final String expressionLabel;

  DerivativeParams copyWith({
    List<double>? coeffs,
    double? evalX,
    double? secantH,
    String? expressionLabel,
  }) => DerivativeParams(
    coeffs: coeffs ?? List<double>.from(this.coeffs),
    evalX: evalX ?? this.evalX,
    secantH: secantH ?? this.secantH,
    expressionLabel: expressionLabel ?? this.expressionLabel,
  );

  Map<String, dynamic> toJson() => {
    'coeffs': coeffs,
    'evalX': evalX,
    'secantH': secantH,
    'expressionLabel': expressionLabel,
  };

  factory DerivativeParams.fromJson(Map<String, dynamic> json) =>
      DerivativeParams(
        coeffs:
            (json['coeffs'] as List<dynamic>?)
                ?.map((value) => (value as num).toDouble())
                .toList() ??
            const [0.0],
        evalX: (json['evalX'] as num?)?.toDouble() ?? 1.0,
        secantH: (json['secantH'] as num?)?.toDouble() ?? 1.0,
        expressionLabel: json['expressionLabel'] as String? ?? 'f(x)',
      );
}

class PolynomialParams {
  const PolynomialParams({
    required this.coeffs,
    this.xMin = -6.0,
    this.xMax = 6.0,
    this.expressionLabel = 'f(x)',
  });

  final List<double> coeffs;
  final double xMin;
  final double xMax;
  final String expressionLabel;

  /// Convenience accessors for cubic-style sliders: coeffs[i] = coeff of x^i.
  double get a => coeffs.length > 3 ? coeffs[3] : 0.0;
  double get b => coeffs.length > 2 ? coeffs[2] : 0.0;
  double get c => coeffs.length > 1 ? coeffs[1] : 0.0;
  double get d => coeffs.length > 0 ? coeffs[0] : 0.0;

  PolynomialParams copyWith({
    List<double>? coeffs,
    double? xMin,
    double? xMax,
    String? expressionLabel,
  }) => PolynomialParams(
    coeffs: coeffs ?? List<double>.from(this.coeffs),
    xMin: xMin ?? this.xMin,
    xMax: xMax ?? this.xMax,
    expressionLabel: expressionLabel ?? this.expressionLabel,
  );

  Map<String, dynamic> toJson() => {
    'coeffs': coeffs,
    'xMin': xMin,
    'xMax': xMax,
    'expressionLabel': expressionLabel,
  };

  factory PolynomialParams.fromJson(Map<String, dynamic> json) =>
      PolynomialParams(
        coeffs:
            (json['coeffs'] as List<dynamic>?)
                ?.map((value) => (value as num).toDouble())
                .toList() ??
            const [0.0],
        xMin: (json['xMin'] as num?)?.toDouble() ?? -6.0,
        xMax: (json['xMax'] as num?)?.toDouble() ?? 6.0,
        expressionLabel: json['expressionLabel'] as String? ?? 'f(x)',
      );
}

class ParsedExtraction {
  const ParsedExtraction({
    required this.type,
    required this.rawParams,
    required this.usedFallbackParser,
  });

  final SimulationType type;
  final Map<String, dynamic> rawParams;
  final bool usedFallbackParser;

  Map<String, dynamic> toJson() => {
    'type': type.name,
    'rawParams': rawParams,
    'usedFallbackParser': usedFallbackParser,
  };

  factory ParsedExtraction.fromJson(Map<String, dynamic> json) =>
      ParsedExtraction(
        type: SimulationType.values.firstWhere(
          (value) => value.name == json['type'],
          orElse: () => SimulationType.polynomial,
        ),
        rawParams: Map<String, dynamic>.from(json['rawParams'] as Map),
        usedFallbackParser: json['usedFallbackParser'] as bool? ?? false,
      );
}

class SolutionResult {
  const SolutionResult({
    required this.id,
    required this.timestamp,
    required this.type,
    required this.rawInput,
    required this.title,
    this.projectile,
    this.derivative,
    this.polynomial,
    required this.steps,
    required this.keyMetrics,
    required this.usedFallbackParser,
  });

  final String id;
  final DateTime timestamp;
  final SimulationType type;
  final String rawInput;
  final String title;
  final ProjectileParams? projectile;
  final DerivativeParams? derivative;
  final PolynomialParams? polynomial;
  final List<String> steps;
  final Map<String, String> keyMetrics;
  final bool usedFallbackParser;

  String get engineLabel {
    switch (type) {
      case SimulationType.projectile:
        return '3D Physics';
      case SimulationType.derivative:
        return '2D Derivative';
      case SimulationType.polynomial:
        return '2D Polynomial';
    }
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'timestamp': timestamp.toIso8601String(),
    'type': type.name,
    'rawInput': rawInput,
    'title': title,
    'projectile': projectile?.toJson(),
    'derivative': derivative?.toJson(),
    'polynomial': polynomial?.toJson(),
    'steps': steps,
    'keyMetrics': keyMetrics,
    'usedFallbackParser': usedFallbackParser,
  };

  factory SolutionResult.fromJson(Map<String, dynamic> json) => SolutionResult(
    id: json['id'] as String,
    timestamp: DateTime.parse(json['timestamp'] as String),
    type: SimulationType.values.firstWhere(
      (value) => value.name == json['type'],
    ),
    rawInput: json['rawInput'] as String,
    title: json['title'] as String,
    projectile: json['projectile'] == null
        ? null
        : ProjectileParams.fromJson(
            Map<String, dynamic>.from(json['projectile'] as Map),
          ),
    derivative: json['derivative'] == null
        ? null
        : DerivativeParams.fromJson(
            Map<String, dynamic>.from(json['derivative'] as Map),
          ),
    polynomial: json['polynomial'] == null
        ? null
        : PolynomialParams.fromJson(
            Map<String, dynamic>.from(json['polynomial'] as Map),
          ),
    steps: (json['steps'] as List<dynamic>).cast<String>(),
    keyMetrics: Map<String, String>.from(json['keyMetrics'] as Map),
    usedFallbackParser: json['usedFallbackParser'] as bool? ?? false,
  );
}




