import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'core/constants/app_colors.dart';
import 'core/constants/supabase_constants.dart';
import 'core/router/app_router.dart';

// Auth
import 'features/auth/data/datasources/auth_data_source.dart';
import 'features/auth/data/repositories/auth_repository_impl.dart';
import 'features/auth/domain/usecases/sign_in.dart';
import 'features/auth/domain/usecases/sign_up.dart';
import 'features/auth/domain/usecases/get_current_profile.dart';
import 'features/auth/domain/usecases/get_partner_profile.dart';
import 'features/auth/domain/usecases/save_profile.dart';
import 'features/auth/domain/usecases/sign_out.dart';
import 'features/auth/domain/usecases/unpair.dart';
import 'features/auth/presentation/providers/auth_provider.dart';

// Pairing
import 'features/pairing/data/datasources/pairing_data_source.dart';
import 'features/pairing/data/repositories/pairing_repository_impl.dart';
import 'features/pairing/domain/usecases/generate_pair_code.dart';
import 'features/pairing/domain/usecases/join_with_pair_code.dart';
import 'features/pairing/presentation/providers/pairing_provider.dart';

// Dashboard
import 'features/dashboard/data/datasources/salah_data_source.dart';
import 'features/dashboard/data/repositories/salah_repository_impl.dart';
import 'features/dashboard/domain/usecases/salah_usecases.dart';
import 'features/dashboard/presentation/providers/dashboard_provider.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Supabase.initialize(
    url: SupabaseConstants.supabaseUrl,
    anonKey: SupabaseConstants.supabaseAnonKey,
  );

  runApp(const SalahConnectApp());
}

class SalahConnectApp extends StatelessWidget {
  const SalahConnectApp({super.key});

  @override
  Widget build(BuildContext context) {
    final client = Supabase.instance.client;

    // Wire up dependencies
    final authRepo = AuthRepositoryImpl(
      remoteDataSource: AuthRemoteDataSource(client),
      localDataSource: AuthLocalDataSource(),
    );
    final authProvider = AuthProvider(
      signIn: SignIn(authRepo),
      signUp: SignUp(authRepo),
      getCurrentProfile: GetCurrentProfile(authRepo),
      getPartnerProfile: GetPartnerProfile(authRepo),
      saveProfile: SaveProfile(authRepo),
      signOut: SignOut(authRepo),
      unpair: Unpair(authRepo),
    );

    final pairingRepo = PairingRepositoryImpl(PairingDataSource(client));
    final salahRepo = SalahRepositoryImpl(SalahDataSource(client));

    return MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: authProvider),
        ChangeNotifierProvider(
          create: (_) => PairingProvider(
            generatePairCode: GeneratePairCode(pairingRepo),
            joinWithPairCode: JoinWithPairCode(pairingRepo),
          ),
        ),
        ChangeNotifierProvider(
          create: (_) => DashboardProvider(
            watchLogsForDate: WatchLogsForDate(salahRepo),
            logWaqt: LogWaqt(salahRepo),
            verifyWaqt: VerifyWaqt(salahRepo),
            deleteWaqt: DeleteWaqt(salahRepo),
          ),
        ),
      ],
      child: _AppRoot(authProvider: authProvider),
    );
  }
}

/// Separated into its own widget so checkSession() is called once
/// after providers are in the tree.
class _AppRoot extends StatefulWidget {
  final AuthProvider authProvider;
  const _AppRoot({required this.authProvider});

  @override
  State<_AppRoot> createState() => _AppRootState();
}

class _AppRootState extends State<_AppRoot> {
  @override
  void initState() {
    super.initState();
    // FIX #1: Restore session on startup before router evaluates
    widget.authProvider.checkSession();
  }

  @override
  Widget build(BuildContext context) {
    final router = AppRouter.router(widget.authProvider);
    return MaterialApp.router(
      title: 'SalahConnect',
      debugShowCheckedModeBanner: false,
      routerConfig: router,
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: AppColors.background,
        colorScheme: const ColorScheme.dark(
          surface: AppColors.surface,
          primary: AppColors.primary,
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: AppColors.background,
          elevation: 0,
        ),
        fontFamily: 'sans-serif',
      ),
    );
  }
}

