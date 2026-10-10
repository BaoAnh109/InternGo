import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../features/auth/auth_models.dart';
import 'theme.dart';

class InternGoNavigationBar extends StatelessWidget {
  const InternGoNavigationBar({
    required this.role,
    required this.selectedIndex,
    super.key,
  });

  final UserRole role;
  final int selectedIndex;

  static const _candidateDestinations = <_NavigationDestinationData>[
    _NavigationDestinationData(
      label: 'Khám phá',
      icon: Icons.search_outlined,
      selectedIcon: Icons.search,
      location: '/candidate',
    ),
    _NavigationDestinationData(
      label: 'Đã lưu',
      icon: Icons.bookmark_border,
      selectedIcon: Icons.bookmark,
      location: '/candidate/saved',
    ),
    _NavigationDestinationData(
      label: 'Ứng tuyển',
      icon: Icons.description_outlined,
      selectedIcon: Icons.description,
      location: '/candidate/applications',
    ),
    _NavigationDestinationData(
      label: 'Tin nhắn',
      icon: Icons.chat_bubble_outline,
      selectedIcon: Icons.chat_bubble,
      location: '/conversations',
    ),
    _NavigationDestinationData(
      label: 'Hồ sơ',
      icon: Icons.person_outline,
      selectedIcon: Icons.person,
      location: '/candidate/profile',
    ),
  ];

  static const _recruiterDestinations = <_NavigationDestinationData>[
    _NavigationDestinationData(
      label: 'Tổng quan',
      icon: Icons.space_dashboard_outlined,
      selectedIcon: Icons.space_dashboard,
      location: '/recruiter',
    ),
    _NavigationDestinationData(
      label: 'Việc làm',
      icon: Icons.work_outline,
      selectedIcon: Icons.work,
      location: '/recruiter/jobs',
    ),
    _NavigationDestinationData(
      label: 'Ứng viên',
      icon: Icons.people_outline,
      selectedIcon: Icons.people,
      location: '/recruiter/applications',
    ),
    _NavigationDestinationData(
      label: 'Tin nhắn',
      icon: Icons.chat_bubble_outline,
      selectedIcon: Icons.chat_bubble,
      location: '/conversations',
    ),
    _NavigationDestinationData(
      label: 'Công ty',
      icon: Icons.business_outlined,
      selectedIcon: Icons.business,
      location: '/recruiter/company',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final destinations = switch (role) {
      UserRole.candidate => _candidateDestinations,
      UserRole.recruiter => _recruiterDestinations,
      UserRole.admin => const <_NavigationDestinationData>[],
    };
    if (destinations.isEmpty) return const SizedBox.shrink();

    final safeIndex = selectedIndex.clamp(0, destinations.length - 1).toInt();
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: InternGoTheme.border)),
      ),
      child: NavigationBar(
        selectedIndex: safeIndex,
        onDestinationSelected: (index) =>
            context.go(destinations[index].location),
        destinations: [
          for (final destination in destinations)
            NavigationDestination(
              icon: Icon(destination.icon),
              selectedIcon: Icon(destination.selectedIcon),
              label: destination.label,
            ),
        ],
      ),
    );
  }
}

class _NavigationDestinationData {
  const _NavigationDestinationData({
    required this.label,
    required this.icon,
    required this.selectedIcon,
    required this.location,
  });

  final String label;
  final IconData icon;
  final IconData selectedIcon;
  final String location;
}
