import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../utils/color.dart';

/// Month list used by Home and reports. Older months remain available on demand.
Future<String?> showAppMonthPicker(BuildContext context, String selected) {
  final now = DateTime.now();
  final parts = selected.split('-');
  final selectedYear = int.tryParse(parts.first);
  final selectedMonth = parts.length > 1 ? int.tryParse(parts[1]) : null;
  final selectedOffset = selectedYear != null && selectedMonth != null
      ? (now.year - selectedYear) * 12 + now.month - selectedMonth
      : 0;
  final initialCount = math.max(12, selectedOffset + 1);
  final maxCount = (now.year - 2000) * 12 + now.month;
  var visibleCount = math.min(initialCount, maxCount);
  final scrollController = ScrollController(
    initialScrollOffset: selectedOffset > 0
        ? math.min(selectedOffset, maxCount - 1) * 56.0
        : 0,
  );

  return showModalBottomSheet<String>(
    context: context,
    showDragHandle: true,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    isScrollControlled: true,
    builder: (sheetContext) => StatefulBuilder(
      builder: (context, setSheetState) => SafeArea(
        top: false,
        child: SizedBox(
          height: MediaQuery.sizeOf(context).height * .68,
          child: ListView.builder(
            controller: scrollController,
            itemCount: visibleCount + (visibleCount < maxCount ? 1 : 0),
            itemBuilder: (_, index) {
              if (index == visibleCount) {
                return TextButton(
                  onPressed: () => setSheetState(
                    () => visibleCount = math.min(visibleCount + 12, maxCount),
                  ),
                  child: const Text('Tampilkan 12 bulan sebelumnya'),
                );
              }
              final month = DateTime(now.year, now.month - index);
              final key =
                  '${month.year}-${month.month.toString().padLeft(2, '0')}';
              return ListTile(
                title: Text(_monthLabel(month)),
                trailing: key == selected
                    ? const Icon(Icons.check, color: AppColors.primary)
                    : null,
                onTap: () => Navigator.pop(sheetContext, key),
              );
            },
          ),
        ),
      ),
    ),
  ).whenComplete(scrollController.dispose);
}

const _monthNames = [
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

String _monthLabel(DateTime month) =>
    '${_monthNames[month.month - 1]} ${month.year}';
