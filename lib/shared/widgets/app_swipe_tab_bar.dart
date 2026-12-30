import 'package:flutter/material.dart';
import '../../utils/color.dart';

class AppSwipeTabBar extends StatelessWidget {
  final TabController controller;
  final List<String> labels;

  const AppSwipeTabBar({
    super.key,
    required this.controller,
    required this.labels,
  });

  @override
  Widget build(BuildContext context) => TabBar(
    controller: controller,
    isScrollable: false,
    labelPadding: EdgeInsets.zero,
    labelColor: AppColors.primary,
    unselectedLabelColor: Colors.black87,
    labelStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800),
    unselectedLabelStyle: const TextStyle(
      fontSize: 14,
      fontWeight: FontWeight.w600,
    ),
    indicatorColor: AppColors.primary,
    indicatorWeight: 3,
    indicatorSize: TabBarIndicatorSize.label,
    tabs: [for (final label in labels) Tab(text: label)],
  );
}
