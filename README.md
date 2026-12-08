# Struk Salinan (Flutter / Android)

Starter source untuk input dan mencetak salinan struk ke printer thermal Bluetooth 58 mm, termasuk Gprinter GP-58N. Aplikasi menyimpan riwayat lokal SQLite; cetakan selalu diberi label **STRUK SALINAN**.

## Struktur source

```text
lib/
├── main.dart
├── models/receipt.dart                 # tipe struk, baris detail, serialisasi
├── data/receipt_database.dart          # SQLite, insert, pencarian, getById
├── services/receipt_printer.dart       # izin, Bluetooth, ESC/POS 58 mm
└── screens/
    ├── receipt_form_screen.dart        # template SPBU/toko/custom + baris dinamis
    ├── history_screen.dart             # pencarian dan cetak ulang
    └── printer_picker.dart             # daftar perangkat paired
android/app/src/main/AndroidManifest.xml
 test/receipt_test.dart
```

## Menjalankan

Folder ini berisi source aplikasi dan manifest, tetapi tidak menyertakan wrapper/berkas Gradle Android yang biasanya dibuat oleh Flutter SDK.

1. Pasang Flutter SDK dan Android SDK, lalu buat shell Android baru:
   ```bash
   flutter create --platforms=android --project-name struk_salinan struk_salinan_shell
   ```
2. Salin `lib/`, `test/`, dan `pubspec.yaml` dari folder source ini ke dalam `struk_salinan_shell/`, lalu salin manifest ke `struk_salinan_shell/android/app/src/main/AndroidManifest.xml`.
3. Dari folder `struk_salinan_shell` jalankan:
   ```bash
   flutter pub get
   flutter test
   flutter run
   ```
4. Pair Gprinter GP-58N dari Pengaturan Bluetooth Android terlebih dahulu. Buka aplikasi, input struk, pilih **Simpan & Cetak**, lalu pilih printer yang sudah dipasangkan.

Gunakan JDK/Android Gradle Plugin yang disyaratkan oleh versi Flutter terpasang. Untuk plugin `permission_handler` terbaru, pastikan `compileSdk` Android pada Gradle project memenuhi minimum yang diminta plugin.

## Model SQLite

Tabel `receipts` dibuat otomatis saat aplikasi pertama kali dibuka:

```sql
CREATE TABLE receipts (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  created_at TEXT NOT NULL,       -- ISO-8601
  type TEXT NOT NULL,             -- gasStation | store | custom
  details_json TEXT NOT NULL,     -- array [{"label":"...","value":"..."}]
  total REAL NOT NULL
);
CREATE INDEX receipts_created_at_idx ON receipts(created_at);
```

Versi skema saat ini `1`. Naikkan versi database dan tambahkan callback `onUpgrade` bila skema diubah.

## Izin Android Bluetooth

Manifest menyatakan `BLUETOOTH_CONNECT` tanpa `maxSdkVersion` (runtime permission Android 12/API 31+); izin lama dibatasi sampai API 30. Aplikasi meminta izin runtime melalui `permission_handler`. Akses lokasi tidak diminta karena aplikasi hanya membaca daftar perangkat yang sudah dipasangkan, bukan melakukan discovery.

## Catatan printer

- Implementasi memakai `esc_pos_utils_plus` dengan `PaperSize.mm58`; baris label/value disusun kiri/kanan dan dipisahkan garis putus-putus.
- Banyak printer GP-58N kompatibel dengan ESC/POS, tetapi firmware/varian bisa berbeda. Uji cetak dan encoding pada unit yang dipakai; kode menggunakan teks Latin dasar agar karakter tetap kompatibel.
- Versi ini mengasumsikan **satu total** per struk. Pada form custom, isi detail dan total secara manual. Baris kosong diabaikan saat disimpan.
- Data tetap lokal di perangkat. Aplikasi tidak memverifikasi transaksi dengan SPBU/toko/bank; gunakan hanya untuk membuat salinan transaksi yang memang berwenang.
