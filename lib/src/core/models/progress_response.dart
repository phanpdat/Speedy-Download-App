class ProgressResponse {
  final Map<String, dynamic> overall;
  final Map<int, Map<String, dynamic>> threads;

  ProgressResponse({
    required this.overall,
    required this.threads,
  });

  factory ProgressResponse.fromJson(Map<String, dynamic> json) {
    final overall = json['overall'] as Map<String, dynamic>? ?? {};
    final threads = json['threads'] as Map<int, Map<String, dynamic>>? ?? {};

    return ProgressResponse(
      overall: overall,
      threads: threads,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'overall': overall,
      'threads': threads,
    };
  }

  // Helper getters
  double get percent => (overall['percent'] as double? ?? 0.0);
  String get speed => overall['speed']?.toString() ?? '';
  String get eta => overall['eta']?.toString() ?? '';

  @override
  String toString() {
    return 'ProgressResponse(percent: $percent, speed: $speed, eta: $eta, threads: ${threads.length})';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is ProgressResponse &&
        other.overall == overall &&
        other.threads == threads;
  }

  @override
  int get hashCode => overall.hashCode ^ threads.hashCode;
}
