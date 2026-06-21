// lib/features/pembeli/screens/payment_method_screen.dart

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_constants.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/wireframe_layout.dart';
import '../../pesanan/controllers/payment_controller.dart';
import '../../pesanan/models/payment_models.dart';
import '../widgets/buyer_widgets.dart';

class PaymentMethodScreen extends StatefulWidget {
  final double totalAmount;
  final String orderId;

  const PaymentMethodScreen({
    super.key,
    required this.totalAmount,
    required this.orderId,
  });

  @override
  State<PaymentMethodScreen> createState() => _PaymentMethodScreenState();
}

class _PaymentMethodScreenState extends State<PaymentMethodScreen> {
  late PaymentController _paymentController;

  @override
  void initState() {
    super.initState();
    _paymentController = context.read<PaymentController>();
    _paymentController.initialize();
  }

  @override
  Widget build(BuildContext context) {
    return WireframeLayout(
      path: 'pembeli/metode-pembayaran',
      activeMenu: 'Metode Pembayaran',
      child: Scaffold(
        backgroundColor: AppColors.bg,
        appBar: AppBar(
          title: const Text('Pilih Metode Pembayaran'),
          backgroundColor: AppColors.green,
          elevation: 0,
        ),
        body: Consumer<PaymentController>(
          builder: (context, controller, _) {
            return SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Order Summary
                  _buildOrderSummary(),
                  const SizedBox(height: 32),

                  // Payment Methods
                  Text(
                    'Pilih Metode Pembayaran',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: AppColors.gray900,
                    ),
                  ),
                  const SizedBox(height: 16),
                  ...controller.availableMethods.map((method) {
                    final details = controller.getPaymentMethodDetails(method);
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: PaymentMethodCard(
                        title: details['title']!,
                        description: details['description']!,
                        icon: details['icon']!,
                        isSelected: controller.selectedMethod == method,
                        onTap: () => controller.setPaymentMethod(method),
                      ),
                    );
                  }),

                  const SizedBox(height: 32),

                  // Payment Terms
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppColors.blueLight,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Informasi Pembayaran',
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: AppColors.blue,
                          ),
                        ),
                        const SizedBox(height: 8),
                        _buildPaymentInfo(controller.selectedMethod),
                      ],
                    ),
                  ),

                  const SizedBox(height: 32),

                  // Action Button
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: controller.isLoading
                          ? null
                          : () => _handleProceedPayment(controller),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.green,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      child: controller.isLoading
                          ? const SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(
                                valueColor: AlwaysStoppedAnimation<Color>(
                                    Colors.white),
                                strokeWidth: 2,
                              ),
                            )
                          : Text(
                              'Lanjutkan Pembayaran',
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: Colors.white,
                              ),
                            ),
                    ),
                  ),

                  if (controller.error != null) ...[
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.redLight,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.error_outline,
                            color: AppColors.red,
                            size: 20,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              controller.error!,
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 12,
                                color: AppColors.red,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildOrderSummary() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.borderMd),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Ringkasan Pesanan',
            style: GoogleFonts.plusJakartaSans(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: AppColors.gray900,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Total Pembayaran:',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 13,
                  color: AppColors.gray600,
                ),
              ),
              Text(
                'Rp${widget.totalAmount.toStringAsFixed(0).replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (m) => '.')}',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: AppColors.green,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildPaymentInfo(PaymentMethod method) {
    switch (method) {
      case PaymentMethod.bankTransfer:
        return Text(
          'Transfer ke rekening toko. Pesanan akan dikonfirmasi setelah pembayaran diterima. Proses verifikasi maksimal 1x24 jam.',
          style: GoogleFonts.plusJakartaSans(
            fontSize: 12,
            color: AppColors.blue,
          ),
        );
      case PaymentMethod.eWallet:
        return Text(
          'Pembayaran langsung melalui aplikasi e-wallet Anda. Pesanan akan dikonfirmasi secara otomatis setelah transaksi berhasil.',
          style: GoogleFonts.plusJakartaSans(
            fontSize: 12,
            color: AppColors.blue,
          ),
        );
      case PaymentMethod.card:
        return Text(
          'Pembayaran aman menggunakan kartu kredit/debit Anda. Pesanan akan dikonfirmasi secara otomatis.',
          style: GoogleFonts.plusJakartaSans(
            fontSize: 12,
            color: AppColors.blue,
          ),
        );
      case PaymentMethod.cod:
        return Text(
          'Pembayaran saat produk tiba di tangan Anda. Pastikan uang receh tersedia untuk memudahkan proses.',
          style: GoogleFonts.plusJakartaSans(
            fontSize: 12,
            color: AppColors.blue,
          ),
        );
      case PaymentMethod.other:
        return Text(
          'Hubungi kami untuk informasi lebih lanjut mengenai metode pembayaran lainnya.',
          style: GoogleFonts.plusJakartaSans(
            fontSize: 12,
            color: AppColors.blue,
          ),
        );
    }
  }

  void _handleProceedPayment(PaymentController controller) async {
    // Create payment record
    final payment = await controller.createPayment(
      orderId: widget.orderId,
      method: controller.selectedMethod,
      amount: widget.totalAmount,
      keterangan: 'Pembayaran untuk Pesanan',
    );

    if (!mounted) return;

    if (payment != null) {
      // Show success message
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Metode pembayaran dipilih'),
          backgroundColor: AppColors.green,
        ),
      );

      // Navigate to payment confirmation based on method
      _navigateToPaymentConfirmation(payment, controller.selectedMethod);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(controller.error ?? 'Gagal memproses pembayaran'),
          backgroundColor: AppColors.red,
        ),
      );
    }
  }

  void _navigateToPaymentConfirmation(dynamic payment, PaymentMethod method) {
    switch (method) {
      case PaymentMethod.bankTransfer:
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => const _BankTransferConfirmation(),
          ),
        );
        break;
      case PaymentMethod.eWallet:
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Integrasi E-Wallet belum tersedia')),
        );
        break;
      case PaymentMethod.card:
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Integrasi Kartu belum tersedia')),
        );
        break;
      case PaymentMethod.cod:
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Pesanan dikonfirmasi. Tunggu konfirmasi dari penjual.'),
            backgroundColor: AppColors.green,
          ),
        );
        break;
      case PaymentMethod.other:
        break;
    }
  }
}

