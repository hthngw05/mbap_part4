import 'package:flutter/material.dart';

class FilterProvider with ChangeNotifier {
  String _selectedFilter = 'All';

  String get selectedFilter => _selectedFilter;

  // List of all available filters
  final List<String> availableFilters = [
    'All',
    'T-Shirt',
    'Shirt',
    'Pants',
    'Dress',
    'Jacket',
    'Accessories',
  ];

  // Method to update the selected filter
  void setFilter(String filter) {
    if (_selectedFilter != filter) {
      _selectedFilter = filter;
      print('Filter changed to: $filter');
      notifyListeners();
    }
  }

  // Method to reset filter to 'All'
  void clearFilter() {
    setFilter('All');
  }

  // Method to check if a specific filter is active
  bool isFilterActive(String filter) {
    return _selectedFilter == filter;
  }

  // Method to check if any filter other than 'All' is active
  bool get hasActiveFilter => _selectedFilter != 'All';
}
