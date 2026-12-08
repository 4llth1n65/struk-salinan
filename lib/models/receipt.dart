import 'dart:convert';

enum ReceiptType {
  gasStation('Struk Bensin / SPBU'),
  store('Struk Toko'),
  custom('Struk Custom');

  const ReceiptType(this.label);
  final String label;

  static ReceiptType fromName(String name) =>
      ReceiptType.values.firstWhere((type) => type.name == name);
}

class ReceiptLine {
  const ReceiptLine({required this.label, required this.value});

  final String label;
  final String value;

  Map<String, dynamic> toMap() => {'label': label, 'value': value};

  factory ReceiptLine.fromMap(Map<String, dynamic> map) => ReceiptLine(
        label: map['label'] as String? ?? '',
        value: map['value'] as String? ?? '',
      );
}

class ReceiptRecord {
  const ReceiptRecord({
    this.id,
    required this.createdAt,
    required this.type,
    required this.details,
    required this.total,
  });

  final int? id;
  final DateTime createdAt;
  final ReceiptType type;
  final List<ReceiptLine> details;
  final double total;

  Map<String, dynamic> toMap() => {
        if (id != null) 'id': id,
        'created_at': createdAt.toIso8601String(),
        'type': type.name,
        'details_json': jsonEncode(details.map((line) => line.toMap()).toList()),
        'total': total,
      };

  factory ReceiptRecord.fromMap(Map<String, dynamic> map) {
    final decoded = jsonDecode(map['details_json'] as String) as List<dynamic>;
    return ReceiptRecord(
      id: map['id'] as int?,
      createdAt: DateTime.parse(map['created_at'] as String),
      type: ReceiptType.fromName(map['type'] as String),
      details: decoded
          .map((item) => ReceiptLine.fromMap(item as Map<String, dynamic>))
          .toList(growable: false),
      total: (map['total'] as num).toDouble(),
    );
  }
}
