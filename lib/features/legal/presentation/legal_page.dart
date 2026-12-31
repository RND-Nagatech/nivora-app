import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../shared/widgets/app_scroll_aware_header.dart';
import '../../../shared/widgets/app_system_ui.dart';
import '../../../utils/app_assets.dart';
import '../../../utils/injector.dart';
import '../../../utils/legal_version.dart';
import '../domain/legal_document.dart';
import 'legal_bloc.dart';

const _deep = Color(0xFF10472E);
const _green = Color(0xFF187044);
const _lime = Color(0xFFB7EE42);
const _muted = Color(0xFF52665B);
const _line = Color(0xFFDBE7DE);
const _canvas = Color(0xFFF4F8F4);

IconData _documentIcon(String slug) => switch (slug) {
  'kebijakan-privasi' => Icons.privacy_tip_outlined,
  'syarat-dan-ketentuan' => Icons.description_outlined,
  'support' => Icons.support_agent_rounded,
  'faq' => Icons.help_center_outlined,
  'hapus-akun' => Icons.manage_accounts_outlined,
  _ => Icons.article_outlined,
};

String _description(String slug) => switch (slug) {
  'kebijakan-privasi' =>
    'Pelajari bagaimana data Anda diproses dan pilihan yang tersedia.',
  'syarat-dan-ketentuan' =>
    'Ketentuan penggunaan layanan dan tanggung jawab pengguna.',
  'support' => 'Temukan bantuan untuk akun dan penggunaan NIVORA.',
  'faq' => 'Pertanyaan umum dan langkah penyelesaian penggunaan NIVORA.',
  'hapus-akun' => 'Panduan menghapus akun dan data usaha Anda.',
  _ => 'Dokumen layanan NIVORA.',
};

class LegalPage extends StatelessWidget {
  final String slug;
  const LegalPage({super.key, required this.slug});

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => getIt<LegalBloc>()..add(const LegalStarted()),
    child: _LegalView(slug: slug),
  );
}

class _LegalView extends StatefulWidget {
  final String slug;
  const _LegalView({required this.slug});

  @override
  State<_LegalView> createState() => _LegalViewState();
}

