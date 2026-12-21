
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/services/koter_api.dart';
import '../../../../shared/widgets/koter_ui.dart';
import 'payment_submission_screen.dart';

class CheckoutScreen extends ConsumerStatefulWidget {
  const CheckoutScreen({
    super.key,
    required this.event,
    required this.types,
  });

  final Map<String, dynamic> event;
  final List<Map<String, dynamic>> types;

  @override
  ConsumerState<CheckoutScreen> createState() =>
      _CheckoutScreenState();
}

class _CheckoutScreenState extends ConsumerState<CheckoutScreen> {
  String? selected;
  int count = 1;
  bool busy = false;

  @override
  Widget build(BuildContext context) {
    if (widget.types.isEmpty) {
      return const KoterPage(
        title: 'Checkout Tiket',
        child: EmptyMessage('Kategori tiket belum tersedia.'),
      );
    }

    selected ??= widget.types.first['id'].toString();

    final type = widget.types.firstWhere(
      (item) => item['id'].toString() == selected,
      orElse: () => widget.types.first,
    );

    final price = (type['price_idr'] as num).toInt();
    final total = price * count;

    return KoterPage(
      title: 'Checkout Tiket',
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text(
            '${widget.event['title']}',
            style: const TextStyle(
              fontSize: 23,
              fontWeight: FontWeight.w900,
            ),
          ),

          const SizedBox(height: 8),

          Text(
            '${widget.event['venue'] ?? '-'}',
            style: const TextStyle(color: Colors.grey),
          ),

          const SizedBox(height: 24),

          const Text(
            'Kategori Tiket',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),

          const SizedBox(height: 8),

          DropdownButtonFormField<String>(
            initialValue: selected,
            isExpanded: true,
            decoration: const InputDecoration(
              border: OutlineInputBorder(),
            ),
            items: [
              for (final item in widget.types)
                DropdownMenuItem(
                  value: item['id'].toString(),
                  child: Text(
                    '${item['name']} • ${money(item['price_idr'])}',
                  ),
                ),
            ],
            onChanged: busy
                ? null
                : (value) {
                    if (value == null) return;

                    setState(() {
                      selected = value;
                      count = 1;
                    });
                  },
          ),

          const SizedBox(height: 22),

          const Text(
            'Jumlah Tiket',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),

          const SizedBox(height: 8),

          Row(
            children: [
              IconButton(
                onPressed: !busy && count > 1
                    ? () => setState(() => count--)
                    : null,
                icon: const Icon(Icons.remove_circle_outline),
              ),

              Text(
                '$count',
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),

              IconButton(
                onPressed: !busy && count < 10
                    ? () => setState(() => count++)
                    : null,
                icon: const Icon(Icons.add_circle_outline),
              ),
            ],
          ),

          const SizedBox(height: 20),

          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Ringkasan Pesanan',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                    ),
                  ),

                  const SizedBox(height: 14),

                  Row(
                    mainAxisAlignment:
                        MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Harga Tiket'),
                      Text(money(price)),
                    ],
                  ),

                  const SizedBox(height: 8),

                  Row(
                    mainAxisAlignment:
                        MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Jumlah Tiket'),
                      Text('$count tiket'),
                    ],
                  ),

                  const Divider(height: 24),

                  Row(
                    mainAxisAlignment:
                        MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Total Pembayaran',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        money(total),
                        style: const TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 16),

          const Card(
            child: ListTile(
              leading: Icon(
                Icons.account_balance_wallet,
                color: Colors.blue,
              ),
              title: Text('Pembayaran Manual'),
              subtitle: Text(
                'Pembayaran tersedia melalui QRIS dan '
                'Transfer Bank BRI. Bukti pembayaran '
                'akan diperiksa oleh Admin.',
              ),
            ),
          ),

          const SizedBox(height: 22),

          KoterButton(
            text: 'Lanjutkan Pembayaran',
            loading: busy,
            onPressed: busy
                ? null
                : () async {
                    setState(() => busy = true);

                    try {
                      final api = ref.read(apiProvider);

                      final orderId = await api.createOrder(
                        selected!,
                        count,
                      );

                      if (!context.mounted) return;

                      final result = await Navigator.push<bool>(
                        context,
                        MaterialPageRoute(
                          builder: (_) => PaymentSubmissionScreen(
                            orderId: orderId,
                            eventName:
                                '${widget.event['title']}',
                            totalAmount: total,
                          ),
                        ),
                      );

                      if (!context.mounted) return;

                      if (result == true) {
                        Navigator.pop(context, true);
                      }
                    } catch (e) {
                      if (context.mounted) {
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
                  },
          ),
        ],
      ),
    );
  }
}
