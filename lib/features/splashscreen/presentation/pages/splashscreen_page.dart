import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../bloc/splashscreen_bloc.dart';
import '../bloc/splashscreen_event.dart';
import '../bloc/splashscreen_state.dart';
import '../widgets/splashscreen_brand.dart';
import '../widgets/splashscreen_footer.dart';
import '../widgets/splashscreen_navigation_listener.dart';
import '../widgets/splashscreen_style.dart';

class SplashscreenPage extends StatelessWidget {
  final Future<void> Function() onContinue;

  const SplashscreenPage({super.key, required this.onContinue});

  @override
  Widget build(BuildContext context) => AnnotatedRegion<SystemUiOverlayStyle>(
    value: SplashscreenStyle.systemUi,
    child: Scaffold(
      backgroundColor: SplashscreenStyle.background,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: LayoutBuilder(
              builder: (context, viewport) {
                final padding = viewport.maxWidth < 360 ? 20.0 : 24.0;
                final contentWidth = viewport.maxWidth - padding * 2;
                final scale = (contentWidth / 342).clamp(0.86, 1.1);
                final compact = viewport.maxHeight < 720 * scale;
                return SplashscreenNavigationListener(
                  onContinue: onContinue,
                  child: BlocBuilder<SplashscreenBloc, SplashscreenState>(
                    builder: (context, state) => CustomScrollView(
                      key: const PageStorageKey('splashscreen-welcome-scroll'),
                      slivers: [
                        SliverPadding(
                          padding: EdgeInsets.symmetric(horizontal: padding),
                          sliver: SliverFillRemaining(
                            hasScrollBody: false,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                SizedBox(height: (compact ? 24 : 50) * scale),
                                SplashscreenBrand(
                                  brand: state.content.brand,
                                  logoSize: (compact ? 132 : 148) * scale,
                                  fontSize: (compact ? 50 : 54) * scale,
                                ),
                                SizedBox(height: (compact ? 18 : 26) * scale),
                                Text(
                                  state.content.tagline,
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    color: SplashscreenStyle.ink,
                                    fontSize: 21 * scale,
                                    fontWeight: FontWeight.w400,
                                    height: 1.25,
                                    letterSpacing: -0.35,
                                  ),
                                ),
                                SizedBox(height: 16 * scale),
                                Image.asset(
                                  SplashscreenStyle.illustrationAsset,
                                  key: const ValueKey(
                                    'splashscreen-illustration',
                                  ),
                                  width: contentWidth,
                                  height: contentWidth * 2 / 3,
                                  fit: BoxFit.contain,
                                  semanticLabel:
                                      'Toko dan paket barang titipan',
                                ),
                                const Spacer(),
                                const SizedBox(height: 20),
                                SplashscreenFooter(
                                  currentPage: state.content.pageIndex,
                                  pageCount: state.content.pageCount,
                                  actionLabel: state.content.actionLabel,
                                  onContinue: state.navigationPending
                                      ? null
                                      : () => context.read<SplashscreenBloc>().add(
                                          const SplashscreenContinueRequested(),
                                        ),
                                ),
                                const SizedBox(height: 24),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ),
    ),
  );
}
