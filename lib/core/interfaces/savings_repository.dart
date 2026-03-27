import '../../features/savings/models/savings_product.dart';

/// Interface for Savings Repository
/// Abstracts data access for savings products and transactions
abstract class ISavingsRepository {
  /// Get all savings products for current user
  Future<List<SavingsProduct>> getAllProducts();

  /// Get product by ID
  Future<SavingsProduct?> getProduct(String productId);

  /// Get products by type
  Future<List<SavingsProduct>> getProductsByType(SavingsProductType type);

  /// Create new savings product
  Future<SavingsProduct> createProduct(SavingsProduct product);

  /// Update product
  Future<void> updateProduct(SavingsProduct product);

  /// Delete product
  Future<void> deleteProduct(String productId);

  /// Get total savings across all products
  Future<double> getTotalSavings();

  /// Deposit to product
  Future<void> depositToProduct(String productId, double amount, {
    String? intent,
    String? emotionalTag,
    String? category,
  });

  /// Withdraw from product
  Future<void> withdrawFromProduct(String productId, double amount, {
    String? intent,
  });

  /// Transfer between products
  Future<void> transferBetweenProducts(
    String fromProductId,
    String toProductId,
    double amount,
  );

  /// Get transactions for product
  Future<List<Map<String, dynamic>>> getProductTransactions(
    String productId, {
    int limit = 50,
  });

  /// Get all transactions
  Future<List<Map<String, dynamic>>> getAllTransactions({int limit = 100});

  /// Stream of all products (real-time updates)
  Stream<List<SavingsProduct>> watchProducts();

  /// Stream of transactions for product
  Stream<List<Map<String, dynamic>>> watchProductTransactions(String productId);
}

