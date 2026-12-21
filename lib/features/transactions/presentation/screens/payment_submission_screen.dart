
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../core/services/koter_api.dart';
import '../../../../shared/widgets/koter_ui.dart';

class PaymentSubmissionScreen extends ConsumerStatefulWidget {
  const PaymentSubmissionScreen({
    super.key,
    required this.orderId,
    required this.eventName,
    required this.totalAmount,
  });

  final String orderId;
  final String eventName;
  final int totalAmount;

  @override
  ConsumerState<PaymentSubmissionScreen> createState() =>
      _PaymentSubmissionScreenState();
}

class _PaymentSubmissionScreenState
    extends ConsumerState<PaymentSubmissionScreen> {
  final senderController = TextEditingController();
  final referenceController = TextEditingController();

  final ImagePicker picker = ImagePicker();

  static const String bankName = 'Bank BRI';
  static const String accountNumber = '522301040130535';

  // Isi setelah memastikan nama pemilik rekening.
  static const String accountOwner = 'NAMA PEMILIK REKENING';

  String paymentMethod = 'QRIS';

  XFile? proof;

  DateTime paymentDate = DateTime.now();

  bool busy = false;

  Future<void> selectProof() async {
    try {
      final image = await picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 80,
      );

      if (image == null) return;

      final size = await image.length();

      if (size > 5 * 1024 * 1024) {
        if (!mounted) return;

        message(
          context,
          'Ukuran gambar maksimal 5 MB.',
          error: true,
        );

        return;
      }

      final extension = image.name.toLowerCase();

      if (!extension.endsWith('.jpg') &&
          !extension.endsWith('.jpeg') &&
          !extension.endsWith('.png')) {
        if (!mounted) return;

        message(
          context,
          'Format gambar harus JPG, JPEG, atau PNG.',
          error: true,
        );

        return;
      }

      setState(() {
        proof = image;
      });
    } catch (e) {
      if (mounted) {
        message(
          context,
          'Gagal memilih gambar: $e',
          error: true,
        );
      }
    }
  }

  Future<void> chooseDate() async {
    final date = await showDatePicker(
      context: context,
      initialDate: paymentDate,
      firstDate: DateTime.now().subtract(
        const Duration(days: 30),
      ),
      lastDate: DateTime.now(),
    );

    if (date != null) {
      setState(() {
        paymentDate = date;
      });
    }
  }

  Future<void> copyAccountNumber() async {
    await Clipboard.setData(
      const ClipboardData(text: accountNumber),
    );

    if (!mounted) return;

    message(
      context,
      'Nomor rekening berhasil disalin.',
    );
  }

  Future<void> submit() async {
    if (senderController.text.trim().isEmpty) {
      message(
        context,
        'Nama pengirim wajib diisi.',
        error: true,
      );
      return;
    }

    if (proof == null) {
      message(
        context,
        'Silakan unggah bukti pembayaran.',
        error: true,
      );
      return;
    }

    setState(() => busy = true);

    try {
      final api = ref.read(apiProvider);

      final bytes = await proof!.readAsBytes();

      await api.submitPaymentProof(
        orderId: widget.orderId,
        fileBytes: bytes,
        fileName: proof!.name,
        senderName: senderController.text.trim(),
        paymentDate: paymentDate,
        referenceNumber: referenceController.text.trim(),
        paymentMethod: paymentMethod,
      );

      if (!mounted) return;

      message(
        context,
        'Bukti pembayaran berhasil dikirim. '
        'Menunggu verifikasi Admin.',
      );

      Navigator.pop(context, true);
    } catch (e) {
      if (mounted) {
        message(
          context,
          friendlyError(e),
          error: true,
        );
      }
    } finally {
      if (mounted) {
        setState(() => busy = false);
      }
    }
  }

  @override
  void dispose() {
    senderController.dispose();
    referenceController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return KoterPage(
      title: 'Pembayaran Manual',
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text(
            widget.eventName,
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w900,
            ),
          ),

          const SizedBox(height: 8),

          const Text(
            'Pilih metode pembayaran dan lakukan '
            'pembayaran sesuai total tagihan.',
            style: TextStyle(color: Colors.grey),
          ),

          const SizedBox(height: 22),

          // PILIH METODE PEMBAYARAN

          const Text(
            'Pilih Metode Pembayaran',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 17,
            ),
          ),

          const SizedBox(height: 10),

          Card(
            child: Column(
              children: [
                RadioListTile<String>(
                  value: 'QRIS',
                  groupValue: paymentMethod,
                  title: const Text(
                    'QRIS',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  subtitle: const Text(
                    'Scan menggunakan aplikasi pembayaran.',
                  ),
                  secondary: const Icon(
                    Icons.qr_code_2,
                    color: Colors.blue,
                  ),
                  onChanged: busy
                      ? null
                      : (value) {
                          if (value == null) return;

                          setState(() {
                            paymentMethod = value;
                          });
                        },
                ),

                const Divider(height: 1),

                RadioListTile<String>(
                  value: 'BRI',
                  groupValue: paymentMethod,
                  title: const Text(
                    'Transfer Bank BRI',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  subtitle: const Text(
                    'Transfer melalui rekening Bank BRI.',
                  ),
                  secondary: const Icon(
                    Icons.account_balance,
                    color: Colors.blue,
                  ),
                  onChanged: busy
                      ? null
                      : (value) {
                          if (value == null) return;

                          setState(() {
                            paymentMethod = value;
                          });
                        },
                ),
              ],
            ),
          ),

          const SizedBox(height: 18),

          // TOTAL PEMBAYARAN

          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Total Pembayaran',
                    style: TextStyle(color: Colors.grey),
                  ),

                  const SizedBox(height: 8),

                  Text(
                    money(widget.totalAmount),
                    style: const TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.w900,
                      color: Colors.green,
                    ),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 18),

          // TAMPILAN QRIS

          if (paymentMethod == 'QRIS')
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    const Text(
                      'PEMBAYARAN QRIS',
                      style: TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.bold,
                      ),
                    ),

                    const SizedBox(height: 8),

                    const Text(
                      'Merchant: PERMENMINZZ',
                      style: TextStyle(color: Colors.grey),
                    ),

                    const SizedBox(height: 16),

                    ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: Image.asset(
                        'assets/images/QRIS.jpeg',
                        width: double.infinity,
                        fit: BoxFit.contain,
                        errorBuilder: (context, error, stack) {
                          return const Padding(
                            padding: EdgeInsets.all(24),
                            child: Text(
                              'Gambar QRIS tidak ditemukan. '
                              'Periksa lokasi file assets.',
                              textAlign: TextAlign.center,
                            ),
                          );
                        },
                      ),
                    ),

                    const SizedBox(height: 12),

                    const Text(
                      'Scan QRIS menggunakan aplikasi '
                      'mobile banking atau dompet digital.',
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            ),

          // TAMPILAN REKENING BRI

          if (paymentMethod == 'BRI')
            Card(
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'TRANSFER BANK BRI',
                      style: TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.bold,
                      ),
                    ),

                    const SizedBox(height: 20),

                    const Text(
                      'Nama Bank',
                      style: TextStyle(color: Colors.grey),
                    ),

                    const SizedBox(height: 5),

                    const Text(
                      bankName,
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                      ),
                    ),

                    const SizedBox(height: 18),

                    const Text(
                      'Nomor Rekening',
                      style: TextStyle(color: Colors.grey),
                    ),

                    const SizedBox(height: 5),

                    Row(
                      children: [
                        const Expanded(
                          child: SelectableText(
                            accountNumber,
                            style: TextStyle(
                              fontSize: 21,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),

                        IconButton(
                          tooltip: 'Salin nomor rekening',
                          onPressed: busy
                              ? null
                              : copyAccountNumber,
                          icon: const Icon(Icons.copy),
                        ),
                      ],
                    ),

                    const SizedBox(height: 15),

                    const Text(
                      'Nama Pemilik Rekening',
                      style: TextStyle(color: Colors.grey),
                    ),

                    const SizedBox(height: 5),

                    const Text(
                      accountOwner,
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ),

          const SizedBox(height: 24),

          // INFORMASI PENGIRIM

          const Text(
            'Nama Pengirim',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),

          const SizedBox(height: 8),

          TextField(
            controller: senderController,
            enabled: !busy,
            decoration: const InputDecoration(
              hintText: 'Masukkan nama pengirim',
              prefixIcon: Icon(Icons.person_outline),
              border: OutlineInputBorder(),
            ),
          ),

          const SizedBox(height: 18),

          const Text(
            'Tanggal Pembayaran',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),

          const SizedBox(height: 8),

          OutlinedButton.icon(
            onPressed: busy ? null : chooseDate,
            icon: const Icon(Icons.calendar_month),
            label: Text(
              '${paymentDate.day}/'
              '${paymentDate.month}/'
              '${paymentDate.year}',
            ),
          ),

          const SizedBox(height: 18),

          const Text(
            'Nomor Referensi Transaksi (Opsional)',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),

          const SizedBox(height: 8),

          TextField(
            controller: referenceController,
            enabled: !busy,
            decoration: const InputDecoration(
              hintText: 'Masukkan nomor referensi',
              prefixIcon: Icon(Icons.receipt_long),
              border: OutlineInputBorder(),
            ),
          ),

          const SizedBox(height: 24),

          // UPLOAD BUKTI PEMBAYARAN

          const Text(
            'Bukti Pembayaran',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),

          const SizedBox(height: 10),

          InkWell(
            onTap: busy ? null : selectProof,
            borderRadius: BorderRadius.circular(12),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(
                border: Border.all(
                  color: Colors.grey.shade400,
                ),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                children: [
                  Icon(
                    proof == null
                        ? Icons.cloud_upload_outlined
                        : Icons.check_circle,
                    size: 45,
                    color: proof == null
                        ? Colors.grey
                        : Colors.green,
                  ),

                  const SizedBox(height: 12),

                  Text(
                    proof?.name ?? 'Pilih Bukti Pembayaran',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                    ),
                  ),

                  const SizedBox(height: 5),

                  const Text(
                    'JPG, JPEG, PNG • Maksimal 5 MB',
                    style: TextStyle(
                      color: Colors.grey,
                      fontSize: 12,
                    ),
                  ),

                  if (proof != null)
                    TextButton.icon(
                      onPressed: busy
                          ? null
                          : () {
                              setState(() => proof = null);
                            },
                      icon: const Icon(Icons.delete_outline),
                      label: const Text('Hapus gambar'),
                    ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 20),

          // INFORMASI VERIFIKASI

          const Card(
            child: ListTile(
              leading: Icon(
                Icons.info_outline,
                color: Colors.orange,
              ),
              title: Text('Informasi Verifikasi'),
              subtitle: Text(
                'Bukti pembayaran akan diperiksa Organizer/ admin. '
                'Tiket hanya diterbitkan setelah pembayaran '
                'disetujui.',
              ),
            ),
          ),

          const SizedBox(height: 22),

          KoterButton(
            text: 'Kirim Bukti Pembayaran',
            loading: busy,
            onPressed: busy ? null : submit,
          ),

          const SizedBox(height: 20),
        ],
      ),
    );
  }
}
