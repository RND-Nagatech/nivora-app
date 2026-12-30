import 'package:flutter/material.dart';

const appHeaderTitleStyle = TextStyle(
  fontSize: 22,
  fontWeight: FontWeight.w800,
  color: Colors.black,
);

class AppScrollAwareHeader extends StatefulWidget {
  final ScrollController? controller;
  final bool? scrolled;
  final Widget child;
  final double scrollThreshold;
  final Duration duration;

  const AppScrollAwareHeader({
    super.key,
    this.controller,
    this.scrolled,
    required this.child,
    this.scrollThreshold = 5.0,
    this.duration = const Duration(milliseconds: 220),
  }) : assert(controller != null || scrolled != null);

  @override
  State<AppScrollAwareHeader> createState() => _AppScrollAwareHeaderState();
}

class _AppScrollAwareHeaderState extends State<AppScrollAwareHeader>
    with SingleTickerProviderStateMixin {
  ScrollController? _controller;
  bool _isScrolled = false;

  @override
  void initState() {
    super.initState();
    if (widget.controller case final controller?) _attach(controller);
  }

  @override
  void didUpdateWidget(AppScrollAwareHeader oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.controller, widget.controller)) {
      _detach();
      if (widget.controller case final controller?) _attach(controller);
    }
  }

  @override
  void dispose() {
    _detach();
    super.dispose();
  }

  void _attach(ScrollController controller) {
    _controller = controller;
    controller.addListener(_handleScroll);
    _handleScroll();
  }

  void _detach() {
    _controller?.removeListener(_handleScroll);
    _controller = null;
  }

  void _handleScroll() {
    final controller = _controller;
    if (controller == null || !controller.hasClients) return;

    final isScrolled = controller.offset > widget.scrollThreshold;
    if (isScrolled == _isScrolled) return;

    if (!mounted) return;
    setState(() => _isScrolled = isScrolled);
  }

  @override
  Widget build(BuildContext context) {
    final isScrolled = widget.scrolled ?? _isScrolled;
    return AnimatedContainer(
      duration: widget.duration,
      curve: Curves.easeInOut,
      decoration: BoxDecoration(
        color: Colors.transparent,
        border: Border(
          bottom: BorderSide(
            color: isScrolled ? const Color(0xFFE4EAE5) : Colors.transparent,
            width: 1,
          ),
        ),
        boxShadow: isScrolled
            ? const [
                BoxShadow(
                  color: Color(0x12000000),
                  blurRadius: 12,
                  offset: Offset(0, 4),
                ),
              ]
            : const [],
      ),
      child: widget.child,
    );
  }
}
