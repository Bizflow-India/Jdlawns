import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import 'app_state.dart';
import 'core/theme/app_theme.dart';
import 'firebase_options.dart';
import 'screens/add_booking_screen.dart';
import 'screens/bookings_screen.dart';
import 'screens/dashboard_screen.dart';
import 'screens/enquiries_screen.dart';
import 'screens/expenses_screen.dart';
import 'screens/reports_screen.dart';
import 'screens/settings_screen.dart';
import 'widgets/badges.dart';
import 'widgets/expense_form_dialog.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  String? firebaseInitError;
  AppState? appState;

  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );

    try {
      FirebaseFirestore.instance.settings = const Settings(
        persistenceEnabled: true,
      );
    } catch (_) {
      // IndexedDB persistence may be unavailable in private browser tabs.
    }

    final state = AppState.firebase();
    unawaited(state.refresh());
    appState = state;
  } catch (e) {
    firebaseInitError = e.toString();
  }

  runApp(
    LawnBookingApp(
      appState: appState,
      firebaseInitError: firebaseInitError,
    ),
  );
}

/// Root Material 3 application widget for the JD Lawns Management System.
///
/// Opens directly to the Dashboard without a login wall and constrains wide
/// desktop/browser viewports into a crisp mobile app frame (`maxWidth: 430`).
class LawnBookingApp extends StatefulWidget {
  const LawnBookingApp({
    super.key,
    this.appState,
    this.firebaseInitError,
  });

  /// Optional injected state for deterministic widget testing.
  final AppState? appState;

  /// Initialization diagnostic if Firebase failed to initialize on startup.
  final String? firebaseInitError;

  @override
  State<LawnBookingApp> createState() => _LawnBookingAppState();
}

class _LawnBookingAppState extends State<LawnBookingApp> {
  late final AppState _state;
  late final bool _ownsState;

  @override
  void initState() {
    super.initState();
    _ownsState = widget.appState == null;
    _state = widget.appState ?? AppState();
  }

  @override
  void dispose() {
    if (_ownsState) {
      _state.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AppScope(
      state: _state,
      child: Builder(
        builder: (context) {
          final state = AppScope.of(context);
          return MaterialApp(
            debugShowCheckedModeBanner: false,
            title: state.lawnDisplayName,
            theme: AppTheme.buildLightTheme(),
            builder: (context, child) {
              if (child == null) return const SizedBox.shrink();
              return LayoutBuilder(
                builder: (context, constraints) {
                  // On actual phones (<= 480px), render full edge-to-edge.
                  if (constraints.maxWidth <= 480) {
                    return child;
                  }
                  // On wide web/desktop windows, center inside a clean mobile app view.
                  return ColoredBox(
                    color: const Color(0xFFE9EEF0),
                    child: Center(
                      child: Container(
                        width: 430,
                        height: constraints.maxHeight,
                        decoration: BoxDecoration(
                          color: const Color(0xFFF4F7F5),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withAlpha(24),
                              blurRadius: 28,
                              offset: const Offset(0, 8),
                            ),
                          ],
                          border: Border.symmetric(
                            vertical: BorderSide(
                              color: Colors.grey.shade300,
                            ),
                          ),
                        ),
                        child: ClipRect(child: child),
                      ),
                    ),
                  );
                },
              );
            },
            home: widget.firebaseInitError != null
                ? _FirebaseErrorScreen(error: widget.firebaseInitError!)
                : const HomeShell(),
          );
        },
      ),
    );
  }
}

class _FirebaseErrorScreen extends StatelessWidget {
  const _FirebaseErrorScreen({required this.error});

