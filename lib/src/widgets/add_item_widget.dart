import 'package:efit/src/widgets/photo_selection_widget.dart';
import 'package:flutter/material.dart';
import 'package:forui/forui.dart';

class AddItemWidget extends StatelessWidget {
  const AddItemWidget({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return FHeaderAction(
      icon: const Icon(FIcons.plus),
      onPress: () => showPhotoSelectionWidget(context),
    );
  }

  void showPhotoSelectionWidget(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (sheetContext) => PhotoSelectionWidget(),
    );
  }
}
