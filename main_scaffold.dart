import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import '../core/theme/theme_extensions.dart';
import '../core/theme/theme_provider.dart';
import '../core/utilities/motion_utils.dart';
import '../shared/models/nav_destination.dart';
import '../shared/widgets/moment_bottom_nav_bar.dart';
import '../shared/widgets/moment_opening_overlay.dart';
import '../shared/widgets/selection_action_bar.dart';
import 'albums/presentation/albums_screen.dart';
import 'explore/presentation/explore_screen.dart';
import 'media/domain/media_item.dart';
import 'media/presentation/media_library_provider.dart';
import 'media/presentation/media_selection_provider.dart';
import 'photos/presentation/photos_screen.dart';
import 'settings/presentation/settings_screen.dart';
import 'welcome/presentation/welcome_provider.dart';
import 'welcome/presentation/welcome_screen.dart';

class MainScaffold extends ConsumerStatefulWidget {
  const MainScaffold({super.key});

  @override
  ConsumerState<MainScaffold> createState() => _MainScaffoldState();
}

class _MainScaffoldState extends ConsumerState<MainScaffold>
    with WidgetsBindingObserver {
  int _currentIndex = 0;
  int _previousIndex = 0;
  final Set<int> _mountedTabs = {0};
  bool _showOpeningOverlay = true;
  double _scrollDeltaAccumulator = 0.0;
  final ValueNotifier<bool> _dockVisibleNotifier = ValueNotifier<bool>(true);
  late final List<ScrollController> _scrollControllers;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _scrollControllers = List.generate(
      NavDestination.values.length,
      (_) => ScrollController(),
    );
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && mounted) {
      ref.read(mediaLibraryProvider.notifier).onAppResumed();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _dockVisibleNotifier.dispose();
    for (final controller in _scrollControllers) {
      controller.dispose();
    }
    super.dispose();
  }

  bool _handleScrollNotification(ScrollNotification notification) {
    if (_currentIndex != 0 || notification.metrics.axis != Axis.vertical) {
      return false;
    }

    if (notification is ScrollUpdateNotification) {
      if (notification.metrics.outOfRange) return false;

      final delta = notification.scrollDelta ?? 0.0;
      if (delta == 0.0) return false;

      if ((delta > 0 && _scrollDeltaAccumulator < 0) ||
          (delta < 0 && _scrollDeltaAccumulator > 0)) {
        _scrollDeltaAccumulator = 0.0;
      }
      _scrollDeltaAccumulator += delta;

      final pixels = notification.metrics.pixels;
      if (pixels <= 12.0 || _scrollDeltaAccumulator < -14.0) {
        if (!_dockVisibleNotifier.value) {
          _dockVisibleNotifier.value = true;
        }
      } else if (_scrollDeltaAccumulator > 28.0 && pixels > 28.0) {
        if (_dockVisibleNotifier.value) {
          _dockVisibleNotifier.value = false;
        }
      }
    } else if (notification is ScrollEndNotification) {
      _scrollDeltaAccumulator = 0.0;
      if (!_dockVisibleNotifier.value) {
        _dockVisibleNotifier.value = true;
      }
    }
    return false;
  }

  void _onTabTapped(int index) {
    if (_currentIndex == index) return;
    _scrollDeltaAccumulator = 0.0;
    _dockVisibleNotifier.value = true;
    ref.read(mediaSelectionProvider.notifier).clear();
    setState(() {
      _previousIndex = _currentIndex;
      _mountedTabs.add(index);
      _currentIndex = index;
    });
  }

  void _onActiveTabReselected(int index) {
    final controller = _scrollControllers[index];
    if (!controller.hasClients || controller.offset <= 0) return;

    final reduceMotion = MotionUtils.isReduceMotionEnabled(
      context,
      ref.read(reduceMotionOverrideProvider),
    );
    if (reduceMotion) {
      controller.jumpTo(0);
    } else {
      controller.animateTo(
        0,
        duration: MotionUtils.durationStandard,
        curve: MotionUtils.standardCurve,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotionOverride = ref.watch(reduceMotionOverrideProvider);
    final hapticEnabled = ref.watch(hapticFeedbackProvider);
    final firstLaunchCompleted = ref.watch(firstLaunchCompletedProvider);
    final selectedUris = ref.watch(mediaSelectionProvider);
    final isSelectionMode = _currentIndex == 0 && selectedUris.isNotEmpty;

    final selectedItems = isSelectionMode
        ? ref
            .watch(mediaLibraryProvider.select((s) => s.items))
            .where((item) => selectedUris.contains(item.contentUri))
            .toList(growable: false)
        : const <MediaItem>[];

    final Widget mainContent;
    if (firstLaunchCompleted == null) {
      mainContent = ColoredBox(
        key: const ValueKey('welcome_loading'),
        color: context.colors.background,
      );
    } else if (!firstLaunchCompleted) {
      mainContent = WelcomeScreen(
        key: const ValueKey('welcome_screen'),
        onGetStarted: () => ref
            .read(firstLaunchCompletedProvider.notifier)
            .completeFirstLaunch(),
      );
    } else {
      mainContent = Stack(
        key: const ValueKey('main_gallery'),
        children: [
          Scaffold(
            extendBody: true,
            body: NotificationListener<ScrollNotification>(
              onNotification: _handleScrollNotification,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  _AnimatedTabSlot(
                    isActive: _currentIndex == 0,
                    slideDirection: _currentIndex >= _previousIndex ? 1.0 : -1.0,
                    reduceMotionOverride: reduceMotionOverride,
                    child: PhotosScreen(scrollController: _scrollControllers[0]),
                  ),
                  _AnimatedTabSlot(
                    isActive: _currentIndex == 1,
                    slideDirection: _currentIndex >= _previousIndex ? 1.0 : -1.0,
                    reduceMotionOverride: reduceMotionOverride,
                    child: _mountedTabs.contains(1)
                        ? AlbumsScreen(scrollController: _scrollControllers[1])
                        : const SizedBox.shrink(),
                  ),
                  _AnimatedTabSlot(
                    isActive: _currentIndex == 2,
                    slideDirection: _currentIndex >= _previousIndex ? 1.0 : -1.0,
                    reduceMotionOverride: reduceMotionOverride,
                    child: _mountedTabs.contains(2)
                        ? ExploreScreen(scrollController: _scrollControllers[2])
                        : const SizedBox.shrink(),
                  ),
                  _AnimatedTabSlot(
                    isActive: _currentIndex == 3,
                    slideDirection: _currentIndex >= _previousIndex ? 1.0 : -1.0,
                    reduceMotionOverride: reduceMotionOverride,
                    child: _mountedTabs.contains(3)
                        ? SettingsScreen(scrollController: _scrollControllers[3])
                        : const SizedBox.shrink(),
                  ),
                ],
              ),
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: _FloatingBottomDockHost(
              visibleNotifier: _dockVisibleNotifier,
              forceVisible: isSelectionMode || _currentIndex != 0,
              isSelectionMode: isSelectionMode,
              selectedItems: selectedItems,
              currentIndex: _currentIndex,
              onTabTapped: _onTabTapped,
              onActiveTabReselected: _onActiveTabReselected,
              onSelectionDone: () =>
                  ref.read(mediaSelectionProvider.notifier).clear(),
              reduceMotionOverride: reduceMotionOverride,
              hapticEnabled: hapticEnabled,
            ),
          ),
        ],
      );
    }

    return PopScope(
      canPop: !isSelectionMode,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && isSelectionMode) {
          ref.read(mediaSelectionProvider.notifier).clear();
        }
      },
      child: Stack(
        children: [
          AnimatedSwitcher(
            duration: MotionUtils.getDuration(
              context,
              duration: MotionUtils.durationStandard,
              userOverride: reduceMotionOverride,
            ),
            switchInCurve: Curves.easeOutCubic,
            switchOutCurve: Curves.easeInCubic,
            child: mainContent,
          ),
          if (_showOpeningOverlay)
            Positioned.fill(
              child: MomentOpeningOverlay(
                onCompleted: () {
                  if (mounted) {
                    setState(() => _showOpeningOverlay = false);
                  }
                },
              ),
            ),
        ],
      ),
    );
  }
}