// ════════════════════════════════════════════════════════════════
// BANK TRANSFER CONFIRMATION
// ════════════════════════════════════════════════════════════════
class _BankTransferConfirmation extends StatelessWidget {
  const _BankTransferConfirmation();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        title: const Text('Konfirmasi Transfer Bank'),
        backgroundColor: AppColors.green,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Success Icon
            Center(
              child: Container(
                width: 80,
                height: 80,
                decoration: BoxDecoration(
                  color: AppColors.greenLight,
                  borderRadius: BorderRadius.circular(40),
                ),
                child: const Center(
                  child: Icon(
                    Icons.check_circle,
                    color: AppColors.green,
                    size: 40,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 24),

            // Title
            Center(
              child: Text(
                'Pesanan Berhasil Dibuat',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: AppColors.gray900,
                ),
              ),
            ),
            const SizedBox(height: 8),
            Center(
              child: Text(
                'Silakan lakukan transfer bank sesuai detail di bawah',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 13,
                  color: AppColors.gray600,
                ),
              ),
            ),
            const SizedBox(height: 32),

            // Bank Details
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.borderMd),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Detail Transfer',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: AppColors.gray900,
                    ),
                  ),
                  const SizedBox(height: 16),
                  _buildDetailRow('Bank:', 'BCA / Mandiri / BNI'),
                  const SizedBox(height: 12),
                  _buildDetailRow('Nomor Rekening:', '1234567890'),
                  const SizedBox(height: 12),
                  _buildDetailRow('Atas Nama:', 'Teman Produktif Lokal'),
                  const SizedBox(height: 12),
                  _buildDetailRow('Jumlah Transfer:', 'Rp 500.000', isBold: true),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // Important Notes
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.amberLight,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '⚠️  Penting',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppColors.amber,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '• Transfer harus tepat sesuai jumlah yang tertera\n• Gunakan keterangan unik agar mudah diidentifikasi\n• Pesanan akan dikonfirmasi dalam 1x24 jam setelah pembayaran diterima\n• Simpan bukti transfer untuk referensi',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 11,
                      color: AppColors.amber,
                      height: 1.6,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 32),

            // Action Buttons
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () => Navigator.of(context).popUntil(
                  (route) => route.isFirst,
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.green,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                child: Text(
                  'Kembali ke Beranda',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                onPressed: () => Navigator.of(context).pushNamed(AppRoutes.orderHistory),
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                  side: const BorderSide(color: AppColors.green, width: 1.5),
                ),
                child: Text(
                  'Lihat Pesanan Saya',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppColors.green,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDetailRow(String label, String value, {bool isBold = false}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Text(
          label,
          style: GoogleFonts.plusJakartaSans(
            fontSize: 12,
            color: AppColors.gray600,
          ),
        ),
        Text(
          value,
          style: GoogleFonts.plusJakartaSans(
            fontSize: 13,
            fontWeight: isBold ? FontWeight.w700 : FontWeight.w600,
            color: AppColors.gray900,
          ),
        ),
      ],
    );
  }
}
