import 'package:flutter/material.dart';

/// User-facing printer messages — never expose raw SDK / exception text.
class PrinterAlert {
  PrinterAlert._();

  static const title = 'Printer unavailable';

  /// Friendly copy for any print failure (missing printer, non-SUNMI, etc.).
  static String messageFor(Object error) {
    final raw = error.toString().toLowerCase();

    if (raw.contains('sunmi') ||
        raw.contains('requires a sunmi') ||
        raw.contains('unsupported')) {
      return 'This device does not have a supported receipt printer. '
          'Use a SUNMI POS device with a built-in printer.';
    }

    if (raw.contains('missing') ||
        raw.contains('not found') ||
        raw.contains('no printer') ||
        raw.contains('unbind') ||
        raw.contains('rebind') ||
        raw.contains('disconnect') ||
        raw.contains('connection') ||
        raw.contains('service not') ||
        raw.contains('null')) {
      return 'Printer is missing or not ready. '
          'Check the built-in printer and try again.';
    }

    return 'Unable to print right now. '
        'Please check that the printer is ready and try again.';
  }

  static Future<void> show(BuildContext context, Object error) {
    return showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Row(
          children: [
            Icon(Icons.print_disabled_outlined, color: Color(0xFFDC2626)),
            SizedBox(width: 10),
            Expanded(
              child: Text(
                title,
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF0D1117),
                ),
              ),
            ),
          ],
        ),
        content: Text(
          messageFor(error),
          style: const TextStyle(
            fontSize: 14,
            height: 1.4,
            color: Color(0xFF4B5563),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text(
              'OK',
              style: TextStyle(
                fontWeight: FontWeight.w700,
                color: Color(0xFF0D1117),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