  final String error;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.cloud_off_rounded,
                    size: 42,
                    color: Theme.of(context).colorScheme.error,
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Firebase Initialization Error',
                    style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    error,
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 12.5, color: Colors.grey.shade700),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Mobile-first application shell with top greeting header, language pill,
/// notched bottom navigation bar, and centered quick-add `+` button.
class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _selectedIndex = 0;

  void _openQuickAddSheet(BuildContext context) {
    final state = AppScope.read(context);
    final strings = state.strings;
    final theme = Theme.of(context);

    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetCtx) {
        return SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  strings.quickAddTitle,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 8),
                Card(
                  margin: EdgeInsets.zero,
                  child: ListTile(
                    dense: true,
                    leading: CircleAvatar(
                      backgroundColor: theme.colorScheme.primaryContainer,
                      child: Icon(
                        Icons.event_available_rounded,
                        color: theme.colorScheme.primary,
                      ),
                    ),
                    title: Text(
                      strings.newBookingButton.replaceFirst('+ ', ''),
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    subtitle: Text(
                      strings.newBookingSub,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () {
                      Navigator.of(sheetCtx).pop();
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => AddBookingScreen(
                            initialDate: state.selectedDate,
                          ),
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 6),
                Card(
                  margin: EdgeInsets.zero,
                  child: ListTile(
                    dense: true,
                    leading: const CircleAvatar(
                      backgroundColor: Color(0xFFFEE2E2),
                      child: Icon(
                        Icons.receipt_long_rounded,
                        color: Color(0xFFB91C1C),
                      ),
                    ),
                    title: Text(
                      strings.addExpenseTitle,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    subtitle: Text(
                      strings.newExpenseSub,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () {
                      Navigator.of(sheetCtx).pop();
                      showExpenseFormDialog(
                        context,
                        initialDate: state.selectedDate,
                      );
                    },
                  ),
                ),
                const SizedBox(height: 6),
                Card(
                  margin: EdgeInsets.zero,
                  child: ListTile(
                    dense: true,
                    leading: const CircleAvatar(
                      backgroundColor: Color(0xFFE0F2FE),
                      child: Icon(
                        Icons.contact_phone_rounded,
                        color: Color(0xFF0369A1),
                      ),
                    ),
                    title: Text(
                      strings.qaEnquiryTitle,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    subtitle: Text(
                      strings.newEnquirySub,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () {
                      Navigator.of(sheetCtx).pop();
                      EnquiriesScreen.showFormDialog(context);
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final strings = state.strings;
    final theme = Theme.of(context);

    final pages = [
      DashboardScreen(
        onNavigateToTab: (idx) => setState(() => _selectedIndex = idx),
      ),
      const BookingsScreen(),
      const ExpensesScreen(),
      const ReportsScreen(),
    ];

    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 68,
        backgroundColor: const Color(0xFFF4F7F5),
        titleSpacing: 14,
        title: Row(
          children: [
            Container(
              width: 48,
              height: 40,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.grey.shade200),
              ),
              padding: const EdgeInsets.all(2),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: Image.asset(
                  'assets/images/jd_logo.png',
                  fit: BoxFit.contain,
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    strings.greeting,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: Colors.grey.shade600,
                      fontWeight: FontWeight.w600,
                      fontSize: 11.5,
                    ),
                  ),
                  Text(
                    state.lawnDisplayName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                      fontSize: 16.5,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          const LanguageToggleButton(),
          Padding(
            padding: const EdgeInsets.only(right: 10),
            child: Tooltip(
              message: strings.settingsTooltip,
              child: InkWell(
                key: const ValueKey('settings_button'),
                borderRadius: BorderRadius.circular(14),
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const SettingsScreen(),
                    ),
                  );
                },
                child: Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: Colors.grey.shade200),
                  ),
                  child: Icon(
                    Icons.settings_outlined,
                    size: 21,
                    color: Colors.grey.shade800,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
      body: IndexedStack(
        index: _selectedIndex,
        children: pages,
      ),
      floatingActionButton: FloatingActionButton(
        key: const ValueKey('center_add_fab'),
        heroTag: 'shell_center_fab',
        shape: const CircleBorder(),
        elevation: 4,
        backgroundColor: theme.colorScheme.primary,
        foregroundColor: Colors.white,
        onPressed: () => _openQuickAddSheet(context),
        child: const Icon(Icons.add_rounded, size: 30),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
      bottomNavigationBar: BottomAppBar(
        height: 68,
        padding: const EdgeInsets.symmetric(horizontal: 6),
        color: Colors.white,
        surfaceTintColor: Colors.white,
        elevation: 8,
        shadowColor: Colors.black26,
        shape: const CircularNotchedRectangle(),
        notchMargin: 8,
        child: Row(
          children: [
            _BottomNavItem(
              label: strings.navDashboard,
              icon: Icons.home_outlined,
              selectedIcon: Icons.home_rounded,
              isSelected: _selectedIndex == 0,
              onTap: () => setState(() => _selectedIndex = 0),
            ),
            _BottomNavItem(
              label: strings.navBookings,
              icon: Icons.event_note_outlined,
              selectedIcon: Icons.event_note_rounded,
              isSelected: _selectedIndex == 1,
              onTap: () => setState(() => _selectedIndex = 1),
            ),
            const SizedBox(width: 56),
            _BottomNavItem(
              label: strings.navExpenses,
              icon: Icons.receipt_long_outlined,
              selectedIcon: Icons.receipt_long_rounded,
              isSelected: _selectedIndex == 2,
              onTap: () => setState(() => _selectedIndex = 2),
            ),
            _BottomNavItem(
              label: strings.navReports,
              icon: Icons.bar_chart_outlined,
              selectedIcon: Icons.bar_chart_rounded,
              isSelected: _selectedIndex == 3,
              onTap: () => setState(() => _selectedIndex = 3),
            ),
          ],
        ),
      ),
    );
  }
}

class _BottomNavItem extends StatelessWidget {
  const _BottomNavItem({
    required this.label,
    required this.icon,
    required this.selectedIcon,
    required this.isSelected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final IconData selectedIcon;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = isSelected
        ? Theme.of(context).colorScheme.primary
        : Colors.grey.shade600;

    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 2),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                isSelected ? selectedIcon : icon,
                size: 22,
                color: color,
              ),
              const SizedBox(height: 2),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  label,
                  maxLines: 1,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                    color: color,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
