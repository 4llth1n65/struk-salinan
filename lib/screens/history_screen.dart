import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../data/receipt_database.dart';
import '../models/receipt.dart';
import '../services/receipt_printer.dart';
import 'printer_picker.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  final _searchController = TextEditingController();
  final _printer = ReceiptPrinter();
  late Future<List<ReceiptRecord>> _receipts;
  int? _printingId;

  @override
  void initState() {
    super.initState();
    _receipts = ReceiptDatabase.instance.search('');
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _search(String value) {
    setState(() => _receipts = ReceiptDatabase.instance.search(value));
  }

  Future<void> _reprint(ReceiptRecord receipt) async {
    setState(() => _printingId = receipt.id);
    try {
      final device = await choosePrinter(context, _printer);
      if (device == null || !mounted) return;
      await _printer.printReceipt(receipt, device.macAdress);
      if (mounted) _message('Cetak ulang berhasil dikirim.');
    } catch (error) {
      if (mounted) _message('Gagal mencetak: $error');
    } finally {
      if (mounted) setState(() => _printingId = null);
    }
  }

  void _message(String text) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: TextField(
            controller: _searchController,
            onChanged: _search,
            decoration: InputDecoration(
              hintText: 'Cari jenis, detail, tanggal, atau total',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: IconButton(
                tooltip: 'Bersihkan pencarian',
                onPressed: () {
                  _searchController.clear();
                  _search('');
                },
                icon: const Icon(Icons.close),
              ),
              border: const OutlineInputBorder(),
            ),
          ),
        ),
        Expanded(
          child: FutureBuilder<List<ReceiptRecord>>(
            future: _receipts,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }
              if (snapshot.hasError) {
                return Center(child: Text('Gagal memuat riwayat: ${snapshot.error}'));
              }
              final items = snapshot.data ?? const <ReceiptRecord>[];
              if (items.isEmpty) {
                return const Center(child: Text('Belum ada riwayat struk.'));
              }
              return ListView.builder(
                padding: const EdgeInsets.fromLTRB(12, 4, 12, 16),
                itemCount: items.length,
                itemBuilder: (context, index) => _receiptCard(items[index]),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _receiptCard(ReceiptRecord receipt) {
    final date = DateFormat('dd/MM/yyyy HH:mm').format(receipt.createdAt);
    final amount = NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0)
        .format(receipt.total);
    return Card(
      child: ExpansionTile(
        leading: const Icon(Icons.receipt_long_outlined),
        title: Text(receipt.type.label),
        subtitle: Text('$date  •  $amount'),
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
        children: [
          ...receipt.details.map((line) => Padding(
                padding: const EdgeInsets.symmetric(vertical: 3),
                child: Row(
                  children: [
                    Expanded(child: Text(line.label)),
                    const SizedBox(width: 12),
                    Flexible(child: Text(line.value, textAlign: TextAlign.right)),
                  ],
                ),
              )),
          const Divider(),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: _printingId == receipt.id ? null : () => _reprint(receipt),
              icon: _printingId == receipt.id
                  ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Icon(Icons.print_outlined),
              label: const Text('Cetak Ulang'),
            ),
          ),
        ],
      ),
    );
  }
}
