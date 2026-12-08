import 'package:flutter/material.dart';
import 'package:print_bluetooth_thermal/print_bluetooth_thermal.dart';

import '../services/receipt_printer.dart';

Future<BluetoothInfo?> choosePrinter(
  BuildContext context,
  ReceiptPrinter printer,
) async {
  final devices = await printer.pairedPrinters();
  if (!context.mounted) return null;
  if (devices.isEmpty) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Belum ada printer yang dipasangkan. Pasangkan printer di Pengaturan Bluetooth.')),
    );
    return null;
  }
  return showDialog<BluetoothInfo>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Pilih printer Bluetooth'),
      content: SizedBox(
        width: double.maxFinite,
        child: ListView.builder(
          shrinkWrap: true,
          itemCount: devices.length,
          itemBuilder: (context, index) {
            final device = devices[index];
            return ListTile(
              leading: const Icon(Icons.print_outlined),
              title: Text(device.name.isEmpty ? 'Printer tanpa nama' : device.name),
              subtitle: Text(device.macAdress),
              onTap: () => Navigator.pop(context, device),
            );
          },
        ),
      ),
      actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('Batal'))],
    ),
  );
}
