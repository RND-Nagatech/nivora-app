import 'package:flutter/material.dart';

import '../../utils/currency_input.dart';

class RupiahTextField extends StatelessWidget {
  final TextEditingController controller;
  final String hint;
  final bool enabled;
  final int? min;
  final int? max;

  const RupiahTextField({
    super.key,
    required this.controller,
    required this.hint,
    this.enabled = true,
    this.min,
    this.max,
  });

  @override
  Widget build(BuildContext context) => TextFormField(
    controller: controller,
    enabled: enabled,
    keyboardType: TextInputType.number,
    inputFormatters: [RupiahInputFormatter()],
    validator: (value) {
      final text = (value ?? '').trim();
      if (text.isEmpty) return null;
      final numberValue = RupiahInputFormatter.parse(text);
      if (numberValue < (min ?? 0) ||
          (max != null && numberValue > max!) ||
          numberValue.toString().length > 15) {
        return 'Masukkan rupiah yang valid.';
      }
      return null;
    },
    decoration: InputDecoration(
      hintText: hint,
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 15),
      prefixIcon: Container(
        alignment: Alignment.center,
        decoration: const BoxDecoration(
          color: Color(0xFFE9FAEB),
          borderRadius: BorderRadius.only(
            topLeft: Radius.circular(12),
            bottomLeft: Radius.circular(12),
          ),
        ),
        child: const Text('Rp', style: TextStyle(fontWeight: FontWeight.w700)),
      ),
      prefixIconConstraints: const BoxConstraints.tightFor(
        width: 68,
        height: 54,
      ),
      border: _border(const Color(0xFFD7DADD)),
      enabledBorder: _border(const Color(0xFFD7DADD)),
      focusedBorder: _border(const Color(0xFF008D20)),
      disabledBorder: _border(const Color(0xFFD7DADD)),
    ),
  );

  OutlineInputBorder _border(Color color) => OutlineInputBorder(
    borderRadius: BorderRadius.circular(12),
    borderSide: BorderSide(color: color),
  );
}
