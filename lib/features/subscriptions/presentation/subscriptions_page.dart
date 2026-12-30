import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../routing/app_routes.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../shared/widgets/app_dialog.dart';
import '../../../utils/color.dart';
import '../../more/presentation/widgets/more_components.dart';
import '../domain/subscription_snapshot.dart';
import 'subscriptions_bloc.dart';
import 'subscriptions_event.dart';
import 'subscriptions_state.dart';

class SubscriptionsPage extends StatefulWidget {
  const SubscriptionsPage({super.key});
  @override
  State<SubscriptionsPage> createState() => _SubscriptionsPageState();
}

class _SubscriptionsPageState extends State<SubscriptionsPage>
    with WidgetsBindingObserver {
  bool annual = false;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && mounted) {
      final bloc = context.read<SubscriptionsBloc>();
      if (bloc.state.snapshot?.invoices.any((i) => i.status == 'pending') ==
              true &&
          !bloc.state.busy) {
        bloc.add(const SubscriptionRequested(sync: true));
      }
    }
  }

  String money(int value) =>
      'Rp${value.toString().replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (m) => '.')}';
  String date(DateTime value) {
    final d = value.toLocal();
    const months = [
      'Januari',
      'Februari',
      'Maret',
      'April',
      'Mei',
      'Juni',
      'Juli',
      'Agustus',
      'September',
      'Oktober',
      'November',
      'Desember',
    ];
    return '${d.day} ${months[d.month - 1]} ${d.year}';
  }

  Future<void> openPayment(String? value) async {
    final uri = Uri.tryParse(value ?? '');
    if (uri == null || uri.scheme != 'https' || uri.host.isEmpty) return;
    var ok = false;
    try {
      ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      // Keep the invoice available if no browser can open the link.
    }
    if (!ok && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Tautan pembayaran belum dapat dibuka.')),
      );
    }
  }

  Future<void> choose(SubscriptionPlan plan) async {
    final cycle = annual ? 'annual' : 'monthly';
    final price = annual ? plan.annualPrice : plan.monthlyPrice;
    final confirmed = await showAppDialog<bool>(
      context: context,
      builder: (dialog) => AppDialog(
        title: 'Pilih paket ${plan.name}',
        icon: Icons.workspace_premium_outlined,
        message:
            'Pembayaran ${money(price)} untuk ${annual ? '12 bulan' : '1 bulan'} diproses melalui SingaPay. Paket aktif setelah pembayaran terverifikasi.',
        actions: [
          AppDialogAction(
            label: 'Kembali',
            onPressed: () => Navigator.pop(dialog, false),
          ),
          AppDialogAction(
            label: 'Lanjutkan',
            primary: true,
            onPressed: () => Navigator.pop(dialog, true),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) {
      context.read<SubscriptionsBloc>().add(
        SubscriptionCheckoutRequested(plan.key, cycle),
      );
    }
  }

  static const featureLabels = {
    'core': 'Produk, mitra toko, dan penitipan',
    'reminders': 'Pengingat kunjungan dan kedaluwarsa',
    'maps': 'Lokasi toko di Maps',
    'inspection': 'Pengecekan hasil penjualan',
    'settlement': 'Penjualan di mitra toko',
    'printing': 'Cetak struk',
    'reports': 'Laporan operasional',
    'pdf': 'Ekspor PDF',
    'history': 'Riwayat transaksi',
    'analytics': 'Analitik toko dan produk',
    'excel': 'Ekspor Excel',
    'advancedFilters': 'Filter laporan lanjutan',
    'workspaceLogo': 'Logo usaha pada struk & laporan',
  };
  List<String> benefits(SubscriptionPlan plan) => [
    '${plan.limits['activeStores']} mitra toko aktif',
    '${plan.limits['activeProducts']} produk aktif',
    if (plan.key == 'free') ...[
      '${plan.limits['newConsignmentsPerMonth']} penitipan baru per bulan',
      '${plan.limits['printsPerMonth']} cetak struk per bulan',
      'Ringkasan laporan 90 hari',
    ],
    for (final key in plan.features)
      if (featureLabels.containsKey(key)) featureLabels[key]!,
    if (plan.key == 'pro') '${plan.limits['devices']} perangkat login',
  ];

  @override
  Widget build(BuildContext context) => MoreScaffold(
    title: 'Langganan',
    trailing: IconButton(
      tooltip: 'Periksa pembayaran',
      icon: const Icon(Icons.refresh_rounded),
      onPressed: () => context.read<SubscriptionsBloc>().add(
        const SubscriptionRequested(sync: true),
      ),
    ),
    child: BlocConsumer<SubscriptionsBloc, SubscriptionsState>(
      listenWhen: (a, b) =>
          b.createdInvoice != null && a.createdInvoice != b.createdInvoice,
      listener: (context, state) async {
        final invoice = state.createdInvoice!;
        if (invoice.paymentUrl != null) await openPayment(invoice.paymentUrl);
      },
      builder: (context, state) {
        final data = state.snapshot;
        if (data == null) {
          if (state.status != SubscriptionsStatus.failure) {
            return const Center(child: CircularProgressIndicator());
          }
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    state.error ?? 'Langganan belum dapat dimuat.',
                    textAlign: TextAlign.center,
                  ),
                  TextButton(
                    onPressed: () => context.read<SubscriptionsBloc>().add(
                      const SubscriptionRequested(),
                    ),
                    child: const Text('Coba lagi'),
                  ),
                ],
              ),
            ),
          );
        }
        final trial = data.status == 'trialing';
        return ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
          children: [
            Container(
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF16864A), Color(0xFF086036)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(22),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Paket saat ini',
                    style: TextStyle(color: Color(0xFFD7F2E2), fontSize: 13),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    data.planName == null
                        ? 'Belum ada paket'
                        : '${data.planName}${trial ? ' · Uji coba' : ''}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 25,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    !data.workspaceReady
                        ? 'Siapkan profil usaha untuk memulai uji coba.'
                        : !data.allowed
                        ? 'Masa akses telah berakhir. Pilih paket untuk melanjutkan.'
                        : trial
                        ? 'Semua fitur Pro tersedia selama 14 hari.'
                        : 'Akses paket sedang aktif.',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 14,
                      height: 1.4,
                    ),
                  ),
                  if (data.endsAt != null) ...[
                    const SizedBox(height: 14),
                    Text(
                      data.allowed
                          ? 'Berlaku sampai ${date(data.endsAt!)}'
                          : 'Berakhir ${date(data.endsAt!)}',
                      style: const TextStyle(
                        color: Color(0xFFD7F2E2),
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            if (data.allowed && !trial) ...[
              const SizedBox(height: 12),
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton(
                  onPressed: () => context.go(AppRoutes.home),
                  child: const Text('Kembali ke beranda'),
                ),
              ),
            ],
            const SizedBox(height: 26),
            const Text(
              'Pilih paket',
              style: TextStyle(
                fontSize: 21,
                fontWeight: FontWeight.w800,
                color: Colors.black,
              ),
            ),
            const SizedBox(height: 5),
            const Text(
              'Sesuaikan dengan kebutuhan usaha kamu.',
              style: TextStyle(color: AppColors.muted, fontSize: 14),
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: const Color(0xFFF1F4F1),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                children: [
                  for (final option in [false, true])
                    Expanded(
                      child: InkWell(
                        borderRadius: BorderRadius.circular(11),
                        onTap: () => setState(() => annual = option),
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          decoration: BoxDecoration(
                            color: annual == option
                                ? Colors.white
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(11),
                            border: annual == option
                                ? Border.all(color: AppColors.border)
                                : null,
                          ),
                          child: Text(
                            option ? 'Tahunan' : 'Bulanan',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: annual == option
                                  ? AppColors.deepGreen
                                  : AppColors.muted,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            for (final plan in data.plans) ...[
              _PlanCard(
                plan: plan,
                annual: annual,
                price: money(annual ? plan.annualPrice : plan.monthlyPrice),
                benefits: benefits(plan),
                current: data.planKey == plan.key && data.allowed && !trial,
                canChoose:
                    plan.key != 'free' &&
                    data.workspaceReady &&
                    data.checkoutAvailable &&
                    !state.busy,
                onChoose: () => choose(plan),
              ),
              const SizedBox(height: 14),
            ],
            if (!data.checkoutAvailable)
              const Text(
                'Pembayaran belum tersedia. Paket dan harga tetap dapat dilihat.',
                style: TextStyle(color: AppColors.muted, height: 1.4),
              ),
            if (state.busy)
              const Padding(
                padding: EdgeInsets.all(12),
                child: Center(child: CircularProgressIndicator()),
              ),
            if (state.error != null)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Text(
                  state.error!,
                  style: const TextStyle(color: AppColors.danger),
                ),
              ),
            const SizedBox(height: 20),
            const Text(
              'Riwayat tagihan',
              style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 10),
            if (data.invoices.isEmpty)
              const Text(
                'Belum ada tagihan langganan.',
                style: TextStyle(color: AppColors.muted),
              )
            else
              for (final invoice in data.invoices)
                Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    border: Border.all(color: AppColors.border),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        invoice.number,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${money(invoice.amount)} · ${_invoiceStatus(invoice.status)}',
                        style: const TextStyle(color: AppColors.muted),
                      ),
                      if (invoice.status == 'pending' &&
                          invoice.paymentUrl != null)
                        TextButton(
                          onPressed: () => openPayment(invoice.paymentUrl),
                          child: const Text('Buka pembayaran'),
                        ),
                      if (invoice.status == 'pending' ||
                          invoice.status == 'creating')
                        TextButton(
                          onPressed: state.busy
                              ? null
                              : () => context.read<SubscriptionsBloc>().add(
                                  const SubscriptionRequested(sync: true),
                                ),
                          child: const Text('Periksa status'),
                        ),
                    ],
                  ),
                ),
          ],
        );
      },
    ),
  );
  String _invoiceStatus(String status) => switch (status) {
    'paid' => 'Lunas',
    'pending' => 'Menunggu pembayaran',
    'creating' => 'Sedang disiapkan',
    _ => status,
  };
}

