import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/theme/app_colors.dart';
import '../providers/shell_nav_controller.dart';
import '../screens/tutor_classroom.dart';
import '../screens/tutor_dashboard.dart';
import '../screens/tutor_earnings.dart';
import '../screens/tutor_profile_verification.dart';
import '../screens/tutor_students.dart';

class TutorShell extends StatefulWidget {
  const TutorShell({super.key});

  @override
  State<TutorShell> createState() => _TutorShellState();
}

class _TutorShellState extends State<TutorShell> {
  int _index = 0;
  static const List<Widget> _pages = <Widget>[
    TutorDashboardScreen(),
    TutorStudentsScreen(),
    TutorClassroomScreen(),
    TutorEarningsScreen(),
    TutorProfileVerificationScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    final int? pendingTab = context.watch<ShellNavController>().take();
    if (pendingTab != null) {
      _index = pendingTab.clamp(0, _pages.length - 1).toInt();
    }
    return Scaffold(
      backgroundColor: AppColors.page,
      body: IndexedStack(index: _index, children: _pages),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          color: AppColors.card,
          border: Border(top: BorderSide(color: AppColors.border)),
        ),
        child: BottomNavigationBar(
          currentIndex: _index,
          onTap: (int index) => setState(() => _index = index),
          type: BottomNavigationBarType.fixed,
          backgroundColor: AppColors.card,
          selectedItemColor: AppColors.forest,
          unselectedItemColor: AppColors.muted,
          selectedFontSize: 10,
          unselectedFontSize: 10,
          elevation: 0,
          items: const <BottomNavigationBarItem>[
            BottomNavigationBarItem(
              icon: Icon(Icons.dashboard_outlined),
              activeIcon: Icon(Icons.dashboard_rounded),
              label: 'Sessions',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.groups_outlined),
              activeIcon: Icon(Icons.groups_rounded),
              label: 'Students',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.menu_book_outlined),
              activeIcon: Icon(Icons.menu_book_rounded),
              label: 'Classroom',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.account_balance_wallet_outlined),
              activeIcon: Icon(Icons.account_balance_wallet_rounded),
              label: 'Earnings',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.person_outline),
              activeIcon: Icon(Icons.person_rounded),
              label: 'Profile',
            ),
          ],
        ),
      ),
    );
  }
}
