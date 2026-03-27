import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../widgets/origin_card.dart';
import '../../../widgets/origin_button.dart';
import '../models/demo_scenario.dart';
import '../services/demo_mode_service.dart';
import '../data/scenarios.dart';

/// Demo Mode Screen
/// Allows selection and management of demo scenarios
class DemoModeScreen extends StatefulWidget {
  const DemoModeScreen({super.key});

  @override
  State<DemoModeScreen> createState() => _DemoModeScreenState();
}

class _DemoModeScreenState extends State<DemoModeScreen> {
  final DemoModeService _demoService = DemoModeService();
  bool _isDemoModeEnabled = false;
  DemoScenario? _currentScenario;
  List<DemoScenario> _availableScenarios = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadDemoState();
  }

  Future<void> _loadDemoState() async {
    setState(() => _isLoading = true);
    try {
      final isEnabled = await _demoService.isDemoModeEnabled();
      final currentScenario = await _demoService.getCurrentScenario();
      final allScenarios = getAllScenarios();

      setState(() {
        _isDemoModeEnabled = isEnabled;
        _currentScenario = currentScenario;
        _availableScenarios = allScenarios;
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _toggleDemoMode(bool enabled) async {
    try {
      if (enabled) {
        await _demoService.enableDemoMode();
      } else {
        await _demoService.disableDemoMode();
      }
      await _loadDemoState();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(enabled ? 'Demo mode enabled' : 'Demo mode disabled'),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    }
  }

  Future<void> _selectScenario(DemoScenario scenario) async {
    try {
      await _demoService.setCurrentScenario(scenario.id);
      await _demoService.enableDemoMode();
      await _loadDemoState();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Scenario "${scenario.name}" loaded'),
          ),
        );
        Navigator.of(context).pop();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error loading scenario: $e')),
        );
      }
    }
  }

  Future<void> _resetScenario() async {
    try {
      await _demoService.resetScenario();
      await _loadDemoState();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Scenario reset to start')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error resetting scenario: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? AppColors.darkBackground : AppColors.offWhite,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Text(
          'Demo Mode',
          style: AppTypography.titleLarge.copyWith(
            color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      body: SafeArea(
        child: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : SingleChildScrollView(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Demo Mode Toggle
                    OriginCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'Demo Mode',
                                style: AppTypography.titleMedium.copyWith(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              Switch(
                                value: _isDemoModeEnabled,
                                onChanged: _toggleDemoMode,
                              ),
                            ],
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          Text(
                            _isDemoModeEnabled
                                ? 'Demo mode is active. The app will use pre-configured scenario data.'
                                : 'Enable demo mode to use pre-configured scenarios for presentations.',
                            style: AppTypography.bodyMedium,
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: AppSpacing.md),

                    // Current Scenario
                    if (_currentScenario != null) ...[
                      OriginCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Current Scenario',
                              style: AppTypography.titleMedium.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: AppSpacing.sm),
                            Text(
                              _currentScenario!.name,
                              style: AppTypography.bodyLarge.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: AppSpacing.xs),
                            Text(
                              _currentScenario!.description,
                              style: AppTypography.bodySmall,
                            ),
                            const SizedBox(height: AppSpacing.md),
                            OriginButton(
                              text: 'Reset Scenario',
                              onPressed: _resetScenario,
                              isOutlined: true,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                    ],

                    // Available Scenarios
                    Text(
                      'Available Scenarios',
                      style: AppTypography.titleLarge.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    ..._availableScenarios.map((scenario) => Padding(
                          padding: const EdgeInsets.only(bottom: AppSpacing.md),
                          child: OriginCard(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            scenario.name,
                                            style: AppTypography.bodyLarge.copyWith(
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                          const SizedBox(height: AppSpacing.xs),
                                          Text(
                                            scenario.description,
                                            style: AppTypography.bodySmall,
                                          ),
                                        ],
                                      ),
                                    ),
                                    if (_currentScenario?.id == scenario.id)
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: AppSpacing.sm,
                                          vertical: AppSpacing.xs,
                                        ),
                                        decoration: BoxDecoration(
                                          color: AppColors.success.withOpacity(0.1),
                                          borderRadius: BorderRadius.circular(8),
                                        ),
                                        child: Text(
                                          'ACTIVE',
                                          style: AppTypography.bodySmall.copyWith(
                                            color: AppColors.success,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                                const SizedBox(height: AppSpacing.md),
                                OriginButton(
                                  text: 'Load Scenario',
                                  onPressed: () => _selectScenario(scenario),
                                  isOutlined: _currentScenario?.id != scenario.id,
                                ),
                              ],
                            ),
                          ),
                        )),
                  ],
                ),
              ),
      ),
    );
  }
}
