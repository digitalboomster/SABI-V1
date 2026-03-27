import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../widgets/origin_card.dart';
import '../../../widgets/origin_button.dart';
import '../../../widgets/origin_input_field.dart';
import '../services/roundup_service.dart';
import '../services/savings_wallet_service.dart';
import '../models/savings_product.dart';

/// Round-Up Settings Screen - Configure transaction round-ups
class RoundupSettingsScreen extends StatefulWidget {
  const RoundupSettingsScreen({super.key});

  @override
  State<RoundupSettingsScreen> createState() => _RoundupSettingsScreenState();
}

class _RoundupSettingsScreenState extends State<RoundupSettingsScreen> {
  final RoundupService _roundupService = RoundupService();
  final SavingsWalletService _savingsWallet = SavingsWalletService();
  RoundupConfig? _config;
  List<SavingsProduct> _products = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    try {
      final config = await _roundupService.getConfig();
      final products = await _savingsWallet.getAllProducts();
      setState(() {
        _config = config;
        _products = products;
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _saveConfig() async {
    if (_config == null) return;

    await _roundupService.saveConfig(_config!);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Round-up settings saved')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    if (_isLoading || _config == null) {
      return Scaffold(
        backgroundColor: isDark ? AppColors.darkBackground : AppColors.offWhite,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          title: Text(
            'Round-Up Settings',
            style: AppTypography.titleLarge.copyWith(
              color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
            ),
          ),
        ),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      backgroundColor: isDark ? AppColors.darkBackground : AppColors.offWhite,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Text(
          'Round-Up Settings',
          style: AppTypography.titleLarge.copyWith(
            color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.screenPadding),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: AppSpacing.lg),
              OriginCard(
                padding: const EdgeInsets.all(AppSpacing.cardPadding),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Enable Round-Ups',
                            style: AppTypography.titleMedium.copyWith(
                              color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Text(
                            'Automatically round up transactions and save the difference',
                            style: AppTypography.bodySmall.copyWith(
                              color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Switch(
                      value: _config!.enabled,
                      onChanged: (value) {
                        setState(() {
                          _config = _config!.copyWith(enabled: value);
                        });
                        _saveConfig();
                      },
                      activeColor: AppColors.brandPrimary,
                    ),
                  ],
                ),
              ),
              if (_config!.enabled) ...[
                const SizedBox(height: AppSpacing.lg),
                OriginCard(
                  padding: const EdgeInsets.all(AppSpacing.cardPadding),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Round-Up Amount',
                        style: AppTypography.titleMedium.copyWith(
                          color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      Text(
                        'Round to nearest: ₦${_config!.roundupAmount.toStringAsFixed(0)}',
                        style: AppTypography.titleLarge.copyWith(
                          color: AppColors.brandPrimary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Slider(
                        value: _config!.roundupAmount,
                        min: 50,
                        max: 1000,
                        divisions: 19,
                        label: '₦${_config!.roundupAmount.toStringAsFixed(0)}',
                        onChanged: (value) {
                          setState(() {
                            _config = _config!.copyWith(roundupAmount: value);
                          });
                          _saveConfig();
                        },
                      ),
                      const SizedBox(height: AppSpacing.md),
                      Text(
                        'Multiplier',
                        style: AppTypography.titleMedium.copyWith(
                          color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Text(
                        '${_config!.multiplier}x',
                        style: AppTypography.titleLarge.copyWith(
                          color: AppColors.brandPrimary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Slider(
                        value: _config!.multiplier.toDouble(),
                        min: 1,
                        max: 5,
                        divisions: 4,
                        label: '${_config!.multiplier}x',
                        onChanged: (value) {
                          setState(() {
                            _config = _config!.copyWith(multiplier: value.round());
                          });
                          _saveConfig();
                        },
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                OriginCard(
                  padding: const EdgeInsets.all(AppSpacing.cardPadding),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Target Savings Product',
                        style: AppTypography.titleMedium.copyWith(
                          color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      ..._products.map((product) => RadioListTile<String>(
                        title: Text(product.name),
                        subtitle: Text(product.type.name),
                        value: product.id,
                        groupValue: _config!.targetProductId,
                        onChanged: (value) {
                          setState(() {
                            _config = _config!.copyWith(targetProductId: value);
                          });
                          _saveConfig();
                        },
                      )),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: AppSpacing.xxl),
            ],
          ),
        ),
      ),
    );
  }
}

extension RoundupConfigExtension on RoundupConfig {
  RoundupConfig copyWith({
    bool? enabled,
    double? roundupAmount,
    String? targetProductId,
    int? multiplier,
  }) {
    return RoundupConfig(
      enabled: enabled ?? this.enabled,
      roundupAmount: roundupAmount ?? this.roundupAmount,
      targetProductId: targetProductId ?? this.targetProductId,
      multiplier: multiplier ?? this.multiplier,
    );
  }
}
