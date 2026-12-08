import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../data/receipt_database.dart';
import '../models/receipt.dart';
import '../services/receipt_printer.dart';
import 'printer_picker.dart';

class ReceiptFormScreen extends StatefulWidget {
  const ReceiptFormScreen({super.key, this.onSaved});
  final VoidCallback? onSaved;

  @override
  State<ReceiptFormScreen> createState() => _ReceiptFormScreenState();
}

class _ReceiptFormScreenState extends State<ReceiptFormScreen> {
  ReceiptType _type = ReceiptType.gasStation;
  final _totalController = TextEditingController();
  final _lines = <_LineEditors>[];
  final _printer = ReceiptPrinter();
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _setTemplate(_type);
  }

  @override
  void dispose() {
    _totalController.dispose();
    for (final line in _lines) {
      line.dispose();
    }
    super.dispose();
  }

  List<ReceiptLine> _template(ReceiptType type) => switch (type) {
        ReceiptType.gasStation => const [
            ReceiptLine(label: 'Nama SPBU', value: ''),
            ReceiptLine(label: 'Jenis BBM', value: 'Pertalite'),
            ReceiptLine(label: 'Nozzle', value: ''),
            ReceiptLine(label: 'Volume (L)', value: ''),
            ReceiptLine(label: 'Harga/Liter', value: ''),
          ],
        ReceiptType.store => const [
            ReceiptLine(label: 'Nama Toko', value: ''),
            ReceiptLine(label: 'Nama Barang', value: ''),
            ReceiptLine(label: 'Jumlah', value: '1'),
            ReceiptLine(label: 'Harga Satuan', value: ''),
          ],
        ReceiptType.custom => const [ReceiptLine(label: '', value: '')],
      };

  void _setTemplate(ReceiptType type) {
    for (final line in _lines) {
      line.dispose();
    }
    _lines
      ..clear()
      ..addAll(_template(type).map(_LineEditors.fromLine));
  }

  void _addLine() => setState(() => _lines.add(_LineEditors()));

  void _removeLine(int index) {
    setState(() => _lines.removeAt(index).dispose());
  }

  double _parseTotal(String raw) {
    final normalized = raw.trim().replaceAll('.', '').replaceAll(',', '.');
    return double.tryParse(normalized) ?? 0;
  }

  Future<ReceiptRecord?> _saveReceipt() async {
    final details = _lines
        .map((line) => ReceiptLine(
              label: line.label.text.trim(),
              value: line.value.text.trim(),
            ))
        .where((line) => line.label.isNotEmpty || line.value.isNotEmpty)
        .toList(growable: false);
    if (details.isEmpty) {
      _message('Isi minimal satu baris detail struk.');
      return null;
    }
    final receipt = ReceiptRecord(
      createdAt: DateTime.now(),
      type: _type,
      details: details,
      total: _parseTotal(_totalController.text),
    );
    final id = await ReceiptDatabase.instance.insert(receipt);
    final saved = ReceiptRecord(
      id: id,
      createdAt: receipt.createdAt,
      type: receipt.type,
      details: receipt.details,
      total: receipt.total,
    );
    widget.onSaved?.call();
    return saved;
  }

  Future<void> _save({bool printAfter = false}) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final saved = await _saveReceipt();
      if (saved == null || !mounted) return;
      if (printAfter) {
        final device = await choosePrinter(context, _printer);
        if (device == null || !mounted) return;
        await _printer.printReceipt(saved, device.macAdress);
        _message('Struk tersimpan dan berhasil dikirim ke printer.');
      } else {
        _message('Struk tersimpan di riwayat.');
      }
    } catch (error) {
      if (mounted) _message('Gagal: $error');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _message(String text) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  @override
  Widget build(BuildContext context) {
    final currency = NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0);
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        DropdownButtonFormField<ReceiptType>(
          value: _type,
          decoration: const InputDecoration(labelText: 'Jenis struk', border: OutlineInputBorder()),
          items: ReceiptType.values
              .map((type) => DropdownMenuItem(value: type, child: Text(type.label)))
              .toList(),
          onChanged: _busy
              ? null
              : (type) {
                  if (type == null) return;
                  setState(() {
                    _type = type;
                    _totalController.clear();
                    _setTemplate(type);
                  });
                },
        ),
        const SizedBox(height: 16),
        Text('Detail struk', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 8),
        ...List.generate(_lines.length, (index) {
          final line = _lines[index];
          return Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: TextFormField(
                    controller: line.label,
                    decoration: const InputDecoration(labelText: 'Label', border: OutlineInputBorder()),
                    textCapitalization: TextCapitalization.sentences,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextFormField(
                    controller: line.value,
                    decoration: const InputDecoration(labelText: 'Value', border: OutlineInputBorder()),
                    textCapitalization: TextCapitalization.sentences,
                  ),
                ),
                IconButton(
                  tooltip: 'Hapus baris',
                  onPressed: _busy ? null : () => _removeLine(index),
                  icon: const Icon(Icons.remove_circle_outline),
                ),
              ],
            ),
          );
        }),
        Align(
          alignment: Alignment.centerLeft,
          child: OutlinedButton.icon(
            onPressed: _busy ? null : _addLine,
            icon: const Icon(Icons.add),
            label: const Text('Tambah baris'),
          ),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: _totalController,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: InputDecoration(
            labelText: 'Total',
            hintText: 'Contoh: 150000',
            prefixText: 'Rp ',
            helperText: 'Pratinjau: ${currency.format(_parseTotal(_totalController.text))}',
            border: const OutlineInputBorder(),
          ),
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: 20),
        FilledButton.icon(
          onPressed: _busy ? null : () => _save(),
          icon: const Icon(Icons.save_outlined),
          label: const Text('Simpan ke Riwayat'),
        ),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          onPressed: _busy ? null : () => _save(printAfter: true),
          icon: _busy
              ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
              : const Icon(Icons.print_outlined),
          label: const Text('Simpan & Cetak'),
        ),
        const SizedBox(height: 12),
        const Text(
          'Gunakan hanya untuk mencetak salinan dari transaksi yang berwenang. Cetakan diberi penanda STRUK SALINAN.',
          style: TextStyle(fontSize: 12, color: Colors.black54),
        ),
      ],
    );
  }
}

class _LineEditors {
  _LineEditors({String label = '', String value = ''})
      : label = TextEditingController(text: label),
        value = TextEditingController(text: value);

  factory _LineEditors.fromLine(ReceiptLine line) =>
      _LineEditors(label: line.label, value: line.value);

  final TextEditingController label;
  final TextEditingController value;

  void dispose() {
    label.dispose();
    value.dispose();
  }
}
