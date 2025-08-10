import 'package:efit/src/constants/app_constant.dart';
import 'package:efit/src/models/clothing_item.dart';
import 'package:efit/src/providers/theme_provider.dart';
import 'package:efit/src/providers/clothing_item_provider.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:forui/forui.dart';
import 'package:provider/provider.dart';
import 'dart:io';

class EditItem extends StatefulWidget {
  final ClothingItem item;
  const EditItem({Key? key, required this.item}) : super(key: key);

  @override
  State<EditItem> createState() => _EditItemState();
}

class _EditItemState extends State<EditItem> {
  late ClothingItem currentItem;
  bool isLoading = false;
  bool isEdited = false;
  ClothingItemProvider? _clothingProvider;

  @override
  void initState() {
    super.initState();
    currentItem = widget.item;

    // Debug: Print initial item data
    print('=== EditItem Debug Info ===');
    print('Item ID: ${currentItem.id}');
    print('Item Name: ${currentItem.name}');
    print('User ID: ${currentItem.userId}');
    print('Current User: ${FirebaseAuth.instance.currentUser?.uid}');
    print('Image Path: ${currentItem.imagePath}');
    print('==========================');
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    try {
      _clothingProvider = Provider.of<ClothingItemProvider>(
        context,
        listen: false,
      );
      print('Provider obtained successfully');
    } catch (e) {
      print('Error getting provider: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<ThemeProvider>(
      builder: (context, themeProvider, child) {
        final theme = themeProvider.theme;

        return FScaffold(
          resizeToAvoidBottomInset: false,
          header: buildHeader(theme),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppConstants.defaultPadding),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                buildItemImage(),
                const SizedBox(height: AppConstants.defaultPadding),
                buildDetailsSection(theme),
                const SizedBox(height: AppConstants.defaultPadding + 10),
                buildDeleteButton(theme),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget buildHeader(FThemeData theme) {
    return Padding(
      padding: const EdgeInsets.only(top: AppConstants.defaultMargin),
      child: Container(
        decoration: const BoxDecoration(
          border: Border(
            bottom: BorderSide(color: Color(0xFFDADADA), width: 1.0),
          ),
        ),
        child: FHeader.nested(
          titleAlignment: Alignment.center,
          title: Text(
            currentItem.name,
            style: theme.typography.xl2.copyWith(
              fontWeight: FontWeight.w700,
              height: 1.33,
            ),
          ),
          prefixes: [
            FHeaderAction.x(
              onPress: () {
                if (isEdited) {
                  showUnsavedChangesDialog(theme);
                } else {
                  Navigator.pop(context);
                }
              },
            ),
          ],
          suffixes: [
            Container(
              margin: const EdgeInsets.only(right: 4, top: 4, bottom: 4),
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: (isEdited && !isLoading) ? saveChanges : null,
                  borderRadius: BorderRadius.circular(
                    AppConstants.defaultBorderRadius,
                  ),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: isEdited
                          ? theme.colors.primary.withOpacity(0.1)
                          : Colors.transparent,
                      border: Border.all(
                        color: isEdited
                            ? theme.colors.primary
                            : theme.colors.muted,
                        width: 1,
                      ),
                      borderRadius: BorderRadius.circular(
                        AppConstants.defaultBorderRadius,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (isLoading) ...[
                          SizedBox(
                            width: 14,
                            height: 14,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: theme.colors.primary,
                            ),
                          ),
                          const SizedBox(width: 6),
                        ] else ...[
                          Icon(
                            Icons.save_outlined,
                            size: 16,
                            color: isEdited
                                ? theme.colors.primary
                                : theme.colors.mutedForeground,
                          ),
                          const SizedBox(width: 4),
                        ],
                        Text(
                          isLoading ? 'Saving' : 'Save',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                            color: isEdited
                                ? theme.colors.primary
                                : theme.colors.mutedForeground,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget buildItemImage() {
    return Center(
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppConstants.headerBorderRadius),
        child: _buildImage(),
      ),
    );
  }

  Widget _buildImage() {
    if (currentItem.imagePath == null || currentItem.imagePath!.isEmpty) {
      return _buildPlaceholder();
    }

    final imagePath = currentItem.imagePath!;

    if (imagePath.startsWith('assets/')) {
      return Image.asset(
        imagePath,
        width: AppConstants.mediumImageSize.toDouble(),
        height: AppConstants.mediumImageSize.toDouble(),
        fit: BoxFit.contain,
        alignment: Alignment.center,
        errorBuilder: (context, error, stackTrace) => _buildPlaceholder(),
      );
    }

    if (imagePath.startsWith('/data/') ||
        imagePath.startsWith('/var/') ||
        imagePath.contains('Documents')) {
      final file = File(imagePath);

      return FutureBuilder<bool>(
        future: file.exists(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return Container(
              width: AppConstants.mediumImageSize.toDouble(),
              height: AppConstants.mediumImageSize.toDouble(),
              color: Colors.grey[200],
              child: const Center(child: CircularProgressIndicator()),
            );
          }

          if (snapshot.data == true) {
            return Image.file(
              file,
              width: AppConstants.mediumImageSize.toDouble(),
              height: AppConstants.mediumImageSize.toDouble(),
              fit: BoxFit.contain,
              alignment: Alignment.center,
              errorBuilder: (context, error, stackTrace) => _buildPlaceholder(),
            );
          } else {
            return _buildPlaceholderWithError();
          }
        },
      );
    }

    if (imagePath.contains(':\\') || imagePath.startsWith('C:')) {
      return _buildPlaceholderWithError();
    }

    return _buildPlaceholder();
  }

  Widget _buildPlaceholder() {
    return Container(
      width: AppConstants.mediumImageSize.toDouble(),
      height: AppConstants.mediumImageSize.toDouble(),
      decoration: BoxDecoration(
        color: Colors.grey[300],
        borderRadius: BorderRadius.circular(AppConstants.headerBorderRadius),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.checkroom, color: Colors.grey[400], size: 60),
          const SizedBox(height: 10),
          Text(
            currentItem.category ?? 'Item',
            style: TextStyle(color: Colors.grey[600]),
          ),
        ],
      ),
    );
  }

  Widget _buildPlaceholderWithError() {
    return Container(
      width: AppConstants.mediumImageSize.toDouble(),
      height: AppConstants.mediumImageSize.toDouble(),
      decoration: BoxDecoration(
        color: Colors.orange.shade100,
        borderRadius: BorderRadius.circular(AppConstants.headerBorderRadius),
        border: Border.all(color: Colors.orange),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.broken_image, color: Colors.orange[600], size: 60),
          const SizedBox(height: 10),
          Text(
            'Invalid Image Path',
            style: TextStyle(color: Colors.orange[700]),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 5),
          ElevatedButton(
            onPressed: () => _fixImagePath(),
            child: const Text('Fix Path'),
          ),
        ],
      ),
    );
  }

  void _fixImagePath() {
    setState(() {
      currentItem = currentItem.copyWith(imagePath: null);
      isEdited = true;
    });
    showSnackBar('Image path cleared. Save to apply changes.');
  }

  Widget buildDetailsSection(FThemeData theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Details',
          style: theme.typography.xl2.copyWith(fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: AppConstants.defaultMargin),
        buildDetailRow(
          label: 'Name',
          value: currentItem.name,
          onTap: () => editField('name', currentItem.name, theme),
          theme: theme,
        ),
        const SizedBox(height: AppConstants.defaultMargin),
        buildDetailRow(
          label: 'Category',
          value: currentItem.category ?? 'Not set',
          onTap: () => editCategory(theme),
          theme: theme,
        ),
        const SizedBox(height: AppConstants.defaultMargin),
        buildDetailRow(
          label: 'Color',
          value: currentItem.color ?? 'Not set',
          onTap: () => editColor(theme),
          theme: theme,
        ),
        const SizedBox(height: AppConstants.defaultMargin),
        buildDetailRow(
          label: 'Material',
          value: currentItem.material ?? 'Not set',
          onTap: () => editMaterial(theme),
          theme: theme,
        ),
        const SizedBox(height: AppConstants.defaultMargin),
        buildDetailRow(
          label: 'Wear Count',
          value: currentItem.wearCount.toString(),
          onTap: () => editWearCount(theme),
          theme: theme,
        ),
      ],
    );
  }

  Widget buildDetailRow({
    required String label,
    required String value,
    required VoidCallback onTap,
    required FThemeData theme,
  }) {
    return GestureDetector(
      onTap: isLoading ? null : onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16.0),
        decoration: BoxDecoration(
          color: theme.colors.background,
          border: Border(
            bottom: BorderSide(color: theme.colors.muted, width: 0.5),
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              label,
              style: theme.typography.base.copyWith(
                fontWeight: FontWeight.w500,
                color: theme.colors.foreground,
              ),
            ),
            Text(
              value,
              style: theme.typography.base.copyWith(
                fontWeight: FontWeight.w400,
                color: theme.colors.foreground,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget buildDeleteButton(FThemeData theme) {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton(
        style: ElevatedButton.styleFrom(
          backgroundColor: theme.colors.destructive,
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(
              AppConstants.defaultBorderRadius,
            ),
          ),
        ),
        onPressed: isLoading ? null : () => showDeleteConfirmation(theme),
        child: isLoading
            ? const SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                ),
              )
            : Text(
                'Delete Item',
                style: theme.typography.base.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
      ),
    );
  }

  void editField(String fieldName, String currentValue, FThemeData theme) {
    if (isLoading) return;

    final TextEditingController controller = TextEditingController(
      text: currentValue,
    );

    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: theme.colors.background,
        title: Text(
          'Edit ${fieldName.toUpperCase()}',
          style: theme.typography.base.copyWith(fontWeight: FontWeight.w600),
        ),
        content: TextField(
          controller: controller,
          autofocus: true,
          maxLength: AppConstants.maxItemNameLength,
          decoration: InputDecoration(
            hintText: 'Enter new $fieldName',
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(
                AppConstants.defaultBorderRadius,
              ),
              borderSide: BorderSide(color: theme.colors.muted, width: 1.0),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              final newValue = controller.text.trim();
              if (newValue.isNotEmpty &&
                  newValue.length >= AppConstants.minItemNameLength) {
                setState(() {
                  if (fieldName == 'name') {
                    currentItem = currentItem.copyWith(name: newValue);
                  }
                  isEdited = true;
                });
                Navigator.pop(dialogContext);
              }
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  void editCategory(FThemeData theme) {
    if (isLoading) return;

    showPicker(
      title: 'Select Category',
      items: AppConstants.editItemCategories,
      currentValue: currentItem.category,
      onSelect: (category) {
        setState(() {
          currentItem = currentItem.copyWith(category: category);
          isEdited = true;
        });
      },
      theme: theme,
    );
  }

  void editColor(FThemeData theme) {
    if (isLoading) return;

    showPicker(
      title: 'Select Color',
      items: AppConstants.availableColors,
      currentValue: currentItem.color,
      onSelect: (color) {
        setState(() {
          currentItem = currentItem.copyWith(color: color);
          isEdited = true;
        });
      },
      theme: theme,
    );
  }

  void editMaterial(FThemeData theme) {
    if (isLoading) return;

    showPicker(
      title: 'Select Material',
      items: AppConstants.availableMaterials,
      currentValue: currentItem.material,
      onSelect: (material) {
        setState(() {
          currentItem = currentItem.copyWith(material: material);
          isEdited = true;
        });
      },
      theme: theme,
    );
  }

  void showPicker({
    required String title,
    required List<String> items,
    String? currentValue,
    required Function(String) onSelect,
    required FThemeData theme,
  }) {
    showModalBottomSheet(
      context: context,
      backgroundColor: theme.colors.background,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppConstants.defaultPadding),
        ),
      ),
      isScrollControlled: true,
      builder: (sheetContext) => Container(
        padding: const EdgeInsets.all(AppConstants.defaultPadding),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 4,
              margin: const EdgeInsets.only(
                bottom: AppConstants.defaultPadding,
              ),
              decoration: BoxDecoration(
                color: theme.colors.foreground.withOpacity(0.5),
                borderRadius: BorderRadius.circular(2.0),
              ),
            ),
            Text(
              title,
              style: theme.typography.xl2.copyWith(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: AppConstants.defaultPadding),
            ...items.map(
              (item) => ListTile(
                title: Text(
                  item,
                  style: theme.typography.base.copyWith(
                    fontWeight: item == currentValue
                        ? FontWeight.w600
                        : FontWeight.normal,
                  ),
                ),
                trailing: item == currentValue
                    ? Icon(Icons.check, color: theme.colors.primary)
                    : null,
                onTap: () {
                  onSelect(item);
                  Navigator.pop(sheetContext);
                },
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(
                    AppConstants.defaultBorderRadius,
                  ),
                ),
              ),
            ),
            const SizedBox(height: AppConstants.defaultPadding),
          ],
        ),
      ),
    );
  }

