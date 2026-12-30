import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../utils/app_assets.dart';
import '../bloc/splashscreen_bloc.dart';
import '../bloc/splashscreen_event.dart';
import '../bloc/splashscreen_state.dart';
import '../widgets/splashscreen_footer.dart';
import '../widgets/splashscreen_inline_brand.dart';
import '../widgets/splashscreen_navigation_listener.dart';
import '../widgets/splashscreen_style.dart';

/// Shared layout for the supplied product and business introduction mockups.
class SplashscreenDetailsPage extends StatelessWidget {
  final Future<void> Function() onContinue;
  final Future<void> Function()? onSkip;
  const SplashscreenDetailsPage({
    super.key,
    required this.onContinue,
    this.onSkip,
  });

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
                final scale = (viewport.maxWidth / 390).clamp(0.84, 1.1);
                final padding = viewport.maxWidth < 360 ? 20.0 : 24.0;
                final compact = viewport.maxHeight < 700 * scale;
                return SplashscreenNavigationListener(
                  onContinue: onContinue,
                  onSkip: onSkip,
                  child: BlocBuilder<SplashscreenBloc, SplashscreenState>(
                    builder: (context, state) {
                      final products = state.content.pageIndex == 1;
                      return CustomScrollView(
                        key: PageStorageKey(
                          'splashscreen-details-${state.content.pageIndex}',
                        ),
                        slivers: [
                          SliverFillRemaining(
                            hasScrollBody: false,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                SizedBox(height: (compact ? 24 : 48) * scale),
                                Padding(
                                  padding: EdgeInsets.symmetric(
                                    horizontal: padding,
                                  ),
                                  child: SplashscreenInlineBrand(
                                    brand: state.content.brand,
                                    scale: scale,
                                  ),
                                ),
                                SizedBox(height: 8 * scale),
                                Image.asset(
                                  products
                                      ? AppAssets.splashProducts
                                      : AppAssets.splashOverview,
                                  key: ValueKey(
                                    'splashscreen-illustration-${state.content.pageIndex + 1}',
                                  ),
                                  width: viewport.maxWidth,
                                  height:
                                      viewport.maxWidth *
                                      (products ? 380 / 506 : 398 / 496),
                                  fit: BoxFit.contain,
                                  filterQuality: FilterQuality.high,
                                  semanticLabel: products
                                      ? 'Produk, catatan stok dan toko titip jual'
                                      : 'Toko, pengingat dan perkembangan usaha',
                                ),
                                SizedBox(height: 6 * scale),
                                Padding(
                                  padding: EdgeInsets.symmetric(
                                    horizontal: padding,
                                  ),
                                  child: Column(
                                    children: [
                                      Text(
                                        state.content.tagline,
                                        textAlign: TextAlign.center,
                                        style: TextStyle(
                                          color: SplashscreenStyle.ink,
                                          fontSize: 28 * scale,
                                          fontWeight: FontWeight.w700,
                                          height: 1.2,
                                          letterSpacing: -0.65,
                                        ),
                                      ),
                                      if (state.content.description
                                          case final description?) ...[
                                        SizedBox(height: 12 * scale),
                                        Text(
                                          description,
                                          textAlign: TextAlign.center,
                                          style: TextStyle(
                                            color:
                                                SplashscreenStyle.description,
                                            fontSize: 18 * scale,
                                            fontWeight: FontWeight.w400,
                                            height: 1.35,
                                            letterSpacing: -0.25,
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                                const Spacer(),
                                const SizedBox(height: 20),
                                Padding(
                                  padding: EdgeInsets.symmetric(
                                    horizontal: padding,
                                  ),
                                  child: SplashscreenFooter(
                                    currentPage: state.content.pageIndex,
                                    pageCount: state.content.pageCount,
                                    actionLabel: state.content.actionLabel,
                                    skipLabel: state.content.skipLabel,
                                    onContinue: state.navigationPending
                                        ? null
                                        : () => context
                                              .read<SplashscreenBloc>()
                                              .add(
                                                const SplashscreenContinueRequested(),
                                              ),
                                    onSkip:
                                        onSkip == null ||
                                            state.navigationPending
                                        ? null
                                        : () => context
                                              .read<SplashscreenBloc>()
                                              .add(
                                                const SplashscreenSkipRequested(),
                                              ),
                                  ),
                                ),
                                const SizedBox(height: 8),
                              ],
                            ),
                          ),
                        ],
                      );
                    },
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
