import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../controllers/attendance_controller.dart';
import '../core/theme/app_theme.dart';
import 'attendance/attendance_view.dart';
import 'dashboard/dashboard_view.dart';
import 'leave/leave_view.dart';
import 'settings/settings_view.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _selectedIndex = 0;

  static const _pages = <Widget>[
    DashboardView(),
    AttendanceView(),
    LeaveView(),
    SettingsView(),
  ];

  static const _titles = <String>[
    'REBS HRMS',
    'Attendance & Sync',
    'Leave',
    'Reviewer Lab & Settings',
  ];

  static const _navItems = <({IconData icon, IconData activeIcon, String label})>[
    (
      icon: Icons.dashboard_outlined,
      activeIcon: Icons.dashboard_rounded,
      label: 'Home',
    ),
    (
      icon: Icons.fact_check_outlined,
      activeIcon: Icons.fact_check_rounded,
      label: 'Attendance',
    ),
    (
      icon: Icons.event_note_outlined,
      activeIcon: Icons.event_note_rounded,
      label: 'Leave',
    ),
    (
      icon: Icons.tune_outlined,
      activeIcon: Icons.tune_rounded,
      label: 'Lab',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final pending = context.select<AttendanceController, int>(
      (c) => c.pendingCount,
    );
    final isWide = MediaQuery.sizeOf(context).width >= 720;
    final body = IndexedStack(index: _selectedIndex, children: _pages);

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 16,
        title: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: Image.asset(
                'assets/images/rebs_logo.png',
                width: 26,
                height: 26,
                fit: BoxFit.contain,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                _titles[_selectedIndex],
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
      body: isWide
          ? Row(
              children: [
                NavigationRail(
                  selectedIndex: _selectedIndex,
                  labelType: NavigationRailLabelType.all,
                  onDestinationSelected: (index) =>
                      setState(() => _selectedIndex = index),
                  destinations: [
                    for (var i = 0; i < _navItems.length; i++)
                      NavigationRailDestination(
                        icon: Badge(
                          isLabelVisible: i == 1 && pending > 0,
                          label: Text('$pending'),
                          child: Icon(_navItems[i].icon),
                        ),
                        selectedIcon: Badge(
                          isLabelVisible: i == 1 && pending > 0,
                          label: Text('$pending'),
                          child: Icon(_navItems[i].activeIcon),
                        ),
                        label: Text(_navItems[i].label),
                      ),
                  ],
                ),
                const VerticalDivider(width: 1),
                Expanded(child: body),
              ],
            )
          : body,
      bottomNavigationBar: isWide
          ? null
          : _ModernFloatingNavBar(
              selectedIndex: _selectedIndex,
              pendingCount: pending,
              items: _navItems,
              onSelected: (index) => setState(() => _selectedIndex = index),
            ),
    );
  }
}

class _ModernFloatingNavBar extends StatelessWidget {
  const _ModernFloatingNavBar({
    required this.selectedIndex,
    required this.pendingCount,
    required this.items,
    required this.onSelected,
  });

  final int selectedIndex;
  final int pendingCount;
  final List<({IconData icon, IconData activeIcon, String label})> items;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Container(
        margin: const EdgeInsets.fromLTRB(14, 4, 14, 12),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: AppTheme.cardBorder),
          boxShadow: [
            BoxShadow(
              color: AppTheme.inkPrimary.withValues(alpha: 0.06),
              blurRadius: 18,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            for (var i = 0; i < items.length; i++)
              Expanded(
                child: _NavBarItem(
                  icon: items[i].icon,
                  activeIcon: items[i].activeIcon,
                  label: items[i].label,
                  selected: i == selectedIndex,
                  badgeCount: i == 1 ? pendingCount : 0,
                  onTap: () => onSelected(i),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _NavBarItem extends StatelessWidget {
  const _NavBarItem({
    required this.icon,
    required this.activeIcon,
    required this.label,
    required this.selected,
    required this.badgeCount,
    required this.onTap,
  });

  final IconData icon;
  final IconData activeIcon;
  final String label;
  final bool selected;
  final int badgeCount;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = selected ? AppTheme.primaryAction : AppTheme.inkMuted;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? AppTheme.primarySoft : Colors.transparent,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Badge(
              isLabelVisible: badgeCount > 0,
              label: Text('$badgeCount'),
              child: Icon(
                selected ? activeIcon : icon,
                size: 20,
                color: color,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: color,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
