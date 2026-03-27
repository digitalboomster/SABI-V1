import 'package:flutter/material.dart';

/// Lazy loader widget - Loads content on demand
class LazyLoader extends StatelessWidget {
  final Widget child;
  final VoidCallback? onLoad;
  final bool enabled;

  const LazyLoader({
    super.key,
    required this.child,
    this.onLoad,
    this.enabled = true,
  });

  @override
  Widget build(BuildContext context) {
    if (!enabled) return child;

    return child; // Simplified - full implementation would use NotificationListener
  }
}

/// Lazy list builder - Builds items on demand
class LazyListBuilder<T> extends StatelessWidget {
  final List<T> items;
  final Widget Function(BuildContext, T, int) itemBuilder;
  final ScrollController? controller;
  final VoidCallback? onLoadMore;
  final bool hasMore;
  final Widget? loadingIndicator;
  final EdgeInsets? padding;

  const LazyListBuilder({
    super.key,
    required this.items,
    required this.itemBuilder,
    this.controller,
    this.onLoadMore,
    this.hasMore = false,
    this.loadingIndicator,
    this.padding,
  });

  @override
  Widget build(BuildContext context) {
    final scrollController = controller ?? ScrollController();

    // Listen for scroll position to trigger load more
    scrollController.addListener(() {
      if (hasMore &&
          scrollController.position.pixels >=
              scrollController.position.maxScrollExtent * 0.8) {
        onLoadMore?.call();
      }
    });

    return ListView.builder(
      controller: scrollController,
      padding: padding,
      itemCount: items.length + (hasMore ? 1 : 0),
      itemBuilder: (context, index) {
        if (index >= items.length) {
          return loadingIndicator ?? const SizedBox(height: 50);
        }
        return itemBuilder(context, items[index], index);
      },
    );
  }
}