class _PlanCard extends StatelessWidget {
  final SubscriptionPlan plan;
  final bool annual, current, canChoose;
  final String price;
  final List<String> benefits;
  final VoidCallback onChoose;
  const _PlanCard({
    required this.plan,
    required this.annual,
    required this.price,
    required this.benefits,
    required this.current,
    required this.canChoose,
    required this.onChoose,
  });
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(20),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      border: Border.all(
        color: plan.key == 'pro' ? AppColors.primary : AppColors.border,
      ),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          plan.name,
          style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 5),
        Text(
          plan.key == 'free'
              ? 'Untuk mengenal alur dasar'
              : plan.key == 'personal'
              ? 'Untuk usaha yang mulai berkembang'
              : 'Untuk pemantauan usaha yang lebih lengkap',
          style: const TextStyle(color: AppColors.muted, height: 1.4),
        ),
        const SizedBox(height: 14),
        Text.rich(
          TextSpan(
            children: [
              TextSpan(
                text: price,
                style: const TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.w800,
                  color: AppColors.deepGreen,
                ),
              ),
              if (plan.key != 'free')
                TextSpan(
                  text: annual ? ' / tahun' : ' / bulan',
                  style: const TextStyle(fontSize: 14, color: AppColors.muted),
                ),
            ],
          ),
        ),
        const Padding(
          padding: EdgeInsets.symmetric(vertical: 14),
          child: Divider(height: 1, color: AppColors.border),
        ),
        for (final benefit in benefits)
          Padding(
            padding: const EdgeInsets.only(bottom: 9),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  Icons.check_rounded,
                  size: 18,
                  color: AppColors.primary,
                ),
                const SizedBox(width: 9),
                Expanded(
                  child: Text(
                    benefit,
                    style: const TextStyle(fontSize: 14, height: 1.3),
                  ),
                ),
              ],
            ),
          ),
        if (plan.key != 'free') ...[
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: canChoose ? onChoose : null,
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.primary,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: Text(
                current ? 'Perpanjang ${plan.name}' : 'Pilih ${plan.name}',
              ),
            ),
          ),
        ] else
          const Text(
            'Paket dasar tersedia dalam katalog. Akses setelah uji coba memerlukan paket berbayar.',
            style: TextStyle(fontSize: 12, color: AppColors.muted, height: 1.4),
          ),
      ],
    ),
  );
}
