import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../widgets/origin_card.dart';
import '../../../widgets/origin_button.dart';
import '../models/mock_portfolio.dart';
import '../services/mock_portfolio_service.dart';
import 'review_mock_portfolio_screen.dart';
import 'compare_mock_portfolios_screen.dart';

/// Saved Mock Portfolios Screen
/// Lists all saved mock portfolios with search and filter
class SavedMockPortfoliosScreen extends StatefulWidget {
  const SavedMockPortfoliosScreen({super.key});

  @override
  State<SavedMockPortfoliosScreen> createState() => _SavedMockPortfoliosScreenState();
}

class _SavedMockPortfoliosScreenState extends State<SavedMockPortfoliosScreen> {
  final _mockPortfolioService = MockPortfolioService();
  final _searchController = TextEditingController();
  List<MockPortfolio> _portfolios = [];
  List<MockPortfolio> _filteredPortfolios = [];
  bool _isLoading = true;
  String _sortBy = 'Performance';

  @override
  void initState() {
    super.initState();
    _loadPortfolios();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadPortfolios() async {
    setState(() {
      _isLoading = true;
    });

    try {
      final portfolios = await _mockPortfolioService.getSavedPortfolios();
      setState(() {
        _portfolios = portfolios;
        _filteredPortfolios = portfolios;
        _isLoading = false;
      });
      _applySort();
    } catch (e) {
      setState(() {
        _isLoading = false;
      });
    }
  }

  void _applySort() {
    final sorted = List<MockPortfolio>.from(_filteredPortfolios);
    switch (_sortBy) {
      case 'Performance':
        sorted.sort((a, b) => b.calculateAllTimePerformance().compareTo(a.calculateAllTimePerformance()));
        break;
      case 'Date':
        sorted.sort((a, b) => b.createdAt.compareTo(a.createdAt));
        break;
      case 'Risk':
        sorted.sort((a, b) => a.riskTolerance.compareTo(b.riskTolerance));
        break;
    }
    setState(() {
      _filteredPortfolios = sorted;
    });
  }

  void _onSearchChanged(String query) {
    if (query.isEmpty) {
      setState(() {
        _filteredPortfolios = _portfolios;
      });
    } else {
      setState(() {
        _filteredPortfolios = _portfolios.where((p) {
          return p.name.toLowerCase().contains(query.toLowerCase()) ||
              p.investmentGoal.toLowerCase().contains(query.toLowerCase());
        }).toList();
      });
    }
    _applySort();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? AppColors.darkBackground : AppColors.offWhite,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Text(
          'Saved Mock Portfolios',
          style: AppTypography.titleLarge.copyWith(
            color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.add),
            onPressed: () {
              Navigator.of(context).pop();
            },
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            // Search Bar
            Padding(
              padding: const EdgeInsets.all(AppSpacing.screenPadding),
              child: TextField(
                controller: _searchController,
                decoration: InputDecoration(
                  hintText: 'Search for a portfolio',
                  prefixIcon: const Icon(Icons.search),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  filled: true,
                  fillColor: isDark ? AppColors.darkSurface : AppColors.white,
                ),
                onChanged: _onSearchChanged,
              ),
            ),

            // Filter/Sort
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.screenPadding),
              child: Row(
                children: [
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      value: _sortBy,
                      decoration: InputDecoration(
                        labelText: _sortBy,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                        filled: true,
                        fillColor: isDark ? AppColors.darkSurface : AppColors.white,
                      ),
                      items: ['Performance', 'Date', 'Risk'].map((option) {
                        return DropdownMenuItem(
                          value: option,
                          child: Text(option),
                        );
                      }).toList(),
                      onChanged: (value) {
                        if (value != null) {
                          setState(() {
                            _sortBy = value;
                          });
                          _applySort();
                        }
                      },
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),

            // Portfolio List
            Expanded(
              child: _isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : _filteredPortfolios.isEmpty
                      ? Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.folder_outlined,
                                size: 64,
                                color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
                              ),
                              const SizedBox(height: AppSpacing.md),
                              Text(
                                'No saved portfolios',
                                style: AppTypography.bodyMedium.copyWith(
                                  color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        )
                      : ListView.builder(
                          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.screenPadding),
                          itemCount: _filteredPortfolios.length,
                          itemBuilder: (context, index) {
                            final portfolio = _filteredPortfolios[index];
                            return _buildPortfolioCard(portfolio, isDark);
                          },
                        ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPortfolioCard(MockPortfolio portfolio, bool isDark) {
    final performance = portfolio.calculateAllTimePerformance();
    final isPositive = performance >= 0;

    return OriginCard(
      margin: const EdgeInsets.only(bottom: AppSpacing.md),
      onTap: () {
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (context) => ReviewMockPortfolioScreen(mockPortfolio: portfolio),
          ),
        );
      },
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  portfolio.name,
                  style: AppTypography.titleMedium.copyWith(
                    color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Row(
                  children: [
                    Text(
                      '${isPositive ? '+' : ''}${performance.toStringAsFixed(1)}%',
                      style: AppTypography.bodyMedium.copyWith(
                        color: isPositive ? AppColors.success : AppColors.error,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Text(
                      '(All Time)',
                      style: AppTypography.bodySmall.copyWith(
                        color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.xs),
                Row(
                  children: [
                    Text(
                      'Created: ${DateFormat('MM/dd/yyyy').format(portfolio.createdAt)}',
                      style: AppTypography.bodySmall.copyWith(
                        color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Text(
                      '•',
                      style: AppTypography.bodySmall.copyWith(
                        color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Text(
                      'Risk: ${portfolio.riskLevel}',
                      style: AppTypography.bodySmall.copyWith(
                        color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          PopupMenuButton(
            itemBuilder: (context) => [
              const PopupMenuItem(
                value: 'compare',
                child: Text('Compare'),
              ),
              const PopupMenuItem(
                value: 'delete',
                child: Text('Delete'),
              ),
            ],
            onSelected: (value) {
              if (value == 'compare') {
                String mapRiskToPersona(String risk) {
                  final r = risk.toLowerCase();
                  if (r.contains('high') || r.contains('aggressive')) return 'tech_growth';
                  if (r.contains('low') || r.contains('conservative')) return 'safe_steady';
                  return 'balanced_core';
                }
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (context) => CompareMockPortfoliosScreen(
                      leftPersonaId: mapRiskToPersona(portfolio.riskLevel),
                      rightPersonaId: 'balanced_core',
                    ),
                  ),
                );
              } else if (value == 'delete') {
                _deletePortfolio(portfolio);
              }
            },
          ),
        ],
      ),
    );
  }

  Future<void> _deletePortfolio(MockPortfolio portfolio) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Portfolio'),
        content: Text('Are you sure you want to delete "${portfolio.name}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      try {
        await _mockPortfolioService.deleteMockPortfolio(portfolio.id);
        _loadPortfolios();
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Error deleting portfolio: $e')),
          );
        }
      }
    }
  }
}

