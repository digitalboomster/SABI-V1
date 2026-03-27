import 'package:flutter_test/flutter_test.dart';
import 'package:savvy_bee_invest/core/utils/pagination_helper.dart';

void main() {
  group('PaginationHelper', () {
    test('should paginate items correctly', () {
      final items = List.generate(25, (i) => i);
      final helper = PaginationHelper<int>(
        items: items,
        pageSize: 10,
      );

      final page1 = helper.getPage(1);
      expect(page1.length, 10);
      expect(page1, [0, 1, 2, 3, 4, 5, 6, 7, 8, 9]);

      final page2 = helper.getPage(2);
      expect(page2.length, 10);
      expect(page2, [10, 11, 12, 13, 14, 15, 16, 17, 18, 19]);

      final page3 = helper.getPage(3);
      expect(page3.length, 5);
      expect(page3, [20, 21, 22, 23, 24]);
    });

    test('should calculate total pages correctly', () {
      final helper = PaginationHelper<int>(
        items: List.generate(25, (i) => i),
        pageSize: 10,
      );

      expect(helper.totalPages, 3);
    });

    test('should check if more pages exist', () {
      final helper = PaginationHelper<int>(
        items: List.generate(25, (i) => i),
        pageSize: 10,
      );

      expect(helper.hasMorePages(1), true);
      expect(helper.hasMorePages(2), true);
      expect(helper.hasMorePages(3), false);
    });

    test('should handle empty items', () {
      final helper = PaginationHelper<int>(
        items: [],
        pageSize: 10,
      );

      expect(helper.getPage(1), []);
      expect(helper.totalPages, 0);
      expect(helper.hasMorePages(1), false);
    });
  });

  group('PaginatedData', () {
    test('should create from list correctly', () {
      final items = List.generate(25, (i) => i);
      final paginated = PaginatedData.fromList(
        items: items,
        currentPage: 1,
        pageSize: 10,
      );

      expect(paginated.items.length, 25);
      expect(paginated.currentPage, 1);
      expect(paginated.totalPages, 3);
      expect(paginated.totalItems, 25);
      expect(paginated.hasMore, true);
    });

    test('should create empty paginated data', () {
      final paginated = PaginatedData.empty<int>();

      expect(paginated.items, []);
      expect(paginated.currentPage, 0);
      expect(paginated.totalPages, 0);
      expect(paginated.hasMore, false);
    });
  });
}

