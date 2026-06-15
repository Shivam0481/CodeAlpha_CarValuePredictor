import 'package:go_router/go_router.dart';
import '../presentation/splash_screen.dart';
import '../presentation/landing_page.dart';
import '../presentation/prediction_page.dart';
import '../presentation/vision_page.dart';
import '../presentation/history_page.dart';

final goRouter = GoRouter(
  initialLocation: '/',
  routes: [
    GoRoute(
      path: '/',
      builder: (context, state) => const SplashScreen(),
    ),
    GoRoute(
      path: '/landing',
      builder: (context, state) => const LandingPage(),
    ),
    GoRoute(
      path: '/predict',
      builder: (context, state) => const PredictionPage(),
    ),
    GoRoute(
      path: '/vision',
      builder: (context, state) => const VisionPage(),
    ),
    GoRoute(
      path: '/history',
      builder: (context, state) => const HistoryPage(),
    ),
  ],
);
