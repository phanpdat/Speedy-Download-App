class OverallProgressResponse {
  final double percent;
  final String speed;
  final String eta;

  OverallProgressResponse({
    required this.percent,
    required this.speed,
    required this.eta,
  });

  factory OverallProgressResponse.fromJson(Map<String, dynamic> json) {
    return OverallProgressResponse(
      percent: (json['percent'] as num?)?.toDouble() ?? 0.0,
      speed: json['speed'] as String? ?? '',
      eta: json['eta'] as String? ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'percent': percent,
      'speed': speed,
      'eta': eta,
    };
  }

  @override
  String toString() {
    return 'OverallProgressResponse(percent: ${percent.toStringAsFixed(1)}%, speed: $speed, eta: $eta)';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is OverallProgressResponse &&
        other.percent == percent &&
        other.speed == speed &&
        other.eta == eta;
  }

  @override
  int get hashCode => percent.hashCode ^ speed.hashCode ^ eta.hashCode;
}
