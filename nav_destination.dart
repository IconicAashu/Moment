import 'package:flutter/widgets.dart';
import '../../core/theme/moment_icons.dart';

/// Primary destinations for MOMENT's 4-tab floating bottom navigation bar.
enum NavDestination {
  photos(
    label: 'Photos',
    icon: MomentIcons.photosOutline,
    activeIcon: MomentIcons.photos,
  ),
  albums(
    label: 'Albums',
    icon: MomentIcons.albumsOutline,
    activeIcon: MomentIcons.albums,
  ),
  explore(
    label: 'Explore',
    icon: MomentIcons.exploreOutline,
    activeIcon: MomentIcons.explore,
  ),
  settings(
    label: 'Settings',
    icon: MomentIcons.settingsOutline,
    activeIcon: MomentIcons.settings,
  );

  const NavDestination({
    required this.label,
    required this.icon,
    required this.activeIcon,
  });

  final String label;
  final IconData icon;
  final IconData activeIcon;
}
