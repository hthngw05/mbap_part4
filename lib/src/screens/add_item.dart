import 'package:efit/src/constants/app_constant.dart';
import 'package:efit/src/providers/theme_provider.dart';
import 'package:efit/src/services/clothing_item_service.dart';
import 'package:efit/src/models/clothing_item.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:forui/forui.dart';
import 'package:provider/provider.dart';
import 'dart:io';

class AddItem extends StatefulWidget {
  final String? imagePath;

  const AddItem({Key? key, this.imagePath}) : super(key: key);

  @override
  State<AddItem> createState() => _AddItemState();
}

class _AddItemState extends State<AddItem> {
  final ClothingItemService _clothingService = ClothingItemService();
  final FirebaseAuth _auth = FirebaseAuth.instance;

  String itemName = "";
  String? selectedCategory;
  String? selectedColor;
  String? selectedMaterial;
  String? imagePath;
  int wearCount = AppConstants.minWearCount; // Use constant
  bool isLoading = false;

  @override
  void initState() {
    super.initState();
    imagePath = widget.imagePath;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();

    if (imagePath == null) {
      final Map<String, dynamic>? args =
          ModalRoute.of(context)?.settings.arguments as Map<String, dynamic>?;

      if (args != null && args['imagePath'] != null) {
        imagePath = args['imagePath'];
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<ThemeProvider>(
      builder: (context, themeProvider, child) {
        final theme = themeProvider.theme;

        return Scaffold(
          body: FScaffold(
            resizeToAvoidBottomInset: false,
            header: buildHeader(theme),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(
                AppConstants.defaultPadding,
              ), // Use constant
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  buildItemImage(theme),
                  const SizedBox(height: AppConstants.defaultPadding),
                  buildDetailsSection(theme),
                  const SizedBox(height: AppConstants.defaultPadding + 10),
                  buildAddButton(theme),
                ],
              ),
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
            'New Item',
            style: theme.typography.xl2.copyWith(
              fontWeight: FontWeight.w700,
              height: 1.33,
            ),
          ),
          prefixes: [
            FHeaderAction.x(
              onPress: () {
                Navigator.of(context).pop();
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget buildItemImage(FThemeData theme) {
    return Center(
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppConstants.headerBorderRadius),
        child: imagePath != null && imagePath!.isNotEmpty
            ? kIsWeb
                  ? Image.network(
                      // For web - handles base64 data URLs
                      imagePath!,
                      width: AppConstants.mediumImageSize.toDouble(),
                      height: AppConstants.mediumImageSize.toDouble(),
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) {
                        return buildImagePlaceholder(theme);
                      },
                    )
                  : Image.file(
                      // For mobile - handles local file paths
                      File(imagePath!),
                      width: AppConstants.mediumImageSize.toDouble(),
                      height: AppConstants.mediumImageSize.toDouble(),
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) {
                        return buildImagePlaceholder(theme);
                      },
                    )
            : buildImagePlaceholder(theme),
      ),
    );
  }

  Widget buildImagePlaceholder(FThemeData theme) {
    return Container(
      width: AppConstants.mediumImageSize.toDouble(),
      height: AppConstants.mediumImageSize.toDouble(),
      decoration: BoxDecoration(
        color: theme.colors.muted,
        borderRadius: BorderRadius.circular(AppConstants.headerBorderRadius),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.image, color: theme.colors.mutedForeground, size: 60),
          const SizedBox(height: 10),
          Text(
            imagePath == null ? 'No image selected' : 'Image not found',
            style: TextStyle(color: theme.colors.mutedForeground),
          ),
        ],
      ),
    );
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
          value: itemName.isEmpty ? 'Enter name' : itemName,
          onTap: () => showEditNameDialog(theme),
          theme: theme,
        ),
        const SizedBox(height: AppConstants.defaultMargin),
        buildDetailRow(
          label: 'Category',
          value: selectedCategory ?? 'Select',
          showArrow: true,
          onTap: () => showCategoryPicker(theme),
          theme: theme,
        ),
        const SizedBox(height: AppConstants.defaultMargin),
        buildDetailRow(
          label: 'Colour',
          value: selectedColor ?? 'Select',
          showArrow: true,
          onTap: () => showColorPicker(theme),
          theme: theme,
        ),
        const SizedBox(height: AppConstants.defaultMargin),
        buildDetailRow(
          label: 'Material',
          value: selectedMaterial ?? 'Select',
          showArrow: true,
          onTap: () => showMaterialPicker(theme),
          theme: theme,
        ),
        const SizedBox(height: 15.0),
        // Sustainability tip using constant
        Container(
          padding: const EdgeInsets.all(12),
          margin: const EdgeInsets.symmetric(
            vertical: AppConstants.defaultMargin,
          ),
          decoration: BoxDecoration(
            color: theme.colors.muted,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Icon(Icons.eco, color: theme.colors.primary),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  AppConstants.sustainabilityTip, // Use constant
                  style: theme.typography.sm.copyWith(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppConstants.defaultMargin),
        buildDetailRow(
          label: 'Wear Count',
          value: wearCount.toString(),
          onTap: () => showWearCountPicker(theme),
          theme: theme,
        ),
      ],
    );
  }