/// Owns a single persistent [AnimationController] for the floating dock so
/// scroll-driven show/hide transitions never rebuild [MainScaffold] or resize
/// the gallery viewport.
class _FloatingBottomDockHost extends StatefulWidget {
  const _FloatingBottomDockHost({
    required this.visibleNotifier,
    required this.forceVisible,
    required this.isSelectionMode,
    required this.selectedItems,
    required this.currentIndex,
    required this.onTabTapped,
    required this.onActiveTabReselected,
    required this.onSelectionDone,
    required this.reduceMotionOverride,
    required this.hapticEnabled,
  });

  final ValueNotifier<bool> visibleNotifier;
  final bool forceVisible;
  final bool isSelectionMode;
  final List<MediaItem> selectedItems;
  final int currentIndex;
  final ValueChanged<int> onTabTapped;
  final ValueChanged<int> onActiveTabReselected;
  final VoidCallback onSelectionDone;
  final bool? reduceMotionOverride;
  final bool hapticEnabled;

  @override
  State<_FloatingBottomDockHost> createState() =>
      _FloatingBottomDockHostState();
}

class _FloatingBottomDockHostState extends State<_FloatingBottomDockHost>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _curved;
  late final Animation<Offset> _slideAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      value: 1.0,
      duration: const Duration(milliseconds: 220),
      reverseDuration: const Duration(milliseconds: 200),
    );
    _curved = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeInCubic,
    );
    _slideAnimation = Tween<Offset>(
      begin: const Offset(0.0, 1.15),
      end: Offset.zero,
    ).animate(_curved);

    widget.visibleNotifier.addListener(_syncVisibility);
  }

  @override
  void didUpdateWidget(covariant _FloatingBottomDockHost oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.visibleNotifier != widget.visibleNotifier) {
      oldWidget.visibleNotifier.removeListener(_syncVisibility);
      widget.visibleNotifier.addListener(_syncVisibility);
    }
    _syncVisibility();
  }

  @override
  void dispose() {
    widget.visibleNotifier.removeListener(_syncVisibility);
    _controller.dispose();
    super.dispose();
  }

  void _syncVisibility() {
    final shouldShow = widget.forceVisible || widget.visibleNotifier.value;
    final reduceMotion = MotionUtils.isReduceMotionEnabled(
      context,
      widget.reduceMotionOverride,
    );

    if (reduceMotion) {
      _controller.value = shouldShow ? 1.0 : 0.0;
      return;
    }

    if (shouldShow) {
      if (_controller.status != AnimationStatus.forward &&
          _controller.status != AnimationStatus.completed) {
        _controller.forward();
      }
    } else {
      if (_controller.status != AnimationStatus.reverse &&
          _controller.status != AnimationStatus.dismissed) {
        _controller.reverse();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final isDismissed = _controller.isDismissed;
        return IgnorePointer(
          ignoring: isDismissed || (!widget.forceVisible && !widget.visibleNotifier.value),
          child: Visibility(
            visible: !isDismissed,
            maintainState: true,
            child: FadeTransition(
              opacity: _curved,
              child: SlideTransition(
                position: _slideAnimation,
                child: child,
              ),
            ),
          ),
        );
      },
      child: AnimatedSwitcher(
        duration: MotionUtils.getDuration(
          context,
          duration: MotionUtils.durationFast,
          userOverride: widget.reduceMotionOverride,
        ),
        child: widget.isSelectionMode
            ? SelectionActionBar(
                key: const ValueKey('selection_bar'),
                selectedItems: widget.selectedItems,
                onDone: widget.onSelectionDone,
              )
            : MomentBottomNavBar(
                key: const ValueKey('nav_bar'),
                currentIndex: widget.currentIndex,
                onTap: widget.onTabTapped,
                onActiveTabReselected: widget.onActiveTabReselected,
                reduceMotionOverride: widget.reduceMotionOverride,
                hapticEnabled: widget.hapticEnabled,
              ),
      ),
    );
  }
}

