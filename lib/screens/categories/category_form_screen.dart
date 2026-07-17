import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../config/app_constants.dart';
import '../../models/category_model.dart';
import '../../providers/category_provider.dart';
import '../../utils/validators.dart';

class CategoryFormScreen extends StatefulWidget {
  const CategoryFormScreen({this.category, super.key});

  final CategoryModel? category;

  @override
  State<CategoryFormScreen> createState() => _CategoryFormScreenState();
}

class _CategoryFormScreenState extends State<CategoryFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late Color _color;
  late String _icon;

  bool get _editing => widget.category != null;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.category?.name ?? '');
    _color = widget.category?.displayColor ?? AppConstants.categoryColors.first;
    _icon = widget.category?.icon ?? AppConstants.categoryIcons.keys.first;
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  String get _colorHex =>
      '#${(_color.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0').toUpperCase()}';

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    FocusScope.of(context).unfocus();
    final provider = context.read<CategoryProvider>();
    final success = _editing
        ? await provider.update(
            widget.category!.copyWith(
              name: _nameController.text,
              color: _colorHex,
              icon: _icon,
            ),
          )
        : await provider.create(
            name: _nameController.text,
            color: _colorHex,
            icon: _icon,
          );
    if (!mounted) return;
    if (success) {
      Navigator.pop(context, true);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(provider.error ?? 'Unable to save category.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final saving = context.watch<CategoryProvider>().isSaving;
    return Scaffold(
      appBar: AppBar(title: Text(_editing ? 'Edit Category' : 'New Category')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 600),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    TextFormField(
                      controller: _nameController,
                      enabled: !saving,
                      autofocus: !_editing,
                      textCapitalization: TextCapitalization.words,
                      decoration: const InputDecoration(
                        labelText: 'Name',
                        prefixIcon: Icon(Icons.label_outline),
                      ),
                      validator: (value) =>
                          Validators.requiredText(value, field: 'Name'),
                    ),
                    const SizedBox(height: 24),
                    Text(
                      'Color',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      children: AppConstants.categoryColors
                          .map(
                            (color) => InkWell(
                              onTap: saving
                                  ? null
                                  : () => setState(() => _color = color),
                              borderRadius: BorderRadius.circular(30),
                              child: Container(
                                width: 44,
                                height: 44,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: color,
                                  border: Border.all(
                                    color: _color == color
                                        ? Colors.black
                                        : Colors.transparent,
                                    width: 3,
                                  ),
                                ),
                                child: _color == color
                                    ? const Icon(
                                        Icons.check,
                                        color: Colors.white,
                                      )
                                    : null,
                              ),
                            ),
                          )
                          .toList(),
                    ),
                    const SizedBox(height: 24),
                    Text(
                      'Icon',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      children: AppConstants.categoryIcons.entries
                          .map(
                            (entry) => ChoiceChip(
                              selected: _icon == entry.key,
                              onSelected: saving
                                  ? null
                                  : (_) => setState(() => _icon = entry.key),
                              avatar: Icon(
                                entry.value,
                                color: _icon == entry.key ? _color : null,
                              ),
                              label: Text(entry.key.replaceAll('_', ' ')),
                            ),
                          )
                          .toList(),
                    ),
                    const SizedBox(height: 32),
                    FilledButton.icon(
                      onPressed: saving ? null : _save,
                      icon: saving
                          ? const SizedBox.square(
                              dimension: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.save_outlined),
                      label: Text(saving ? 'Saving...' : 'Save Category'),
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
