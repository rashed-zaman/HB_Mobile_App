import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:sunmi_printer_plus/sunmi_printer_plus.dart';

/// Loads and resizes the app logo to a compact thermal-printer-friendly size
/// (140x140 px) so 80mm/58mm SUNMI printers do not print the full 1024px icon.
class ThermalLogoHelper {
  ThermalLogoHelper._();

  static const String _assetPath = 'assets/icon/app_icon.png';
  static const int _targetWidth = 140;

  static Uint8List? _cachedLogoBytes;

  static Future<Uint8List?> loadResizedLogoBytes() async {
    if (_cachedLogoBytes != null) return _cachedLogoBytes;

    final rawData = await rootBundle.load(_assetPath);
    final codec = await ui.instantiateImageCodec(
      rawData.buffer.asUint8List(),
      targetWidth: _targetWidth,
    );
    final frame = await codec.getNextFrame();
    final pngBytes =
        await frame.image.toByteData(format: ui.ImageByteFormat.png);
    frame.image.dispose();
    codec.dispose();

    if (pngBytes == null) return null;
    _cachedLogoBytes = pngBytes.buffer.asUint8List();
    return _cachedLogoBytes;
  }

  /// Prints the resized logo centered on the SUNMI thermal printer.
  /// Silently ignores errors so text printing always continues.
  static Future<void> printCenteredLogo() async {
    try {
      final bytes = await loadResizedLogoBytes();
      if (bytes == null || bytes.isEmpty) return;
      await SunmiPrinter.printImage(
        bytes,
        align: SunmiPrintAlign.CENTER,
      );
      await SunmiPrinter.lineWrap(1);
    } catch (_) {
      // Continue printing text slip if logo printing fails.
    }
  }
}