class _LegalViewState extends State<_LegalView> {
  final _scroll = ScrollController();

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => BlocBuilder<LegalBloc, LegalState>(
    builder: (context, state) {
      final docs = state.content?.documents;
      LegalDocument? document;
      for (final item in docs ?? const <LegalDocument>[]) {
        if (item.slug == widget.slug) document = item;
      }
      return AnnotatedRegion(
        value: AppSystemUi.lightCanvas,
        child: Scaffold(
          backgroundColor: _canvas,
          body: SafeArea(
            child: Column(
              children: [
                AppScrollAwareHeader(
                  controller: _scroll,
                  child: ColoredBox(
                    color: _canvas,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(12, 8, 16, 8),
                      child: Row(
                        children: [
                          IconButton(
                            onPressed: () => Navigator.of(context).maybePop(),
                            tooltip: 'Kembali',
                            icon: const Icon(
                              Icons.arrow_back_ios_new_rounded,
                              size: 20,
                            ),
                          ),
                          const SizedBox(width: 8),
                          const Expanded(
                            child: Text(
                              'Legal & Bantuan',
                              style: appHeaderTitleStyle,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                Expanded(
                  child: document == null
                      ? Center(
                          child: state.error != null
                              ? Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(state.error!),
                                    TextButton(
                                      onPressed: () => context
                                          .read<LegalBloc>()
                                          .add(const LegalStarted()),
                                      child: const Text('Coba lagi'),
                                    ),
                                  ],
                                )
                              : docs == null
                              ? const CircularProgressIndicator()
                              : const Text('Dokumen tidak ditemukan.'),
                        )
                      : Center(
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 760),
                            child: ListView(
                              controller: _scroll,
                              padding: const EdgeInsets.fromLTRB(
                                18,
                                16,
                                18,
                                32,
                              ),
                              children: [
                                _LegalHero(document: document),
                                const SizedBox(height: 18),
                                Container(
                                  padding: const EdgeInsets.all(20),
                                  decoration: _surface(),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: [
                                      for (
                                        var i = 0;
                                        i < document.sections.length;
                                        i++
                                      ) ...[
                                        if (i > 0)
                                          const Divider(
                                            height: 32,
                                            color: _line,
                                          ),
                                        if (widget.slug == 'faq') ...[
                                          Container(
                                            width: 30,
                                            height: 30,
                                            alignment: Alignment.center,
                                            decoration: const BoxDecoration(
                                              color: Color(0xFFE0EFDF),
                                              shape: BoxShape.circle,
                                            ),
                                            child: const Text(
                                              'Q',
                                              style: TextStyle(
                                                color: _green,
                                                fontSize: 12,
                                                fontWeight: FontWeight.w800,
                                              ),
                                            ),
                                          ),
                                          const SizedBox(height: 10),
                                        ] else
                                          Text(
                                            (i + 1).toString().padLeft(2, '0'),
                                            style: const TextStyle(
                                              color: _green,
                                              fontSize: 12,
                                              fontWeight: FontWeight.w800,
                                            ),
                                          ),
                                        const SizedBox(height: 4),
                                        Text(
                                          document.sections[i].title,
                                          style: const TextStyle(
                                            color: _deep,
                                            fontSize: 19,
                                            fontWeight: FontWeight.w800,
                                            height: 1.25,
                                          ),
                                        ),
                                        const SizedBox(height: 8),
                                        SelectableText(
                                          document.sections[i].body,
                                          style: const TextStyle(
                                            color: _muted,
                                            fontSize: 15,
                                            height: 1.6,
                                          ),
                                        ),
                                      ],
                                      if (widget.slug == 'support' ||
                                          widget.slug == 'hapus-akun') ...[
                                        const Divider(height: 32, color: _line),
                                        const Text(
                                          'Kontak dukungan',
                                          style: TextStyle(
                                            color: _deep,
                                            fontSize: 19,
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                        TextButton.icon(
                                          onPressed: () => context
                                              .read<LegalBloc>()
                                              .add(const LegalEmailRequested()),
                                          icon: const Icon(Icons.mail_outline),
                                          label: Text(state.content!.email),
                                        ),
                                        Text(
                                          state.content!.phone,
                                          style: const TextStyle(color: _muted),
                                        ),
                                        Text(
                                          state.content!.address,
                                          style: const TextStyle(color: _muted),
                                        ),
                                      ],
                                      if (state.error != null)
                                        Text(
                                          state.error!,
                                          style: const TextStyle(
                                            color: Colors.red,
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 22),
                                const Text(
                                  'Dokumen lainnya',
                                  style: TextStyle(
                                    color: _deep,
                                    fontSize: 20,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                const SizedBox(height: 10),
                                for (final other in docs!)
                                  if (other.slug != widget.slug)
                                    Padding(
                                      padding: const EdgeInsets.only(bottom: 8),
                                      child: Material(
                                        color: Colors.white,
                                        borderRadius: BorderRadius.circular(16),
                                        child: InkWell(
                                          borderRadius: BorderRadius.circular(
                                            16,
                                          ),
                                          onTap: () =>
                                              Navigator.of(context).push(
                                                MaterialPageRoute<void>(
                                                  builder: (_) => LegalPage(
                                                    slug: other.slug,
                                                  ),
                                                ),
                                              ),
                                          child: Padding(
                                            padding: const EdgeInsets.all(14),
                                            child: Row(
                                              children: [
                                                Icon(
                                                  _documentIcon(other.slug),
                                                  color: _green,
                                                ),
                                                const SizedBox(width: 12),
                                                Expanded(
                                                  child: Text(
                                                    other.title,
                                                    style: const TextStyle(
                                                      color: _deep,
                                                      fontWeight:
                                                          FontWeight.w700,
                                                    ),
                                                  ),
                                                ),
                                                const Icon(
                                                  Icons.chevron_right_rounded,
                                                  color: _green,
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                              ],
                            ),
                          ),
                        ),
                ),
              ],
            ),
          ),
        ),
      );
    },
  );
}

BoxDecoration _surface() => BoxDecoration(
  color: Colors.white,
  borderRadius: BorderRadius.circular(20),
  border: Border.all(color: _line),
  boxShadow: const [
    BoxShadow(color: Color(0x0A18362A), blurRadius: 18, offset: Offset(0, 5)),
  ],
);

class _LegalHero extends StatelessWidget {
  final LegalDocument document;
  const _LegalHero({required this.document});

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(22),
    decoration: BoxDecoration(
      gradient: const LinearGradient(
        colors: [_deep, _green],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ),
      borderRadius: BorderRadius.circular(24),
    ),
    child: Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'PUSAT LEGAL & BANTUAN',
                style: TextStyle(
                  color: _lime,
                  fontSize: 10,
                  letterSpacing: 1.4,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                document.title,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 27,
                  height: 1.15,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                _description(document.slug),
                style: const TextStyle(color: Color(0xFFE0F1E5), height: 1.45),
              ),
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.white30),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Text(
                  'Dokumen $legalVersion',
                  style: TextStyle(color: Colors.white, fontSize: 12),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        Container(
          width: 62,
          height: 62,
          decoration: BoxDecoration(
            color: const Color(0xFFE3F2E9),
            borderRadius: BorderRadius.circular(17),
          ),
          child: Image.asset(
            AppAssets.logo,
            fit: BoxFit.contain,
            excludeFromSemantics: true,
          ),
        ),
      ],
    ),
  );
}
