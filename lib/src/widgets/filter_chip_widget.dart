import 'package:efit/src/providers/filter_provider.dart';
import 'package:flutter/material.dart';
import 'package:forui/forui.dart';
import 'package:provider/provider.dart';

// this for the filter chip in the closet screen
// it allows user to filter items by category (not functional yet)
class FilterChips extends StatelessWidget {
  final List<String> filters = ['All', 'Tops', 'Outerwears', 'Pants', 'Shoes'];

  @override
  Widget build(BuildContext context) {
    final theme = FTheme.of(context);
    return Consumer(
      builder: (context, value, child) {
        final filterProvider = Provider.of<FilterProvider>(context);

        return SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children:
                filters.map((filter) {
                  final isSelected = filterProvider.selectedFilter == filter;
                  return Padding(
                    padding: const EdgeInsets.only(right: 8.0),
                    child: GestureDetector(
                      onTap: () => filterProvider.setFilter(filter),
                      child: Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color:
                              isSelected
                                  ? theme.colors.primary
                                  : theme.colors.background,
                          borderRadius: BorderRadius.circular(15),
                          border: Border.all(width: 0.5),
                        ),
                        child: Text(
                          filter,
                          style: TextStyle(
                            color:
                                isSelected
                                    ? theme.colors.mutedForeground
                                    : theme.colors.foreground,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
          ),
        );
      },
    );
  }
}