/// Preserves offstage tab state and scroll position while cross-fading and
/// gliding between active and leaving tabs (250ms, easeOutCubic).
class _AnimatedTabSlot extends StatefulWidget {
  const _AnimatedTabSlot({
    required this.isActive,
    required this.slideDirection,
    required this.reduceMotionOverride,
    required this.child,
  });

  final bool isActive;
  final double slideDirection;
  final bool? reduceMotionOverride;
  final Widget child;

  @override
  State<_AnimatedTabSlot> createState() => _AnimatedTabSlotState();
}

class _AnimatedTabSlotState extends State<_AnimatedTabSlot>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 250),
      reverseDuration: const Duration(milliseconds: 180),
      value: widget.isActive ? 1.0 : 0.0,
    );
    _fadeAnimation = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeInCubic,
    );
    _slideAnimation = _buildSlideTween(widget.slideDirection);
  }

  Animation<Offset> _buildSlideTween(double direction) {
    return Tween<Offset>(
      begin: Offset(0.06 * direction, 0.0),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _controller,
        curve: Curves.easeOutCubic,
        reverseCurve: Curves.easeInCubic,
      ),
    );
  }

  @override
  void didUpdateWidget(covariant _AnimatedTabSlot oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isActive == oldWidget.isActive) return;

    final reduceMotion = MotionUtils.isReduceMotionEnabled(
      context,
      widget.reduceMotionOverride,
    );
    if (reduceMotion) {
      _controller.value = widget.isActive ? 1.0 : 0.0;
      return;
    }

    if (widget.isActive) {
      _slideAnimation = _buildSlideTween(widget.slideDirection);
      _controller.forward(from: 0.0);
    } else {
      _slideAnimation = _buildSlideTween(-widget.slideDirection);
      _controller.reverse();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final hide = !widget.isActive && _controller.isDismissed;
        return Offstage(
          offstage: hide,
          child: IgnorePointer(
            ignoring: !widget.isActive,
            child: TickerMode(
              enabled: widget.isActive,
              child: FadeTransition(
                opacity: _fadeAnimation,
                child: SlideTransition(
                  position: _slideAnimation,
                  child: child,
                ),
              ),
            ),
          ),
        );
      },
      child: RepaintBoundary(child: widget.child),
    );
  }
}
