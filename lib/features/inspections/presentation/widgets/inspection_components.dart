import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../../utils/color.dart';

String inspectionMoney(int value) =>
    'Rp${value.toString().replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (m) => '.')}';
String inspectionDate(DateTime date) {
  const months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'Mei',
    'Jun',
    'Jul',
    'Agu',
    'Sep',
    'Okt',
    'Nov',
    'Des',
  ];
  final d = date.toUtc();
  return '${d.day} ${months[d.month - 1]} ${d.year}';
}

class InspectionPanel extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color? color;
  const InspectionPanel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.color,
  });
  @override
  Widget build(BuildContext context) => Container(
    padding: padding,
    decoration: BoxDecoration(
      color: color ?? Colors.white,
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: AppColors.border),
      boxShadow: const [
        BoxShadow(
          color: Color(0x08000000),
          blurRadius: 16,
          offset: Offset(0, 5),
        ),
      ],
    ),
    child: child,
  );
}

class InspectionBadge extends StatelessWidget {
  final String label;
  final Color color;
  const InspectionBadge(
    this.label, {
    super.key,
    this.color = AppColors.primary,
  });
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
    decoration: BoxDecoration(
      color: color.withValues(alpha: .10),
      borderRadius: BorderRadius.circular(8),
    ),
    child: Text(
      label,
      style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.w800),
    ),
  );
}

class InspectionAction extends StatelessWidget {
  final String label;
  final VoidCallback? onTap;
  final bool busy;
  final bool destructive;
  const InspectionAction({
    super.key,
    required this.label,
    this.onTap,
    this.busy = false,
    this.destructive = false,
  });
  @override
  Widget build(BuildContext context) => Material(
    color: Colors.transparent,
    child: Ink(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: onTap == null
              ? [const Color(0xFFE3E7E3), const Color(0xFFE3E7E3)]
              : destructive
              ? [const Color(0xFFE85A5A), AppColors.danger]
              : [const Color(0xFF21A451), AppColors.deepGreen],
        ),
        borderRadius: BorderRadius.circular(15),
        boxShadow: onTap == null
            ? null
            : destructive
            ? const [
                BoxShadow(
                  color: Color(0x22D94A4A),
                  blurRadius: 14,
                  offset: Offset(0, 5),
                ),
              ]
            : const [
                BoxShadow(
                  color: Color(0x2216864A),
                  blurRadius: 14,
                  offset: Offset(0, 5),
                ),
              ],
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(15),
        child: SizedBox(
          height: 54,
          child: Center(
            child: busy
                ? const SizedBox.square(
                    dimension: 22,
                    child: CircularProgressIndicator(
                      color: Colors.white,
                      strokeWidth: 2,
                    ),
                  )
                : Text(
                    label,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: onTap == null ? AppColors.muted : Colors.white,
                      fontWeight: FontWeight.w800,
                      fontSize: 15,
                    ),
                  ),
          ),
        ),
      ),
    ),
  );
}

class InspectionQuantity extends StatefulWidget {
  final String label, description, unit;
  final int value, max;
  final IconData icon;
  final Color color;
  final bool enabled;
  final ValueChanged<int> onChanged;
  const InspectionQuantity({
    super.key,
    required this.label,
    required this.description,
    required this.unit,
    required this.value,
    required this.max,
    required this.icon,
    required this.color,
    required this.enabled,
    required this.onChanged,
  });
  @override
  State<InspectionQuantity> createState() => _InspectionQuantityState();
}

class _InspectionQuantityState extends State<InspectionQuantity> {
  late final TextEditingController controller = TextEditingController(
    text: widget.value.toString(),
  );
  @override
  void didUpdateWidget(InspectionQuantity oldWidget) {
    super.didUpdateWidget(oldWidget);
    if ((int.tryParse(controller.text) ?? 0) != widget.value) {
      controller.text = widget.value.toString();
    }
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 12),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: widget.color.withValues(alpha: .10),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(widget.icon, size: 20, color: widget.color),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.label,
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      color: Colors.black,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    widget.description,
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppColors.muted,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Container(
          decoration: BoxDecoration(
            color: AppColors.background,
            borderRadius: BorderRadius.circular(13),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            children: [
              IconButton(
                tooltip: 'Kurangi ${widget.label}',
                onPressed: widget.enabled && widget.value > 0
                    ? () => widget.onChanged(widget.value - 1)
                    : null,
                icon: const Icon(Icons.remove_rounded, size: 20),
              ),
              Expanded(
                child: TextField(
                  controller: controller,
                  enabled: widget.enabled && widget.max > 0,
                  textAlign: TextAlign.center,
                  keyboardType: TextInputType.number,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(9),
                  ],
                  onChanged: (v) {
                    final value = int.tryParse(v) ?? 0;
                    final limited = value.clamp(0, widget.max);
                    if (value != limited) {
                      controller.value = TextEditingValue(
                        text: limited.toString(),
                        selection: TextSelection.collapsed(
                          offset: limited.toString().length,
                        ),
                      );
                    }
                    widget.onChanged(limited);
                  },
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                  decoration: InputDecoration(
                    isDense: true,
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    disabledBorder: InputBorder.none,
                    contentPadding: const EdgeInsets.symmetric(vertical: 12),
                    suffixText: widget.unit,
                    suffixStyle: const TextStyle(
                      fontSize: 12,
                      color: AppColors.muted,
                    ),
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Tambah ${widget.label}',
                onPressed: widget.enabled && widget.value < widget.max
                    ? () => widget.onChanged(widget.value + 1)
                    : null,
                icon: Icon(
                  Icons.add_rounded,
                  size: 20,
                  color: widget.enabled && widget.value < widget.max
                      ? widget.color
                      : AppColors.muted,
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class InspectionReasonInput extends StatefulWidget {
  final String value;
  final bool enabled;
  final ValueChanged<String> onChanged;
  const InspectionReasonInput({
    super.key,
    required this.value,
    required this.enabled,
    required this.onChanged,
  });
  @override
  State<InspectionReasonInput> createState() => _InspectionReasonInputState();
}

class _InspectionReasonInputState extends State<InspectionReasonInput> {
  late final controller = TextEditingController(text: widget.value);
  @override
  void didUpdateWidget(InspectionReasonInput oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (controller.text != widget.value) controller.text = widget.value;
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => TextField(
    controller: controller,
    enabled: widget.enabled,
    maxLength: 200,
    onChanged: widget.onChanged,
    decoration: InputDecoration(
      labelText: 'Alasan pemusnahan',
      hintText: 'Pilih alasan di atas atau tulis sendiri',
      filled: true,
      fillColor: AppColors.background,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColors.border),
      ),
    ),
  );
}
