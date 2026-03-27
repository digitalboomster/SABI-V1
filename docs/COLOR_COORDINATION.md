# Color Coordination System

## Overview
The app now uses a centralized color coordination system to ensure consistent color usage throughout all screens and components.

## Color Coordination Class
Located at: `lib/core/theme/color_coordination.dart`

### Primary Actions
- **Primary Actions** (Main CTAs, Primary Buttons): Use `AppColors.primaryGradient` (mint to blue)
- **Secondary Actions** (Secondary Buttons): Use `AppColors.brandAmber` (gold)

### Status Colors
- **Success**: `AppColors.success` (green) - for positive metrics, confirmations, gains
- **Error**: `AppColors.error` (red) - for negative metrics, errors, losses
- **Warning**: `AppColors.warning` (amber) - for warnings, cautions
- **Info**: `AppColors.info` (blue) - for information, neutral info

### Icon Colors
- **Primary Icons**: `ColorCoordination.iconPrimary(context)` - uses brandPrimary/brandMint based on theme
- **Secondary Icons**: `ColorCoordination.iconSecondary(context)` - uses brandAmber
- **Accent Icons**: `ColorCoordination.iconAccent(context)` - uses brandLilac

### Text Colors
- **Primary Text**: `ColorCoordination.textPrimary(context)` - adapts to theme
- **Secondary Text**: `ColorCoordination.textSecondary(context)` - adapts to theme
- **Tertiary Text**: `ColorCoordination.textTertiary(context)` - adapts to theme

### Surface Colors
- **Card Surface**: `ColorCoordination.surfaceColor(context)` - adapts to theme
- **Border**: `ColorCoordination.borderColor(context)` - adapts to theme
- **Background**: `ColorCoordination.backgroundColor(context)` - adapts to theme

## Updated Components

### IllustrationContainer
Now supports coordinated colors:
```dart
IllustrationContainer(
  icon: Icons.auto_awesome,
  usePrimaryColor: true,  // Uses coordinated primary color
  size: 48,
  elevated: true,
)
```

Options:
- `usePrimaryColor: true` - Uses brandPrimary/brandMint gradient
- `useSecondaryColor: true` - Uses brandAmber
- `useAccentColor: true` - Uses brandLilac
- `color: Color(...)` - Still supports custom colors when needed

## Usage Examples

### Before (Inconsistent)
```dart
color: isDark ? AppColors.gold : AppColors.charcoal,
```

### After (Coordinated)
```dart
usePrimaryColor: true,  // Automatically adapts to theme
```

### Text Colors
```dart
// Before
color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,

// After
color: ColorCoordination.textPrimary(context),
```

### Status Colors
```dart
// Use coordinated status colors
ColorCoordination.statusColor('success', context)
ColorCoordination.statusColor('error', context)
ColorCoordination.statusColor('warning', context)
```

## Implementation Status

✅ **Completed:**
- Color coordination system created
- IllustrationContainer updated to support coordinated colors
- Insights screen updated to use coordinated colors
- Quick action cards use coordinated icon colors
- Text colors use coordination system

🔄 **In Progress:**
- Other screens will gradually adopt the coordination system
- All new code should use ColorCoordination class

## Best Practices

1. **Always use ColorCoordination** for theme-aware colors
2. **Use IllustrationContainer** with `usePrimaryColor`, `useSecondaryColor`, or `useAccentColor` flags
3. **Avoid hardcoding** `isDark ? AppColors.X : AppColors.Y` patterns
4. **Use status colors** from ColorCoordination for consistency
5. **Test in both light and dark modes** to ensure proper adaptation

## Migration Guide

When updating existing screens:
1. Import `color_coordination.dart`
2. Replace `isDark ? AppColors.X : AppColors.Y` with `ColorCoordination.method(context)`
3. Update `IllustrationContainer` to use coordinated color flags
4. Use `ColorCoordination.statusColor()` for status-based colors
