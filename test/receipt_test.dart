import 'package:flutter_test/flutter_test.dart';
import 'package:struk_salinan/models/receipt.dart';

void main() {
  test('receipt preserves type, timestamp, details, and total in map roundtrip', () {
    final original = ReceiptRecord(
      id: 12,
      createdAt: DateTime.parse('2026-12-08T10:15:00.000'),
      type: ReceiptType.gasStation,
      details: const [ReceiptLine(label: 'Liter', value: '12.5')],
      total: 150000,
    );

    final restored = ReceiptRecord.fromMap(original.toMap());

    expect(restored.id, 12);
    expect(restored.type, ReceiptType.gasStation);
    expect(restored.createdAt, original.createdAt);
    expect(restored.details.single.label, 'Liter');
    expect(restored.details.single.value, '12.5');
    expect(restored.total, 150000);
  });
}