  void editWearCount(FThemeData theme) {
    if (isLoading) return;

    int tempWearCount = currentItem.wearCount;

    showDialog(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (builderContext, setDialogState) => AlertDialog(
          backgroundColor: theme.colors.background,
          title: Text(
            'Edit Wear Count',
            style: theme.typography.lg.copyWith(fontWeight: FontWeight.w600),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  IconButton(
                    onPressed: tempWearCount > AppConstants.minWearCount
                        ? () {
                            setDialogState(() {
                              tempWearCount--;
                            });
                          }
                        : null,
                    icon: const Icon(Icons.remove),
                    style: IconButton.styleFrom(
                      backgroundColor: theme.colors.muted,
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24.0,
                      vertical: 12.0,
                    ),
                    margin: const EdgeInsets.symmetric(horizontal: 16.0),
                    decoration: BoxDecoration(
                      border: Border.all(color: theme.colors.border),
                      borderRadius: BorderRadius.circular(
                        AppConstants.defaultBorderRadius,
                      ),
                    ),
                    child: Text(
                      tempWearCount.toString(),
                      style: theme.typography.xl.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: tempWearCount < AppConstants.maxWearCount
                        ? () {
                            setDialogState(() {
                              tempWearCount++;
                            });
                          }
                        : null,
                    icon: const Icon(Icons.add),
                    style: IconButton.styleFrom(
                      backgroundColor: theme.colors.muted,
                    ),
                  ),
                ],
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                setState(() {
                  currentItem = currentItem.copyWith(wearCount: tempWearCount);
                  isEdited = true;
                });
                Navigator.pop(dialogContext);
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
  }

  void showDeleteConfirmation(FThemeData theme) {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: theme.colors.background,
        title: Text(
          'Delete Item',
          style: theme.typography.lg.copyWith(fontWeight: FontWeight.w600),
        ),
        content: Text(
          'Are you sure you want to delete "${currentItem.name}"?',
          style: theme.typography.base,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            onPressed: () {
              Navigator.pop(dialogContext);
              deleteItem();
            },
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  void showUnsavedChangesDialog(FThemeData theme) {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: theme.colors.background,
        title: Text(
          'Unsaved Changes',
          style: theme.typography.lg.copyWith(fontWeight: FontWeight.w600),
        ),
        content: Text(
          'You have unsaved changes. Do you want to save them before leaving?',
          style: theme.typography.base,
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(dialogContext);
              Navigator.pop(context);
            },
            child: const Text('Discard'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(dialogContext);
              saveChanges();
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  Future<void> saveChanges() async {
    if (!mounted || !isEdited || isLoading) return;

    if (currentItem.id == null || currentItem.id!.isEmpty) {
      if (mounted) showSnackBar('Error: Item ID is missing', isError: true);
      return;
    }

    if (_clothingProvider == null) {
      if (mounted) showSnackBar('Error: Provider not available', isError: true);
      return;
    }

    if (mounted) {
      setState(() {
        isLoading = true;
      });
    }

    try {
      final success = await _clothingProvider!.updateItem(currentItem);

      if (!mounted) return;

      if (success) {
        setState(() {
          isEdited = false;
          isLoading = false;
        });

        showSnackBar(AppConstants.itemUpdatedSuccess);

        Future.delayed(AppConstants.longAnimation, () {
          if (mounted) {
            Navigator.pop(context, true);
          }
        });
      } else {
        setState(() {
          isLoading = false;
        });
        showSnackBar(AppConstants.itemUpdatedError, isError: true);
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          isLoading = false;
        });
        showSnackBar(
          '${AppConstants.itemUpdatedError}: ${e.toString()}',
          isError: true,
        );
      }
    }
  }

  Future<void> deleteItem() async {
    if (isLoading) return;

    if (currentItem.id == null || currentItem.id!.isEmpty) {
      showSnackBar('Error: Item ID is missing', isError: true);
      return;
    }

    if (_clothingProvider == null) {
      showSnackBar('Error: Provider not available', isError: true);
      return;
    }

    setState(() {
      isLoading = true;
    });

    try {
      final success = await _clothingProvider!.deleteItem(currentItem.id!);

      if (mounted) {
        if (success) {
          showSnackBar(AppConstants.itemDeletedSuccess);
          Navigator.pop(context, true);
        } else {
          showSnackBar(AppConstants.itemDeletedError, isError: true);
        }
      }
    } catch (e) {
      if (mounted) {
        showSnackBar('${AppConstants.itemDeletedError}: $e', isError: true);
      }
    } finally {
      if (mounted) {
        setState(() {
          isLoading = false;
        });
      }
    }
  }

  void showSnackBar(String message, {bool isError = false}) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: isError ? Colors.red : Colors.green,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(
              AppConstants.defaultBorderRadius,
            ),
          ),
          duration: const Duration(seconds: 3),
        ),
      );
    }
  }
}
