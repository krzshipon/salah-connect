import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:salah_connect/features/auth/presentation/pages/login_page.dart';
import 'package:salah_connect/features/auth/presentation/pages/profile_setup_page.dart';
import 'package:salah_connect/features/auth/presentation/providers/auth_provider.dart';
import 'package:salah_connect/features/pairing/presentation/pages/pairing_page.dart';
import 'package:salah_connect/features/dashboard/presentation/pages/dashboard_page.dart';
import 'package:salah_connect/features/reports/presentation/pages/reports_page.dart';

class AppRouter {
  static GoRouter router(AuthProvider authProvider) {
    return GoRouter(
      refreshListenable: authProvider,
      redirect: (context, state) {
        final status = authProvider.status;
        final path = state.uri.path;
        debugPrint('[ROUTER] redirect ─ path="$path" status=$status profile=${authProvider.profile?.id} pairId=${authProvider.profile?.pairId} displayName="${authProvider.profile?.displayName}"');

        // Still loading — no redirect
        if (status == AuthStatus.initial || status == AuthStatus.loading) {
          debugPrint('[ROUTER] → loading, no redirect');
          return null;
        }

        // Not authenticated → login
        if (status == AuthStatus.unauthenticated) {
          if (path != '/login') {
            debugPrint('[ROUTER] → unauthenticated, redirecting to /login');
            return '/login';
          }
          debugPrint('[ROUTER] → unauthenticated, already on /login');
          return null;
        }

        final profile = authProvider.profile;

        // Error state with no profile means sign-in failed (e.g. RLS error
        // fetching profile row) — keep user on login so they see the error.
        if (status == AuthStatus.error && profile == null) {
          if (path != '/login') {
            debugPrint('[ROUTER] → error+no profile, redirecting to /login');
            return '/login';
          }
          debugPrint('[ROUTER] → error+no profile, already on /login');
          return null;
        }

        // Priority 1: profile name not set yet → must go to /setup first
        if (profile != null && profile.displayName.isEmpty) {
          debugPrint('[ROUTER] → displayName empty, redirecting to /setup');
          return path == '/setup' ? null : '/setup';
        }

        // Priority 2: name is set but not paired yet → go to /pair
        if (profile != null && !profile.isPaired) {
          debugPrint('[ROUTER] → not paired, redirecting to /pair');
          return path == '/pair' ? null : '/pair';
        }

        // Priority 3: fully set-up user — must have a profile, and be on
        // login, pair, or root before pushing to /home
        if (profile != null && (path == '/login' || path == '/pair' || path == '/')) {
          debugPrint('[ROUTER] → fully setup, redirecting to /home');
          return '/home';
        }

        debugPrint('[ROUTER] → no redirect needed');
        return null;
      },
      routes: [
        GoRoute(
          path: '/login',
          builder: (_, s) => const LoginPage(),
        ),
        GoRoute(
          path: '/setup',
          builder: (context, _) => ProfileSetupPage(
            profile: context.read<AuthProvider>().profile!,
          ),
        ),
        GoRoute(
          path: '/pair',
          builder: (_, s) => const PairingPage(),
        ),
        GoRoute(
          path: '/home',
          builder: (_, s) => const _HomeShell(),
        ),
      ],
      initialLocation: '/login',
    );
  }
}

class _HomeShell extends StatefulWidget {
  const _HomeShell();

  @override
  State<_HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<_HomeShell> {
  int _currentIndex = 0;

  final List<Widget> _pages = const [DashboardPage(), ReportsPage()];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // IndexedStack keeps all pages alive so DashboardPage state
      // (stream, optimistic logs) persists across tab switches.
      body: IndexedStack(
        index: _currentIndex,
        children: _pages,
      ),
      bottomNavigationBar: _AppBottomNav(
        currentIndex: _currentIndex,
        onTap: (i) => setState(() => _currentIndex = i),
      ),
    );
  }
}

class _AppBottomNav extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onTap;
  const _AppBottomNav({required this.currentIndex, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return BottomNavigationBar(
      currentIndex: currentIndex,
      onTap: onTap,
      backgroundColor: const Color(0xFF162032),
      selectedItemColor: const Color(0xFF1E8CFF),
      unselectedItemColor: const Color(0xFF7A8FA6),
      elevation: 0,
      items: const [
        BottomNavigationBarItem(
          icon: Icon(Icons.mosque_rounded),
          label: 'Dashboard',
        ),
        BottomNavigationBarItem(
          icon: Icon(Icons.bar_chart_rounded),
          label: 'Reports',
        ),
      ],
    );
  }
}
