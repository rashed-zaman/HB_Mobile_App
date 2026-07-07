import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../services/auth_session.dart';
import 'login_screen.dart';

/// Get Pass screen for QR invoice scanning.
///
/// POS device registration is **not** required for this flow — users with
/// [AuthSession.isGetPassUser] may scan invoices without a bound handset.
class GetPassScreen extends StatefulWidget {
  const GetPassScreen({super.key});

  @override
  State<GetPassScreen> createState() => _GetPassScreenState();
}

class _GetPassScreenState extends State<GetPassScreen> {
  final _invoiceController = TextEditingController();
  final _invoiceFocusNode = FocusNode();
  bool _isSubmitting = false;
  bool _initialFocusScheduled = false;

  static const Color _textDark = Color(0xFF1A1A2E);
  static const Color _textMuted = Color(0xFF8E8E93);
  static const Color _accent = Color(0xFF3B82F6);

  @override
  void initState() {
    super.initState();
    _invoiceFocusNode.addListener(_onInvoiceFocusChanged);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).clearSnackBars();
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialFocusScheduled) return;
    _initialFocusScheduled = true;
    _scheduleInitialFocus();
  }

  void _onInvoiceFocusChanged() {
    if (!_invoiceFocusNode.hasFocus || !mounted) return;
    _hideSoftKeyboard();
  }

  void _scheduleInitialFocus() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Future<void>.delayed(const Duration(milliseconds: 200), () {
        _focusInvoiceField();
      });
    });
  }

  Future<void> _hideSoftKeyboard() async {
    try {
      await SystemChannels.textInput.invokeMethod<void>('TextInput.hide');
    } catch (_) {}
  }

  Future<void> _focusInvoiceField() async {
    if (!mounted) return;
    FocusScope.of(context).requestFocus(_invoiceFocusNode);
    await Future<void>.delayed(const Duration(milliseconds: 80));
    if (!mounted || !_invoiceFocusNode.hasFocus) return;
    await _hideSoftKeyboard();
  }

  String _invoiceFromScan(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return trimmed;

    final uri = Uri.tryParse(trimmed);
    if (uri != null && uri.hasScheme) {
      for (final key in const [
        'invoice',
        'invoiceNumber',
        'invoiceNo',
        'billNo',
        'documentNumber',
      ]) {
        final value = uri.queryParameters[key]?.trim();
        if (value != null && value.isNotEmpty) return value;
      }

      final segments = uri.pathSegments.where((s) => s.trim().isNotEmpty).toList();
      if (segments.isNotEmpty) return segments.last.trim();
    }

    return trimmed;
  }

  Future<void> _openCameraScanner() async {
    if (_isSubmitting) return;

    final scanned = await Navigator.of(context).push<String>(
      MaterialPageRoute<String>(
        builder: (_) => const _GetPassQrScannerScreen(),
        fullscreenDialog: true,
      ),
    );

    if (!mounted || scanned == null) return;

    final invoiceNumber = _invoiceFromScan(scanned);
    if (invoiceNumber.isEmpty) {
      _showMessage('Could not read invoice number from QR code.', isError: true);
      return;
    }

    _invoiceController.text = invoiceNumber;
    await _submit();
  }

  Future<void> _submit() async {
    if (_isSubmitting) return;

    final invoiceNumber = _invoiceController.text.trim();
    if (invoiceNumber.isEmpty) {
      _showMessage('Please enter an invoice number.', isError: true);
      await _focusInvoiceField();
      return;
    }

    setState(() => _isSubmitting = true);
    try {
      if (!mounted) return;
      _showMessage('Invoice $invoiceNumber submitted.', isError: false);
      _invoiceController.clear();
      await _focusInvoiceField();
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  void _showMessage(String message, {required bool isError}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Colors.redAccent : _accent,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _logout() {
    AuthSession.clear();
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute<void>(builder: (_) => const LoginScreen()),
      (_) => false,
    );
  }

  @override
  void dispose() {
    _invoiceFocusNode.removeListener(_onInvoiceFocusChanged);
    _invoiceFocusNode.dispose();
    _invoiceController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final name = AuthSession.fullname?.trim().isNotEmpty == true
        ? AuthSession.fullname!.trim()
        : (AuthSession.username ?? 'User');

    return Scaffold(
      backgroundColor: const Color(0xFFF0F4FF),
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 8, 16, 0),
              child: Row(
                children: [
                  IconButton(
                    onPressed: _logout,
                    icon: const Icon(Icons.logout_rounded, color: _textMuted),
                    tooltip: 'Logout',
                  ),
                  const Expanded(
                    child: Text(
                      'Get Pass',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                        color: _textDark,
                        letterSpacing: -0.3,
                      ),
                    ),
                  ),
                  const SizedBox(width: 48),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 0),
              child: Text(
                name,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 13,
                  color: _textMuted,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(28, 32, 28, 28),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text(
                      'Invoice Number',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF64748B),
                        letterSpacing: 0.5,
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: _invoiceController,
                      focusNode: _invoiceFocusNode,
                      autofocus: true,
                      enabled: !_isSubmitting,
                      textInputAction: TextInputAction.done,
                      onSubmitted: (_) => _submit(),
                      keyboardType: TextInputType.text,
                      enableSuggestions: false,
                      autocorrect: false,
                      style: const TextStyle(
                        fontSize: 16,
                        color: _textDark,
                        fontWeight: FontWeight.w600,
                      ),
                      decoration: InputDecoration(
                        hintText: 'Scan QR code or enter invoice number',
                        hintStyle: TextStyle(
                          fontSize: 14,
                          color: _textMuted.withValues(alpha: 0.85),
                          fontWeight: FontWeight.w400,
                        ),
                        prefixIcon: const Icon(
                          Icons.receipt_long_outlined,
                          color: _textMuted,
                          size: 22,
                        ),
                        suffixIcon: IconButton(
                          onPressed: _isSubmitting ? null : _openCameraScanner,
                          icon: const Icon(
                            Icons.qr_code_scanner_rounded,
                            color: _accent,
                            size: 24,
                          ),
                          tooltip: 'Scan with camera',
                        ),
                        filled: true,
                        fillColor: Colors.white,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: const BorderSide(color: _accent, width: 1.5),
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 16,
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    SizedBox(
                      height: 52,
                      child: OutlinedButton.icon(
                        onPressed: _isSubmitting ? null : _openCameraScanner,
                        icon: const Icon(Icons.photo_camera_outlined),
                        label: const Text(
                          'Scan QR Code',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.2,
                          ),
                        ),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: _accent,
                          side: const BorderSide(color: _accent, width: 1.5),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      height: 52,
                      child: ElevatedButton(
                        onPressed: _isSubmitting ? null : _submit,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _accent,
                          disabledBackgroundColor: _accent.withValues(alpha: 0.5),
                          foregroundColor: Colors.white,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        child: _isSubmitting
                            ? const SizedBox(
                                width: 22,
                                height: 22,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Text(
                                'Submit',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 0.3,
                                ),
                              ),
                      ),
                    ),
                    const Spacer(),
                    Text(
                      'Tap Scan QR Code to use your phone camera,\n'
                      'or type the invoice number manually.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 13,
                        color: _textMuted.withValues(alpha: 0.9),
                        height: 1.5,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _GetPassQrScannerScreen extends StatefulWidget {
  const _GetPassQrScannerScreen();

  @override
  State<_GetPassQrScannerScreen> createState() => _GetPassQrScannerScreenState();
}

class _GetPassQrScannerScreenState extends State<_GetPassQrScannerScreen> {
  final MobileScannerController _controller = MobileScannerController(
    detectionSpeed: DetectionSpeed.noDuplicates,
    facing: CameraFacing.back,
  );

  bool _handled = false;
  bool _torchOn = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _onDetect(BarcodeCapture capture) {
    if (_handled || !mounted) return;

    for (final barcode in capture.barcodes) {
      final raw = barcode.rawValue?.trim();
      if (raw == null || raw.isEmpty) continue;
      _handled = true;
      Navigator.of(context).pop(raw);
      return;
    }
  }

  Future<void> _toggleTorch() async {
    await _controller.toggleTorch();
    if (!mounted) return;
    setState(() => _torchOn = !_torchOn);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: const Text(
          'Scan Invoice QR',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
        leading: IconButton(
          icon: const Icon(Icons.close_rounded),
          onPressed: () => Navigator.of(context).pop(),
        ),
        actions: [
          IconButton(
            onPressed: _toggleTorch,
            icon: Icon(_torchOn ? Icons.flash_on_rounded : Icons.flash_off_rounded),
            tooltip: 'Toggle flash',
          ),
        ],
      ),
      body: Stack(
        fit: StackFit.expand,
        children: [
          MobileScanner(
            controller: _controller,
            onDetect: _onDetect,
          ),
          IgnorePointer(
            child: Center(
              child: Container(
                width: 260,
                height: 260,
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.white, width: 2),
                  borderRadius: BorderRadius.circular(20),
                ),
              ),
            ),
          ),
          Align(
            alignment: Alignment.bottomCenter,
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
                child: Text(
                  'Point your camera at the invoice QR code',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.92),
                    fontSize: 15,
                    fontWeight: FontWeight.w500,
                    height: 1.4,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
