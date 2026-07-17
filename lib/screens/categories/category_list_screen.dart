import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/category_model.dart';
import '../../providers/category_provider.dart';
import '../../widgets/category_card.dart';
import '../../widgets/confirm_dialog.dart';
import '../../widgets/empty_state_widget.dart';
import '../../widgets/loading_widget.dart';
import 'category_form_screen.dart';

class CategoryListScreen extends StatefulWidget {
  const CategoryListScreen({super.key});

  @override
  State<CategoryListScreen> createState() => _CategoryListScreenState();
}

class _CategoryListScreenState extends State<CategoryListScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => context.read<CategoryProvider>().load(),
    );
  }

  Future<void> _openForm([CategoryModel? category]) async {
    final changed = await Navigator.push<bool>(
      context,
      MaterialPageRoute<bool>(
        builder: (_) => CategoryFormScreen(category: category),
      ),
    );
    if (!mounted || changed != true) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          category == null ? 'Category created.' : 'Category updated.',
        ),
      ),
    );
  }

  Future<void> _delete(CategoryModel category) async {
    final confirmed = await showConfirmDialog(
      context,
      title: 'Delete category?',
      message:
          'Expenses in this category will become Uncategorized. This cannot be undone.',
    );
    if (!confirmed || !mounted) return;
    final provider = context.read<CategoryProvider>();
    final success = await provider.delete(category.id);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          success ? 'Category deleted.' : provider.error ?? 'Delete failed.',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<CategoryProvider>();
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        top: false,
        child: RefreshIndicator(
          onRefresh: provider.load,
          child: provider.isLoading && provider.categories.isEmpty
              ? const CustomScrollView(
                  physics: AlwaysScrollableScrollPhysics(),
                  slivers: <Widget>[
                    SliverFillRemaining(child: LoadingWidget()),
                  ],
                )
              : provider.error != null && provider.categories.isEmpty
              ? CustomScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  slivers: <Widget>[
                    SliverFillRemaining(
                      child: EmptyStateWidget(
                        icon: Icons.cloud_off_outlined,
                        title: 'Unable to load categories',
                        message: provider.error!,
                        actionLabel: 'Try Again',
                        onAction: provider.load,
                      ),
                    ),
                  ],
                )
              : provider.categories.isEmpty
              ? CustomScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  slivers: <Widget>[
                    SliverFillRemaining(
                      child: EmptyStateWidget(
                        icon: Icons.category_outlined,
                        title: 'No categories',
                        message:
                            'Create categories to understand where your money goes.',
                        actionLabel: 'Add Category',
                        onAction: _openForm,
                      ),
                    ),
                  ],
                )
              : ListView.separated(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
                  itemCount: provider.categories.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    final category = provider.categories[index];
                    return CategoryCard(
                      category: category,
                      onEdit: () => _openForm(category),
                      onDelete: () => _delete(category),
                    );
                  },
                ),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: provider.isSaving ? null : _openForm,
        icon: const Icon(Icons.add),
        label: const Text('Category'),
      ),
    );
  }
}
