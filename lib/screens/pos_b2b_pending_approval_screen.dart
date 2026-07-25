import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models/pos_b2b_pending_approval_item.dart';
import '../models/pos_bill_response.dart';
import '../services/pos_b2b_pending_approval_service.dart';

/// POS B2B billing pending approval queue for document type POS_B2B_SALE_BILL.
class PosB2bPendingApprovalScreen extends StatefulWidget {
  const PosB2bPendingApprovalScreen({super.key});

  @override
  State<PosB2bPendingApprovalScreen> createState() =>
      _PosB2bPendingApprovalScreenState();
}

class _PosB2bPendingApprovalScreenState
    extends State<PosB2bPendingApprovalScreen> {
  final _service = PosB2bPendingApprovalService();
  final _currency = NumberFormat('#,##0.00');
  final _dateFmt = DateFormat('dd MMM yyyy');
  final _dateTimeFmt = DateFormat('dd MMM yyyy HH:mm');

  static const Color _textDark = Color(0xFF1A1A2E);
  static const Color _textMuted = Color(0xFF8E8E93);
  static const Color _accent = Color(0xFF3B82F6);
  static const Color _pendingBg = Color(0xFFFFF7ED);
  static const Color _pendingFg = Color(0xFFC2410C);

  List<PosB2bPendingApprovalItem> _items = const [];
  bool _loading = true;
  String? _error;
  int? _busyTrackingId;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final items = await _service.listPending();
      if (!mounted) return;
      setState(() {
        _items = items;
        _loading = false;
      });
    } on PosB2bPendingApprovalException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  Future<void> _openDetail(PosB2bPendingApprovalItem item) async {
    final billId = item.referenceId;
    if (billId == null || billId <= 0) {
      _snack('Bill id is missing for this approval.');
      return;
    }

    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => const Center(child: CircularProgressIndicator()),
    );

    try {
      final bill = await _service.loadBill(billId);
      if (!mounted) return;
      Navigator.of(context).pop();
      await showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.white,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
        ),
        builder: (ctx) => _BillDetailSheet(
          item: item,
          bill: bill,
          currency: _currency,
          dateFmt: _dateFmt,
          onApprove: () {
            Navigator.of(ctx).pop();
            _promptApprove(item);
          },
          onReject: () {
            Navigator.of(ctx).pop();
            _promptReject(item);
          },
        ),
      );
    } on PosB2bPendingApprovalException catch (e) {
      if (!mounted) return;
      Navigator.of(context).pop();
      _snack(e.message);
    } catch (e) {
      if (!mounted) return;
      Navigator.of(context).pop();
      _snack(e.toString());
    }
  }

  Future<void> _promptApprove(PosB2bPendingApprovalItem item) async {
    final commentsCtrl = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Approve bill'),
        content: TextField(
          controller: commentsCtrl,
          maxLines: 3,
          decoration: const InputDecoration(
            labelText: 'Comments (optional)',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Approve'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    await _runAction(
      item.trackingId,
      () => _service.approve(
        item.trackingId,
        comments: commentsCtrl.text.trim().isEmpty
            ? null
            : commentsCtrl.text.trim(),
      ),
    );
  }

  Future<void> _promptReject(PosB2bPendingApprovalItem item) async {
    final commentsCtrl = TextEditingController();
    final formKey = GlobalKey<FormState>();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Reject bill'),
        content: Form(
          key: formKey,
          child: TextFormField(
            controller: commentsCtrl,
            maxLines: 3,
            decoration: const InputDecoration(
              labelText: 'Rejection reason *',
              border: OutlineInputBorder(),
            ),
            validator: (v) {
              if (v == null || v.trim().isEmpty) {
                return 'Rejection reason is required.';
              }
              return null;
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red.shade700),
            onPressed: () {
              if (formKey.currentState?.validate() != true) return;
              Navigator.pop(ctx, true);
            },
            child: const Text('Reject'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    await _runAction(
      item.trackingId,
      () => _service.reject(
        item.trackingId,
        comments: commentsCtrl.text.trim(),
      ),
    );
  }

  Future<void> _runAction(
    int trackingId,
    Future<String> Function() action,
  ) async {
    setState(() => _busyTrackingId = trackingId);
    try {
      final message = await action();
      if (!mounted) return;
      _snack(message, success: true);
      await _load();
    } on PosB2bPendingApprovalException catch (e) {
      if (!mounted) return;
      _snack(e.message);
    } catch (e) {
      if (!mounted) return;
      _snack(e.toString());
    } finally {
      if (mounted) setState(() => _busyTrackingId = null);
    }
  }

  void _snack(String message, {bool success = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: success ? Colors.green.shade700 : null,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text('B2B Pending Approval'),
        backgroundColor: Colors.white,
        foregroundColor: _textDark,
        elevation: 0.5,
        actions: [
          IconButton(
            onPressed: _loading ? null : _load,
            icon: const Icon(Icons.refresh),
            tooltip: 'Refresh',
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _load,
        child: _buildBody(),
      ),
    );
  }

  Widget _buildBody() {
    if (_loading && _items.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null && _items.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          const SizedBox(height: 120),
          Icon(Icons.error_outline, size: 48, color: Colors.red.shade400),
          const SizedBox(height: 12),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Text(
              _error!,
              textAlign: TextAlign.center,
              style: const TextStyle(color: _textMuted),
            ),
          ),
          const SizedBox(height: 16),
          Center(
            child: TextButton(onPressed: _load, child: const Text('Retry')),
          ),
        ],
      );
    }
    if (_items.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: const [
          SizedBox(height: 120),
          Icon(Icons.inbox_outlined, size: 48, color: _textMuted),
          SizedBox(height: 12),
          Text(
            'No pending B2B bills for approval.',
            textAlign: TextAlign.center,
            style: TextStyle(color: _textMuted),
          ),
        ],
      );
    }

    return ListView.separated(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      itemCount: _items.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final item = _items[index];
        final busy = _busyTrackingId == item.trackingId;
        return Material(
          color: const Color(0xFFF8FAFC),
          borderRadius: BorderRadius.circular(12),
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: busy ? null : () => _openDetail(item),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          item.displayBillNumber,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: _textDark,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: _pendingBg,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          item.status.isEmpty ? 'SUBMITTED' : item.status,
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: _pendingFg,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    item.customerName.isEmpty ? '—' : item.customerName,
                    style: const TextStyle(fontSize: 14, color: _textDark),
                  ),
                  if (item.phoneNo.trim().isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      item.phoneNo.trim(),
                      style: const TextStyle(fontSize: 13, color: _textMuted),
                    ),
                  ],
                  if (item.locationLabel.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      item.locationLabel,
                      style: const TextStyle(fontSize: 13, color: _textMuted),
                    ),
                  ],
                  const SizedBox(height: 4),
                  Text(
                    item.storeLabel.isEmpty ? '—' : item.storeLabel,
                    style: const TextStyle(fontSize: 13, color: _textMuted),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          item.saleDate == null
                              ? '—'
                              : _dateFmt.format(item.saleDate!),
                          style: const TextStyle(
                            fontSize: 12,
                            color: _textMuted,
                          ),
                        ),
                      ),
                      Text(
                        _currency.format(item.netPayable),
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: _accent,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Level ${item.levelLabel}'
                    '${item.submittedByName.isEmpty ? '' : ' · ${item.submittedByName}'}'
                    '${item.submittedAt == null ? '' : ' · ${_dateTimeFmt.format(item.submittedAt!)}'}',
                    style: const TextStyle(fontSize: 12, color: _textMuted),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: busy ? null : () => _promptReject(item),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: Colors.red.shade700,
                            side: BorderSide(color: Colors.red.shade200),
                          ),
                          child: const Text('Reject'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: FilledButton(
                          onPressed: busy ? null : () => _promptApprove(item),
                          child: busy
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : const Text('Approve'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _BillDetailSheet extends StatelessWidget {
  const _BillDetailSheet({
    required this.item,
    required this.bill,
    required this.currency,
    required this.dateFmt,
    required this.onApprove,
    required this.onReject,
  });

  final PosB2bPendingApprovalItem item;
  final PosBillResponse bill;
  final NumberFormat currency;
  final DateFormat dateFmt;
  final VoidCallback onApprove;
  final VoidCallback onReject;

  static const Color _textDark = Color(0xFF1A1A2E);
  static const Color _textMuted = Color(0xFF8E8E93);

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.paddingOf(context).bottom;
    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.85,
      minChildSize: 0.5,
      maxChildSize: 0.95,
      builder: (context, scrollController) {
        return Column(
          children: [
            const SizedBox(height: 8),
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.black26,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      bill.billNumber.isEmpty
                          ? item.displayBillNumber
                          : bill.billNumber,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: _textDark,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                controller: scrollController,
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                children: [
                  _kv('Customer', bill.customerName),
                  _kv('Mobile', item.phoneNo),
                  _kv('Division', item.divisionName),
                  _kv('Area', item.areaName),
                  _kv('Market', item.marketName),
                  _kv('Store', '${bill.storeCode} - ${bill.storeName}'.trim()),
                  _kv(
                    'Sale date',
                    bill.saleDate == null
                        ? '—'
                        : dateFmt.format(bill.saleDate!),
                  ),
                  _kv('Net payable', currency.format(bill.summary.netPayable)),
                  const SizedBox(height: 12),
                  const Text(
                    'Items',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: _textDark,
                    ),
                  ),
                  const SizedBox(height: 6),
                  if (bill.items.isEmpty)
                    const Text('No line items', style: TextStyle(color: _textMuted))
                  else
                    ...bill.items.map(
                      (line) => Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Text(
                                '${line.itemCode}  ${line.itemName}',
                                style: const TextStyle(color: _textDark),
                              ),
                            ),
                            Text(
                              '${line.quantity} × ${currency.format(line.rate)}',
                              style: const TextStyle(color: _textMuted),
                            ),
                          ],
                        ),
                      ),
                    ),
                  const SizedBox(height: 12),
                  const Text(
                    'Payments',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: _textDark,
                    ),
                  ),
                  const SizedBox(height: 6),
                  if (bill.payments.isEmpty)
                    const Text('No payments', style: TextStyle(color: _textMuted))
                  else
                    ...bill.payments.map(
                      (p) => Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                [
                                  p.paymentMethod,
                                  if ((p.providerName ?? '').isNotEmpty)
                                    p.providerName!,
                                ].join(' · '),
                                style: const TextStyle(color: _textDark),
                              ),
                            ),
                            Text(currency.format(p.amount)),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(16, 8, 16, bottom + 12),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: onReject,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.red.shade700,
                      ),
                      child: const Text('Reject'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton(
                      onPressed: onApprove,
                      child: const Text('Approve'),
                    ),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _kv(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 100,
            child: Text(label, style: const TextStyle(color: _textMuted)),
          ),
          Expanded(
            child: Text(
              value.trim().isEmpty ? '—' : value,
              style: const TextStyle(color: _textDark),
            ),
          ),
        ],
      ),
    );
  }
}
