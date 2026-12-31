import 'dart:typed_data';

import 'package:flutter/material.dart';
import '../../../setup_guide/presentation/setup_tour.dart';
import 'package:go_router/go_router.dart';
import '../../../../shared/widgets/app_system_ui.dart';
import '../../../../shared/widgets/app_scroll_aware_header.dart';
import '../../../../utils/app_assets.dart';
import '../../../../utils/app_version.dart';
import '../../../../utils/color.dart';
import '../../../business/domain/business_profile.dart';
import '../widgets/more_components.dart';

class MorePage extends StatefulWidget {
  final String userName, email, month;
  final String? businessName;
  final VoidCallback onLogout;
  final bool busy;
  final BusinessRepository businessRepository;
  const MorePage({
    super.key,
    required this.userName,
    required this.email,
    required this.month,
    required this.businessName,
    required this.onLogout,
    required this.busy,
    required this.businessRepository,
  });

  @override
  State<MorePage> createState() => _MorePageState();
}

class _MorePageState extends State<MorePage> {
  final _scrollController = ScrollController();
  late final Future<Uint8List?> _logo = widget.businessRepository.logo();

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnnotatedRegion(
    value: AppSystemUi.lightCanvas,
    child: ColoredBox(
      color: Colors.white,
      child: SafeArea(
        bottom: false,
        child: Column(
          children: [
            AppScrollAwareHeader(
              controller: _scrollController,
              child: const ColoredBox(
                color: Colors.white,
                child: Padding(
                  padding: EdgeInsets.fromLTRB(20, 14, 20, 14),
                  child: SizedBox(
                    width: double.infinity,
                    child: Text('Lainnya', style: appHeaderTitleStyle),
                  ),
                ),
              ),
            ),
            Expanded(
              child: ListView(
                controller: _scrollController,
                padding: const EdgeInsets.fromLTRB(20, 6, 20, 28),
                children: [
                  SetupTourAnchor(
                    id: 'entry-workspace',
                    child: _BusinessHeaderCard(
                      businessName: widget.businessName,
                      userName: widget.userName,
                      logo: _logo,
                      onTap: () => context.push('/more/business'),
                    ),
                  ),
                  const SizedBox(height: 18),
                  const _GroupLabel('Kelola Usaha'),
                  MoreMenuGroup(
                    children: [
                      MoreMenuTile(
                        icon: Icons.route_outlined,
                        title: 'Panduan Awal',
                        subtitle: 'Langkah menyiapkan usaha',
                        color: AppColors.menuGreen,
                        onTap: () => context.push('/more/getting-started'),
                      ),
                      SetupTourAnchor(
                        id: 'entry-store',
                        child: MoreMenuTile(
                          icon: Icons.storefront_outlined,
                          title: 'Mitra Toko',
                          subtitle: 'Kelola data toko titip jual',
                          color: AppColors.menuGreen,
                          onTap: () => context.push('/more/stores'),
                        ),
                      ),
                      MoreMenuTile(
                        icon: Icons.event_note_outlined,
                        title: 'Pengingat',
                        subtitle: 'Jadwal kunjungan & kedaluwarsa',
                        color: AppColors.menuBlue,
                        onTap: () => context.push('/more/reminders'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  const _GroupLabel('Perangkat & Paket'),
                  MoreMenuGroup(
                    children: [
                      MoreMenuTile(
                        icon: Icons.print_outlined,
                        title: 'Perangkat Printer',
                        subtitle: 'Panduan cetak & berbagi bukti',
                        color: AppColors.menuPurple,
                        onTap: () => context.push('/more/printer'),
                      ),
                      MoreMenuTile(
                        icon: Icons.workspace_premium_outlined,
                        title: 'Langganan',
                        subtitle: 'Paket & tagihan NIVORA',
                        color: AppColors.menuGold,
                        onTap: () => context.push('/more/subscription'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  const _GroupLabel('Pengaturan & Bantuan'),
                  MoreMenuGroup(
                    children: [
                      MoreMenuTile(
                        icon: Icons.settings_outlined,
                        title: 'Pengaturan',
                        subtitle: 'Akun, usaha, dan aplikasi',
                        color: AppColors.menuPurple,
                        onTap: () => context.push(
                          '/more/settings',
                          extra: widget.businessName,
                        ),
                      ),
                      MoreMenuTile(
                        icon: Icons.help_outline,
                        title: 'Bantuan',
                        subtitle: 'Pusat bantuan & kontak kami',
                        color: AppColors.menuBlue,
                        onTap: () => context.push('/more/support'),
                      ),
                      MoreMenuTile(
                        icon: Icons.info_outline,
                        title: 'Tentang Aplikasi',
                        subtitle: 'Syarat, kebijakan, dan lainnya',
                        color: AppColors.menuGreen,
                        onTap: () => context.push('/more/about'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _BusinessHeaderCard extends StatelessWidget {
  final String? businessName;
  final String userName;
  final Future<Uint8List?> logo;
  final VoidCallback onTap;

  const _BusinessHeaderCard({
    required this.businessName,
    required this.userName,
    required this.logo,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final configured = businessName?.trim().isNotEmpty == true;
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        boxShadow: const [
          BoxShadow(
            color: Color(0x260B713C),
            blurRadius: 22,
            offset: Offset(0, 10),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(18),
        child: Material(
          color: Colors.transparent,
          child: Ink(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Color(0xFF064831),
                  Color(0xFF08763D),
                  Color(0xFF0B9842),
                ],
              ),
            ),
            child: InkWell(
              onTap: onTap,
              child: Stack(
                children: [
                  const Positioned.fill(
                    child: IgnorePointer(
                      child: CustomPaint(painter: _BusinessCardPattern()),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 17, 18, 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 3,
                              height: 14,
                              color: const Color(0xFF9FF0B2),
                            ),
                            const SizedBox(width: 8),
                            const Text(
                              'PROFIL USAHA',
                              style: TextStyle(
                                color: Color(0xFFE0F7E7),
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 1.5,
                              ),
                            ),
                            const Spacer(),
                            const Icon(
                              Icons.arrow_outward_rounded,
                              color: Colors.white,
                              size: 21,
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    configured
                                        ? businessName!.trim()
                                        : 'Usaha belum disiapkan',
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 24,
                                      fontWeight: FontWeight.w800,
                                      height: 1.12,
                                    ),
                                  ),
                                  const SizedBox(height: 5),
                                  Text(
                                    'Dikelola oleh $userName',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: Color(0xFFD7F3E0),
                                      fontSize: 13,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 12),
                            FutureBuilder<Uint8List?>(
                              future: logo,
                              builder: (context, snapshot) => Container(
                                width: 58,
                                height: 58,
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(
                                    color: Colors.white.withValues(alpha: .9),
                                    width: 2.5,
                                  ),
                                  boxShadow: const [
                                    BoxShadow(
                                      color: Color(0x33006426),
                                      blurRadius: 16,
                                      offset: Offset(0, 6),
                                    ),
                                  ],
                                ),
                                child: snapshot.hasData && snapshot.data != null
                                    ? Image.memory(
                                        snapshot.data!,
                                        fit: BoxFit.contain,
                                      )
                                    : Image.asset(
                                        AppAssets.logo,
                                        fit: BoxFit.contain,
                                      ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        Container(
                          height: 1,
                          color: Colors.white.withValues(alpha: .2),
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            const Icon(
                              Icons.edit_outlined,
                              size: 15,
                              color: Colors.white,
                            ),
                            const SizedBox(width: 7),
                            Text(
                              configured
                                  ? 'Kelola profil usaha'
                                  : 'Lengkapi profil usaha',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _BusinessCardPattern extends CustomPainter {
  const _BusinessCardPattern();

  @override
  void paint(Canvas canvas, Size size) {
    final band = Path()
      ..moveTo(size.width * .79, 0)
      ..lineTo(size.width * .97, 0)
      ..lineTo(size.width * .59, size.height)
      ..lineTo(size.width * .41, size.height)
      ..close();
    canvas.drawPath(band, Paint()..color = const Color(0x13FFFFFF));

    final narrowBand = Path()
      ..moveTo(size.width * .98, 0)
      ..lineTo(size.width * 1.04, 0)
      ..lineTo(size.width * .66, size.height)
      ..lineTo(size.width * .60, size.height)
      ..close();
    canvas.drawPath(narrowBand, Paint()..color = const Color(0x1BFFFFFF));

    canvas.drawLine(
      Offset(size.width * .73, 0),
      Offset(size.width * .35, size.height),
      Paint()
        ..color = const Color(0x24FFFFFF)
        ..strokeWidth = 1,
    );
  }

  @override
  bool shouldRepaint(covariant _BusinessCardPattern oldDelegate) => false;
}

class MoreSettingsPage extends StatelessWidget {
  final String userName, email;
  final String? businessName;
  final VoidCallback onLogout;
  final bool busy;
  const MoreSettingsPage({
    super.key,
    required this.userName,
    required this.email,
    required this.businessName,
    required this.onLogout,
    required this.busy,
  });
  @override
  Widget build(BuildContext context) => MoreScaffold(
    title: 'Pengaturan',
    child: ListView(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
      children: [
        const _GroupLabel('Akun'),
        MoreMenuGroup(
          children: [
            MoreMenuTile(
              icon: Icons.person_outline,
              title: 'Profil Akun',
              subtitle: userName,
              color: AppColors.menuGreen,
              onTap: () => context.push('/more/profile'),
            ),
            MoreMenuTile(
              icon: Icons.lock_outline,
              title: 'Ubah Password',
              color: AppColors.menuPurple,
              onTap: () => context.push('/more/change-password'),
            ),
          ],
        ),
        const SizedBox(height: 20),
        const _GroupLabel('Usaha'),
        MoreMenuGroup(
          children: [
            MoreMenuTile(
              icon: Icons.storefront_outlined,
              title: 'Profil Usaha',
              subtitle: businessName ?? 'Usaha belum disiapkan',
              color: AppColors.menuGreen,
              onTap: () => context.push('/more/business'),
            ),
            MoreMenuTile(
              icon: Icons.receipt_long_outlined,
              title: 'Pengaturan Struk',
              subtitle: 'Nama, kontak, alamat, dan catatan kaki',
              color: AppColors.menuGold,
              onTap: () => context.push('/more/receipt'),
            ),
          ],
        ),
        const SizedBox(height: 20),
        const _GroupLabel('Aplikasi'),
        MoreMenuGroup(
          children: [
            MoreMenuTile(
              icon: Icons.notifications_outlined,
              title: 'Notifikasi',
              subtitle: 'Pengingat dan notifikasi perangkat',
              color: AppColors.menuBlue,
              onTap: () => context.push('/more/notifications'),
            ),
            MoreMenuTile(
              icon: Icons.language_outlined,
              title: 'Bahasa',
              subtitle: 'Bahasa Indonesia',
              color: AppColors.menuPurple,
              onTap: () => context.push('/more/language'),
            ),
            MoreMenuTile(
              icon: Icons.description_outlined,
              title: 'Syarat & Ketentuan',
              color: AppColors.menuGold,
              onTap: () => context.push('/more/terms'),
            ),
            MoreMenuTile(
              icon: Icons.privacy_tip_outlined,
              title: 'Kebijakan Privasi',
              color: AppColors.menuGreen,
              onTap: () => context.push('/more/privacy'),
            ),
            MoreMenuTile(
              icon: Icons.help_outline,
              title: 'Pusat Bantuan',
              color: AppColors.menuBlue,
              onTap: () => context.push('/more/support'),
            ),
            MoreMenuTile(
              icon: Icons.help_center_outlined,
              title: 'Pertanyaan Umum (FAQ)',
              color: AppColors.menuPurple,
              onTap: () => context.push('/more/faq'),
            ),
          ],
        ),
        const SizedBox(height: 22),
        MoreMenuGroup(
          children: [
            MoreMenuTile(
              icon: Icons.logout_rounded,
              title: busy ? 'Memproses…' : 'Keluar',
              color: AppColors.danger,
              onTap: busy ? null : onLogout,
            ),
          ],
        ),
      ],
    ),
  );
}

class _GroupLabel extends StatelessWidget {
  final String title;
  const _GroupLabel(this.title);
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Text(
      title,
      style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
    ),
  );
}

class MoreProfilePage extends StatelessWidget {
  final String userName, email;
  const MoreProfilePage({
    super.key,
    required this.userName,
    required this.email,
  });
  @override
  Widget build(BuildContext context) => MoreScaffold(
    title: 'Profil Akun',
    child: ListView(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
      children: [
        MoreMenuGroup(
          children: [
            MoreMenuTile(
              icon: Icons.person_outline,
              title: 'Nama Lengkap',
              subtitle: userName,
              color: AppColors.menuGreen,
              trailing: const SizedBox.shrink(),
            ),
            MoreMenuTile(
              icon: Icons.mail_outline,
              title: 'Email',
              subtitle: email,
              color: AppColors.menuBlue,
              trailing: const SizedBox.shrink(),
            ),
          ],
        ),
        const SizedBox(height: 24),
        MoreMenuGroup(
          children: [
            MoreMenuTile(
              icon: Icons.delete_forever_outlined,
              title: 'Hapus Akun',
              subtitle: 'Hapus akun dan seluruh data usaha',
              color: AppColors.danger,
              onTap: () => context.push('/more/delete-account'),
            ),
          ],
        ),
      ],
    ),
  );
}

class MoreAboutPage extends StatelessWidget {
  const MoreAboutPage({super.key});
  @override
  Widget build(BuildContext context) {
    final topInset = MediaQuery.paddingOf(context).top;
    return AnnotatedRegion(
      value: AppSystemUi.darkCanvas,
      child: Scaffold(
        backgroundColor: Colors.white,
        body: SafeArea(
          top: false,
          child: CustomScrollView(
            slivers: [
              SliverToBoxAdapter(
                child: SizedBox(
                  height: 326,
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      Positioned.fill(
                        child: Image.asset(
                          AppAssets.aboutHeader,
                          fit: BoxFit.fill,
                          alignment: Alignment.topCenter,
                        ),
                      ),
                      Positioned(
                        top: topInset + 8,
                        left: 20,
                        right: 20,
                        child: Row(
                          children: [
                            Material(
                              color: Colors.white.withValues(alpha: .12),
                              borderRadius: BorderRadius.circular(14),
                              child: InkWell(
                                borderRadius: BorderRadius.circular(14),
                                onTap: () => Navigator.of(context).maybePop(),
                                child: const SizedBox(
                                  width: 44,
                                  height: 44,
                                  child: Icon(
                                    Icons.arrow_back_ios_new_rounded,
                                    color: Colors.white,
                                    size: 21,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 14),
                            const Text(
                              'Tentang Aplikasi',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 20,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Positioned(
                        top: topInset + 76,
                        left: 0,
                        right: 0,
                        child: Column(
                          children: [
                            Container(
                              width: 112,
                              height: 112,
                              padding: const EdgeInsets.all(18),
                              decoration: BoxDecoration(
                                gradient: const LinearGradient(
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                  colors: [
                                    Color(0xFF11A83A),
                                    Color(0xFF006B2C),
                                  ],
                                ),
                                borderRadius: BorderRadius.circular(30),
                                border: Border.all(
                                  color: Colors.white,
                                  width: 3,
                                ),
                                boxShadow: const [
                                  BoxShadow(
                                    color: Color(0x33006426),
                                    blurRadius: 16,
                                    offset: Offset(0, 6),
                                  ),
                                ],
                              ),
                              child: Image.asset(
                                AppAssets.logo,
                                fit: BoxFit.contain,
                              ),
                            ),
                            const SizedBox(height: 6),
                            const Text(
                              'NIVORA',
                              style: TextStyle(
                                color: Color(0xFF004B1B),
                                fontSize: 40,
                                height: 1,
                                fontWeight: FontWeight.w900,
                                letterSpacing: -1.3,
                              ),
                            ),
                            const SizedBox(height: 5),
                            const Text(
                              'BUSINESS MANAGEMENT PLATFORM',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: Color(0xFF66696D),
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                letterSpacing: 1.2,
                              ),
                            ),
                            const SizedBox(height: 5),
                            const Text(
                              'Versi $appVersion',
                              style: TextStyle(
                                color: Color(0xFF66696D),
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(24, 2, 24, 0),
                sliver: SliverList.list(
                  children: [
                    const Text(
                      'NIVORA adalah platform manajemen bisnis titip jual (konsinyasi) yang membantu pemilik usaha, brand, dan UMKM mengelola produk, penitipan, penjualan, stok, pembayaran, dan laporan secara lebih mudah, terstruktur, dan real-time.',
                      style: TextStyle(
                        color: Color(0xFF303238),
                        fontSize: 16,
                        height: 1.45,
                      ),
                    ),
                    const SizedBox(height: 22),
                    const _AboutFeatures(),
                    const SizedBox(height: 24),
                    MoreMenuGroup(
                      children: [
                        MoreMenuTile(
                          icon: Icons.description_outlined,
                          title: 'Syarat & Ketentuan',
                          color: AppColors.menuGold,
                          onTap: () => context.push('/more/terms'),
                        ),
                        MoreMenuTile(
                          icon: Icons.privacy_tip_outlined,
                          title: 'Kebijakan Privasi',
                          color: AppColors.menuGreen,
                          onTap: () => context.push('/more/privacy'),
                        ),
                        MoreMenuTile(
                          icon: Icons.help_outline,
                          title: 'Pusat Bantuan',
                          color: AppColors.menuBlue,
                          onTap: () => context.push('/more/support'),
                        ),
                        MoreMenuTile(
                          icon: Icons.help_center_outlined,
                          title: 'Pertanyaan Umum (FAQ)',
                          color: AppColors.menuPurple,
                          onTap: () => context.push('/more/faq'),
                        ),
                        MoreMenuTile(
                          icon: Icons.delete_outline,
                          title: 'Panduan Hapus Akun',
                          color: AppColors.menuRed,
                          onTap: () => context.push('/more/deletion-info'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SliverToBoxAdapter(child: SizedBox(height: 16)),
            ],
          ),
        ),
      ),
    );
  }
}

class _AboutFeatures extends StatelessWidget {
  const _AboutFeatures();

  static const _items = [
    (AppAssets.homeProduct, 'Titip Produk'),
    (AppAssets.homeRegister, 'Penjualan'),
    (AppAssets.homeConsignment, 'Penarikan'),
    (AppAssets.homeReport, 'Laporan'),
  ];

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      for (final item in _items)
        Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 2),
            child: Column(
              children: [
                Image.asset(
                  item.$1,
                  width: 48,
                  height: 48,
                  fit: BoxFit.contain,
                ),
                const SizedBox(height: 7),
                Text(
                  item.$2,
                  maxLines: 2,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Color(0xFF303238),
                    fontSize: 12,
                    height: 1.2,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ),
    ],
  );
}