  Widget buildDetailRow({
    required String label,
    required String value,
    bool showArrow = false,
    required VoidCallback onTap,
    required FThemeData theme,
  }) {
    return GestureDetector(
      onTap: onTap,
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
            Row(
              children: [
                Text(
                  value,
                  style: theme.typography.base.copyWith(
                    fontWeight: FontWeight.w400,
                    color: (value == 'Select' || value == 'Enter name')
                        ? theme.colors.mutedForeground
                        : theme.colors.foreground,
                  ),
                ),
                if (showArrow) ...[
                  const SizedBox(width: 8),
                  Icon(
                    Icons.chevron_right,
                    color: theme.colors.mutedForeground,
                    size: 20,
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget buildAddButton(FThemeData theme) {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton(
        style: ElevatedButton.styleFrom(
          backgroundColor: theme.colors.primary,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(vertical: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(
              AppConstants.defaultBorderRadius,
            ), // Use constant
          ),
        ),
        onPressed: isLoading ? null : addItem,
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
                'Add Item',
                style: theme.typography.base.copyWith(
                  fontWeight: FontWeight.w600,
                  color: Colors.white,
                ),
              ),
      ),
    );
  }

  void showEditNameDialog(FThemeData theme) {
    final TextEditingController controller = TextEditingController(
      text: itemName,
    );

    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: theme.colors.background,
        title: Text(
          'Edit Name',
          style: theme.typography.base.copyWith(fontWeight: FontWeight.w600),
        ),
        content: TextField(
          controller: controller,
          autofocus: true,
          maxLength: AppConstants.maxItemNameLength, // Use constant
          decoration: InputDecoration(
            hintText: 'Enter item name',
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
              final newName = controller.text.trim();
              if (newName.isNotEmpty &&
                  newName.length >= AppConstants.minItemNameLength &&
                  newName.length <= AppConstants.maxItemNameLength) {
                setState(() {
                  itemName = newName;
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

  void showCategoryPicker(FThemeData theme) {
    showPicker(
      title: 'Select Category',
      items: AppConstants.addItemCategories, // Use constant
      currentValue: selectedCategory,
      onSelect: (category) {
        setState(() {
          selectedCategory = category;
        });
      },
      theme: theme,
    );
  }

  void showColorPicker(FThemeData theme) {
    showPicker(
      title: 'Select Color',
      items: AppConstants.availableColors, // Use constant
      currentValue: selectedColor,
      onSelect: (color) {
        setState(() {
          selectedColor = color;
        });
      },
      theme: theme,
    );
  }

  void showMaterialPicker(FThemeData theme) {
    showPicker(
      title: 'Select Material',
      items: AppConstants.availableMaterials, // Use constant
      currentValue: selectedMaterial,
      onSelect: (material) {
        setState(() {
          selectedMaterial = material;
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
      isScrollControlled: true,
      backgroundColor: theme.colors.background,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppConstants.defaultPadding), // Use constant
        ),
      ),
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

  void showWearCountPicker(FThemeData theme) {
    int tempWearCount = wearCount;

    showDialog(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (builderContext, setDialogState) => AlertDialog(
          backgroundColor: theme.colors.background,
          title: Text(
            'Set Wear Count',
            style: theme.typography.lg.copyWith(fontWeight: FontWeight.w600),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  IconButton(
                    onPressed:
                        tempWearCount >
                            AppConstants
                                .minWearCount // Use constant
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
                    onPressed:
                        tempWearCount <
                            AppConstants
                                .maxWearCount // Use constant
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
                  wearCount = tempWearCount;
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

  Future<void> addItem() async {
    // Validate required fields using constants
    if (itemName.trim().isEmpty ||
        itemName.trim().length < AppConstants.minItemNameLength) {
      showSnackBar(
        AppConstants.nameRequiredError,
        isError: true,
      ); // Use constant
      return;
    }

    if (selectedCategory == null) {
      showSnackBar(
        AppConstants.categoryRequiredError,
        isError: true,
      ); // Use constant
      return;
    }

    setState(() {
      isLoading = true;
    });

    try {
      final userId = _auth.currentUser?.uid;
      if (userId == null) {
        throw Exception(AppConstants.authenticationError); // Use constant
      }

      final newItem = ClothingItem.create(
        name: itemName,
        userId: userId,
        category: selectedCategory,
        color: selectedColor,
        material: selectedMaterial,
        wearCount: wearCount,
        imagePath: imagePath,
      );

      final savedItem = await _clothingService.createItem(newItem);
      print('Item saved successfully: ${savedItem.id}');

      if (!mounted) return;
      showSnackBar(AppConstants.itemAddedSuccess); // Use constant

      await Future.delayed(AppConstants.mediumAnimation); // Use constant

      if (!mounted) return;
      Navigator.of(context).pop();
    } catch (e) {
      print('Error adding item: $e');
      if (!mounted) return;
      showSnackBar(
        '${AppConstants.itemAddedError}: ${e.toString()}',
        isError: true,
      ); // Use constant
    } finally {
      if (mounted) {
        setState(() {
          isLoading = false;
        });
      }
    }
  }

  void showSnackBar(String message, {bool isError = false}) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Colors.red : Colors.green,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(
            AppConstants.defaultBorderRadius,
          ), // Use constant
        ),
      ),
    );
  }
}
