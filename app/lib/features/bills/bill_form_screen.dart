import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/constants.dart';
import '../../data/models/unified_bill.dart';
import '../../data/repositories/bill_repository.dart';

final _billRepoProvider = Provider<BillRepository>((ref) {
  throw UnimplementedError('Override before use');
});

class BillFormScreen extends ConsumerStatefulWidget {
  final UnifiedBill? bill;
  const BillFormScreen({super.key, this.bill});

  @override
  ConsumerState<BillFormScreen> createState() => _BillFormScreenState();
}

class _BillFormScreenState extends ConsumerState<BillFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _amountCtrl;
  late final TextEditingController _descCtrl;
  late final TextEditingController _counterpartyCtrl;
  late final TextEditingController _refCtrl;
  late final TextEditingController _notesCtrl;
  late BillDirection _direction;
  late DateTime _date;
  late TimeOfDay _time;

  @override
  void initState() {
    super.initState();
    final b = widget.bill;
    _direction = b?.direction ?? BillDirection.expense;
    final now = b?.transactionAt ?? DateTime.now();
    _date = now;
    _time = TimeOfDay.fromDateTime(now);
    _amountCtrl = TextEditingController(
        text: b != null ? b.amount.toStringAsFixed(2) : '');
    _descCtrl = TextEditingController(text: b?.description ?? '');
    _counterpartyCtrl = TextEditingController(text: b?.counterparty ?? '');
    _refCtrl = TextEditingController(text: b?.referenceNo ?? '');
    _notesCtrl = TextEditingController(text: b?.notes ?? '');
  }

  @override
  void dispose() {
    _amountCtrl.dispose();
    _descCtrl.dispose();
    _counterpartyCtrl.dispose();
    _refCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  DateTime get _combined => DateTime(
      _date.year, _date.month, _date.day, _time.hour, _time.minute);

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.bill != null;
    return Scaffold(
      appBar: AppBar(
        title: Text(isEdit ? '编辑账单' : '手动录入'),
        actions: [
          TextButton(onPressed: _submit, child: const Text('保存')),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(padding: const EdgeInsets.all(16), children: [
          SegmentedButton<BillDirection>(
            segments: const [
              ButtonSegment(value: BillDirection.expense, label: Text('支出'), icon: Icon(Icons.arrow_downward)),
              ButtonSegment(value: BillDirection.income, label: Text('收入'), icon: Icon(Icons.arrow_upward)),
            ],
            selected: {_direction},
            onSelectionChanged: (v) => setState(() => _direction = v.first),
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _amountCtrl,
            decoration: const InputDecoration(labelText: '金额 (¥)', prefixText: '¥ ', border: OutlineInputBorder()),
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            validator: (v) {
              if (v == null || v.isEmpty) return '请输入金额';
              if (double.tryParse(v) == null) return '请输入有效金额';
              return null;
            },
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _descCtrl,
            decoration: const InputDecoration(labelText: '描述', hintText: '例如：午餐、房租、工资', border: OutlineInputBorder()),
            textInputAction: TextInputAction.next,
            validator: (v) => v == null || v.trim().isEmpty ? '请输入描述' : null,
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _counterpartyCtrl,
            decoration: const InputDecoration(labelText: '交易对方', hintText: '例如：美团、张三', border: OutlineInputBorder()),
            textInputAction: TextInputAction.next,
          ),
          const SizedBox(height: 16),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.calendar_today),
            title: const Text('日期'),
            subtitle: Text('${_date.year}-${_date.month.toString().padLeft(2, '0')}-${_date.day.toString().padLeft(2, '0')}'),
            onTap: () async {
              final d = await showDatePicker(context: context, initialDate: _date, firstDate: DateTime(2020), lastDate: DateTime.now().add(const Duration(days: 1)));
              if (d != null) setState(() => _date = d);
            },
          ),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.access_time),
            title: const Text('时间'),
            subtitle: Text(_time.format(context)),
            onTap: () async {
              final t = await showTimePicker(context: context, initialTime: _time);
              if (t != null) setState(() => _time = t);
            },
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _refCtrl,
            decoration: const InputDecoration(labelText: '交易单号', hintText: '可选', border: OutlineInputBorder()),
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _notesCtrl,
            decoration: const InputDecoration(labelText: '备注', hintText: '可选', border: OutlineInputBorder()),
            maxLines: 2,
          ),
        ]),
      ),
    );
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    final now = DateTime.now();
    final bill = UnifiedBill(
      id: widget.bill?.id ?? _shortUuid(),
      source: BillSource.manual,
      direction: _direction,
      amount: double.parse(_amountCtrl.text.trim()),
      transactionAt: _combined,
      description: _descCtrl.text.trim(),
      counterparty: _counterpartyCtrl.text.trim()._nullIfEmpty,
      referenceNo: _refCtrl.text.trim()._nullIfEmpty,
      notes: _notesCtrl.text.trim()._nullIfEmpty,
      createdAt: widget.bill?.createdAt ?? now,
      updatedAt: now,
    );
    final repo = ref.read(_billRepoProvider);
    if (widget.bill != null) {
      repo.update(widget.bill!.id, bill);
    } else {
      repo.insert(bill);
    }
    if (context.mounted) context.pop();
  }

  String _shortUuid() {
    final r = Random();
    const chars = 'abcdef0123456789';
    return List.generate(16, (_) => chars[r.nextInt(chars.length)]).join();
  }
}

extension on String {
  String? get _nullIfEmpty => isEmpty ? null : this;
}
