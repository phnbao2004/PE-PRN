import 'dart:typed_data';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../../models/expense_model.dart';
import '../../providers/category_provider.dart';
import '../../providers/expense_provider.dart';
import '../../utils/currency_formatter.dart';
import '../../utils/date_formatter.dart';
import '../../utils/validators.dart';

class ExpenseFormScreen extends StatefulWidget {
  const ExpenseFormScreen({this.expense, super.key});

  final ExpenseModel? expense;

  @override
  State<ExpenseFormScreen> createState() => _ExpenseFormScreenState();
}

class _ExpenseFormScreenState extends State<ExpenseFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _picker = ImagePicker();
  late final TextEditingController _titleController;
  late final TextEditingController _amountController;
  late final TextEditingController _noteController;
  late DateTime _date;
  String? _categoryId;
  XFile? _receipt;
  bool _removeExistingReceipt = false;

  bool get _editing => widget.expense != null;

  @override
  void initState() {
    super.initState();
    final expense = widget.expense;
    _titleController = TextEditingController(text: expense?.title ?? '');
    _amountController = TextEditingController(
      text: expense == null ? '' : CurrencyFormatter.input(expense.amount),
    );
    _noteController = TextEditingController(text: expense?.note ?? '');
    _date = expense?.expenseDate ?? DateTime.now();
    _categoryId = expense?.categoryId;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _amountController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100, 12, 31),
    );
    if (picked != null) setState(() => _date = picked);
  }

  Future<void> _pickReceipt() async {
    try {
      final image = await _picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 85,
        maxWidth: 2000,
        maxHeight: 2000,
      );
      if (image == null || !mounted) return;
      setState(() {
        _receipt = image;
        _removeExistingReceipt = false;
      });
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Unable to open the photo library.')),
      );
    }
  }

  void _removeReceipt() {
    setState(() {
      _receipt = null;
      _removeExistingReceipt = true;
    });
  }

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final categories = context.read<CategoryProvider>().categories;
    if (categories.isNotEmpty && _categoryId == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Select a category.')));
      return;
    }
    FocusScope.of(context).unfocus();
    final amount = double.parse(
      _amountController.text.replaceAll(',', '').trim(),
    );
    final provider = context.read<ExpenseProvider>();
    final success = _editing
        ? await provider.update(
            expense: widget.expense!,
            title: _titleController.text,
            amount: amount,
            date: _date,
            categoryId: _categoryId,
            note: _noteController.text,
            newReceipt: _receipt,
            removeReceipt: _removeExistingReceipt,
          )
        : await provider.create(
            title: _titleController.text,
            amount: amount,
            date: _date,
            categoryId: _categoryId,
            note: _noteController.text,
            receipt: _receipt,
          );
    if (!mounted) return;
    if (success) {
      Navigator.pop(context, true);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(provider.error ?? 'Unable to save expense.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ExpenseProvider>();
    final categories = context.watch<CategoryProvider>().categories;
    final validCategoryId =
        categories.any((category) => category.id == _categoryId)
        ? _categoryId
        : null;
    if (validCategoryId != _categoryId) _categoryId = validCategoryId;
    final existingUrl = widget.expense == null
        ? null
        : provider.signedUrlFor(widget.expense!.id);

    return Scaffold(
      appBar: AppBar(title: Text(_editing ? 'Edit Expense' : 'New Expense')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
            16,
            16,
            16,
            24 + MediaQuery.viewInsetsOf(context).bottom,
          ),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 680),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    TextFormField(
                      controller: _titleController,
                      enabled: !provider.isSaving,
                      textCapitalization: TextCapitalization.sentences,
                      textInputAction: TextInputAction.next,
                      decoration: const InputDecoration(
                        labelText: 'Title',
                        prefixIcon: Icon(Icons.title),
                      ),
                      validator: (value) =>
                          Validators.requiredText(value, field: 'Title'),
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _amountController,
                      enabled: !provider.isSaving,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      textInputAction: TextInputAction.next,
                      decoration: const InputDecoration(
                        labelText: 'Amount',
                        prefixText: '\$ ',
                        prefixIcon: Icon(Icons.payments_outlined),
                      ),
                      validator: Validators.amount,
                    ),
                    const SizedBox(height: 16),
                    InkWell(
                      onTap: provider.isSaving ? null : _pickDate,
                      child: InputDecorator(
                        decoration: const InputDecoration(
                          labelText: 'Date',
                          prefixIcon: Icon(Icons.calendar_today_outlined),
                        ),
                        child: Text(DateFormatter.display(_date)),
                      ),
                    ),
                    const SizedBox(height: 16),
                    DropdownButtonFormField<String>(
                      initialValue: validCategoryId,
                      decoration: const InputDecoration(
                        labelText: 'Category',
                        prefixIcon: Icon(Icons.category_outlined),
                      ),
                      hint: Text(
                        categories.isEmpty
                            ? 'No categories available'
                            : 'Select category',
                      ),
                      items: categories
                          .map(
                            (category) => DropdownMenuItem<String>(
                              value: category.id,
                              child: Row(
                                children: <Widget>[
                                  Icon(
                                    category.displayIcon,
                                    color: category.displayColor,
                                    size: 20,
                                  ),
                                  const SizedBox(width: 8),
                                  Flexible(
                                    child: Text(
                                      category.name,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          )
                          .toList(),
                      onChanged: provider.isSaving || categories.isEmpty
                          ? null
                          : (value) => setState(() => _categoryId = value),
                      validator: categories.isEmpty
                          ? null
                          : (value) =>
                                value == null ? 'Category is required.' : null,
                    ),
                    if (categories.isEmpty) ...<Widget>[
                      const SizedBox(height: 8),
                      const Text(
                        'You can save without a category, or create one from Categories.',
                      ),
                    ],
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _noteController,
                      enabled: !provider.isSaving,
                      textCapitalization: TextCapitalization.sentences,
                      minLines: 3,
                      maxLines: 5,
                      decoration: const InputDecoration(
                        labelText: 'Note (optional)',
                        alignLabelWithHint: true,
                        prefixIcon: Icon(Icons.notes_outlined),
                      ),
                    ),
                    const SizedBox(height: 20),
                    Text(
                      'Receipt image (optional)',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 10),
                    _ReceiptPreview(
                      selected: _receipt,
                      existingUrl: _removeExistingReceipt ? null : existingUrl,
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: <Widget>[
                        OutlinedButton.icon(
                          onPressed: provider.isSaving ? null : _pickReceipt,
                          icon: const Icon(Icons.photo_library_outlined),
                          label: Text(
                            _receipt == null
                                ? 'Choose from Gallery'
                                : 'Replace Image',
                          ),
                        ),
                        if (_receipt != null ||
                            (!_removeExistingReceipt &&
                                widget.expense?.receiptImagePath != null))
                          TextButton.icon(
                            onPressed: provider.isSaving
                                ? null
                                : _removeReceipt,
                            icon: const Icon(Icons.delete_outline),
                            label: const Text('Remove'),
                          ),
                      ],
                    ),
                    const SizedBox(height: 28),
                    FilledButton.icon(
                      onPressed: provider.isSaving ? null : _save,
                      icon: provider.isSaving
                          ? const SizedBox.square(
                              dimension: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.save_outlined),
                      label: Text(
                        provider.isSaving ? 'Saving...' : 'Save Expense',
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ReceiptPreview extends StatelessWidget {
  const _ReceiptPreview({this.selected, this.existingUrl});

  final XFile? selected;
  final String? existingUrl;

  @override
  Widget build(BuildContext context) {
    Widget image;
    if (selected != null) {
      image = FutureBuilder<Uint8List>(
        future: selected!.readAsBytes(),
        builder: (context, snapshot) {
          if (snapshot.hasData) {
            return Image.memory(
              snapshot.data!,
              fit: BoxFit.cover,
              width: double.infinity,
            );
          }
          if (snapshot.hasError) {
            return const Center(child: Icon(Icons.broken_image_outlined));
          }
          return const Center(child: CircularProgressIndicator());
        },
      );
    } else if (existingUrl != null) {
      image = CachedNetworkImage(
        imageUrl: existingUrl!,
        fit: BoxFit.cover,
        width: double.infinity,
        placeholder: (_, _) => const Center(child: CircularProgressIndicator()),
        errorWidget: (_, _, _) =>
            const Center(child: Icon(Icons.broken_image_outlined)),
      );
    } else {
      image = const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(Icons.image_outlined, size: 44),
            SizedBox(height: 8),
            Text('No receipt selected'),
          ],
        ),
      );
    }
    return Container(
      height: 210,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(12),
      ),
      child: image,
    );
  }
}
