import 'package:esc_pos_utils_plus/esc_pos_utils_plus.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:print_bluetooth_thermal/print_bluetooth_thermal.dart';

import '../models/receipt.dart';

class ReceiptPrinter {
  Future<List<BluetoothInfo>> pairedPrinters() async {
    await _ensureBluetoothPermission();
    return PrintBluetoothThermal.pairedBluetooths;
  }

  Future<void> _ensureBluetoothPermission() async {
    final status = await Permission.bluetoothConnect.request();
    if (!status.isGranted) {
      throw Exception('Izin Bluetooth Connect belum diberikan.');
    }
    final packagePermission =
        await PrintBluetoothThermal.isPermissionBluetoothGranted;
    if (!packagePermission) {
      throw Exception('Izin Bluetooth tidak tersedia pada perangkat ini.');
    }
  }

  Future<void> printReceipt(ReceiptRecord receipt, String macAddress) async {
    await _ensureBluetoothPermission();
    if (!await PrintBluetoothThermal.bluetoothEnabled) {
      throw Exception('Bluetooth sedang mati. Aktifkan Bluetooth terlebih dahulu.');
    }

    var connected = await PrintBluetoothThermal.connectionStatus;
    if (!connected) {
      connected = await PrintBluetoothThermal.connect(
        macPrinterAddress: macAddress,
      );
    }
    if (!connected) {
      throw Exception('Tidak dapat terhubung ke printer Bluetooth.');
    }

    final profile = await CapabilityProfile.load();
    final generator = Generator(PaperSize.mm58, profile);
    final bytes = <int>[];
    bytes.addAll(generator.reset());
    bytes.addAll(generator.text(
      receipt.type.label.toUpperCase(),
      styles: const PosStyles(align: PosAlign.center, bold: true),
      linesAfter: 1,
    ));
    bytes.addAll(generator.text(
      'Tanggal: ${_formatDate(receipt.createdAt)}',
      styles: const PosStyles(align: PosAlign.left),
    ));
    bytes.addAll(generator.text('--------------------------------'));

    for (final line in receipt.details) {
      bytes.addAll(generator.row([
        PosColumn(
          text: line.label,
          width: 6,
          styles: const PosStyles(align: PosAlign.left),
        ),
        PosColumn(
          text: line.value,
          width: 6,
          styles: const PosStyles(align: PosAlign.right),
        ),
      ]));
    }

    bytes.addAll(generator.text('--------------------------------'));
    bytes.addAll(generator.row([
      PosColumn(
        text: 'TOTAL',
        width: 6,
        styles: const PosStyles(bold: true, align: PosAlign.left),
      ),
      PosColumn(
        text: _formatCurrency(receipt.total),
        width: 6,
        styles: const PosStyles(bold: true, align: PosAlign.right),
      ),
    ]));
    bytes.addAll(generator.feed(1));
    bytes.addAll(generator.text(
      'STRUK SALINAN',
      styles: const PosStyles(
        align: PosAlign.center,
        fontType: PosFontType.fontB,
        bold: true,
      ),
      linesAfter: 2,
    ));
    bytes.addAll(generator.feed(2));

    final success = await PrintBluetoothThermal.writeBytes(bytes);
    if (!success) throw Exception('Printer gagal menerima data cetak.');
  }

  String _formatDate(DateTime value) =>
      '${_two(value.day)}/${_two(value.month)}/${value.year} ${_two(value.hour)}:${_two(value.minute)}';

  String _two(int value) => value.toString().padLeft(2, '0');

  String _formatCurrency(double value) =>
      'Rp ${value.toStringAsFixed(0).replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => '.')}';
}
