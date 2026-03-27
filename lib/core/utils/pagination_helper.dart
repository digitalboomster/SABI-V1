/// Pagination Helper - Handles pagination for lists
class PaginationHelper<T> {
  final List<T> _allItems;
  final int _pageSize;

  PaginationHelper({
    required List<T> items,
    int pageSize = 20,
  })  : _allItems = items,
        _pageSize = pageSize;

  /// Get page of items
  List<T> getPage(int pageNumber) {
    if (pageNumber < 1) return [];
    if (_allItems.isEmpty) return [];

    final startIndex = (pageNumber - 1) * _pageSize;
    final endIndex = (startIndex + _pageSize).clamp(0, _allItems.length);

    if (startIndex >= _allItems.length) return [];

    return _allItems.sublist(startIndex, endIndex);
  }

  /// Get total number of pages
  int get totalPages {
    if (_allItems.isEmpty) return 0;
    return ((_allItems.length - 1) / _pageSize).floor() + 1;
  }

  /// Check if there are more pages
  bool hasMorePages(int currentPage) {
    return currentPage < totalPages;
  }

  /// Get total number of items
  int get totalItems => _allItems.length;

  /// Get current page size
  int get pageSize => _pageSize;
}

/// Paginated data model
class PaginatedData<T> {
  final List<T> items;
  final int currentPage;
  final int totalPages;
  final int totalItems;
  final bool hasMore;

  const PaginatedData({
    required this.items,
    required this.currentPage,
    required this.totalPages,
    required this.totalItems,
    required this.hasMore,
  });

  /// Create empty paginated data
  static PaginatedData<T> empty<T>() {
    return PaginatedData<T>(
      items: const [],
      currentPage: 0,
      totalPages: 0,
      totalItems: 0,
      hasMore: false,
    );
  }

  /// Create paginated data from list
  factory PaginatedData.fromList({
    required List<T> items,
    required int currentPage,
    required int pageSize,
  }) {
    final totalItems = items.length;
    final totalPages = totalItems > 0
        ? ((totalItems - 1) / pageSize).floor() + 1
        : 0;
    final hasMore = currentPage < totalPages;

    return PaginatedData<T>(
      items: items,
      currentPage: currentPage,
      totalPages: totalPages,
      totalItems: totalItems,
      hasMore: hasMore,
    );
  }
}

