class TapPosition {
  const TapPosition({
    required this.x,
    required this.y,
    this.enabled = true,
  });

  final int x;
  final int y;
  final bool enabled;

  TapPosition copyWith({int? x, int? y, bool? enabled}) => TapPosition(
        x: x ?? this.x,
        y: y ?? this.y,
        enabled: enabled ?? this.enabled,
      );

  Map<String, Object> toJson() => {'x': x, 'y': y, 'enabled': enabled};

  factory TapPosition.fromJson(Map<String, dynamic> json) => TapPosition(
        x: json['x'] as int,
        y: json['y'] as int,
        enabled: json['enabled'] as bool? ?? true,
      );
}
