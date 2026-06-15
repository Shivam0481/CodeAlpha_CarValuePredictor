import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../core/theme.dart';

class LandingPage extends StatelessWidget {
  const LandingPage({super.key});

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final isDesktop = size.width > 800;

    return Scaffold(
      body: SingleChildScrollView(
        child: Column(
          children: [
            // Hero Section
            Container(
              width: double.infinity,
              padding: EdgeInsets.symmetric(
                horizontal: isDesktop ? 80 : 24,
                vertical: isDesktop ? 100 : 60,
              ),
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Color(0xFFEFF6FF),
                    Color(0xFFF8FAFC),
                  ],
                ),
              ),
              child: Column(
                children: [
                  // Badge
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    decoration: BoxDecoration(
                      color: AppTheme.primary.withOpacity(0.08),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: AppTheme.primary.withOpacity(0.2)),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.auto_awesome, color: AppTheme.primary, size: 16),
                        SizedBox(width: 8),
                        Text(
                          'AI-Powered Valuation',
                          style: TextStyle(color: AppTheme.primary, fontWeight: FontWeight.w600, fontSize: 13),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 32),
                  // Headline
                  Text(
                    'Know Your Car\'s\nTrue Market Value',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.displayLarge?.copyWith(
                      fontSize: isDesktop ? 56 : 36,
                      height: 1.15,
                    ),
                  ),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: isDesktop ? 560 : double.infinity,
                    child: Text(
                      'Get accurate, ML-powered price predictions for any vehicle. Trained on real market data for reliable results.',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                        color: AppTheme.textSecondary,
                        fontSize: 17,
                        height: 1.6,
                      ),
                    ),
                  ),
                  const SizedBox(height: 40),
                  Wrap(
                    spacing: 16,
                    runSpacing: 12,
                    alignment: WrapAlignment.center,
                    children: [
                      ElevatedButton.icon(
                        onPressed: () => context.push('/predict'),
                        icon: const Icon(Icons.analytics_outlined, size: 20),
                        label: const Text('Start Prediction'),
                        style: ElevatedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(horizontal: 36, vertical: 20),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
                          elevation: 2,
                          shadowColor: AppTheme.primary.withOpacity(0.3),
                        ),
                      ),
                      OutlinedButton.icon(
                        onPressed: () => context.push('/vision'),
                        icon: const Icon(Icons.camera_alt_rounded, size: 20),
                        label: const Text('AI Vision (YOLOv8)'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppTheme.primary,
                          padding: const EdgeInsets.symmetric(horizontal: 36, vertical: 20),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
                          side: BorderSide(color: AppTheme.primary.withOpacity(0.5)),
                        ),
                      ),
                      OutlinedButton.icon(
                        onPressed: () => context.push('/history'),
                        icon: const Icon(Icons.storage_rounded, size: 20),
                        label: const Text('Database History'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: const Color(0xFF334155),
                          padding: const EdgeInsets.symmetric(horizontal: 36, vertical: 20),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
                          side: const BorderSide(color: Color(0xFFCBD5E1)),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            // Stats Row
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 24),
              color: AppTheme.surface,
              child: Wrap(
                alignment: WrapAlignment.center,
                spacing: isDesktop ? 80 : 32,
                runSpacing: 24,
                children: [
                  _buildStat(context, '92%', 'Model Accuracy'),
                  _buildStat(context, '98+', 'Vehicle Models'),
                  _buildStat(context, '<1s', 'Prediction Speed'),
                  _buildStat(context, '300+', 'Training Samples'),
                ],
              ),
            ),

            // Features Section
            Container(
              width: double.infinity,
              padding: EdgeInsets.symmetric(
                vertical: 80,
                horizontal: isDesktop ? 80 : 24,
              ),
              child: Column(
                children: [
                  Text(
                    'Why AutoValue AI?',
                    style: Theme.of(context).textTheme.displayMedium?.copyWith(fontSize: 32),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Built with modern ML to deliver accurate, fast valuations.',
                    style: TextStyle(color: AppTheme.textSecondary, fontSize: 16),
                  ),
                  const SizedBox(height: 48),
                  Wrap(
                    spacing: 24,
                    runSpacing: 24,
                    alignment: WrapAlignment.center,
                    children: [
                      _buildFeatureCard(
                        context,
                        icon: Icons.speed_rounded,
                        title: 'Instant Results',
                        description: 'Predictions in milliseconds, powered by an optimized Random Forest model.',
                        color: AppTheme.primary,
                      ),
                      _buildFeatureCard(
                        context,
                        icon: Icons.trending_up_rounded,
                        title: 'Market Accuracy',
                        description: 'Trained on comprehensive Indian market data reflecting real-world pricing trends.',
                        color: const Color(0xFF059669),
                      ),
                      _buildFeatureCard(
                        context,
                        icon: Icons.dashboard_rounded,
                        title: 'Visual Insights',
                        description: 'Price ranges, confidence scores, and depreciation analysis at a glance.',
                        color: const Color(0xFFD97706),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            // Footer
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 32),
              color: const Color(0xFFF1F5F9),
              child: Center(
                child: Text(
                  '© 2026 AutoValue AI — Built with Flutter & FastAPI',
                  style: TextStyle(color: AppTheme.textSecondary, fontSize: 13),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStat(BuildContext context, String value, String label) {
    return Column(
      children: [
        Text(value, style: Theme.of(context).textTheme.displayMedium?.copyWith(
          fontSize: 32, color: AppTheme.primary,
        )),
        const SizedBox(height: 4),
        Text(label, style: TextStyle(color: AppTheme.textSecondary, fontSize: 14)),
      ],
    );
  }

  Widget _buildFeatureCard(BuildContext context, {
    required IconData icon,
    required String title,
    required String description,
    required Color color,
  }) {
    return Container(
      width: 300,
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppTheme.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: color.withOpacity(0.08),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(icon, size: 28, color: color),
          ),
          const SizedBox(height: 20),
          Text(title, style: Theme.of(context).textTheme.titleLarge?.copyWith(fontSize: 18)),
          const SizedBox(height: 10),
          Text(description, style: TextStyle(color: AppTheme.textSecondary, height: 1.5, fontSize: 14)),
        ],
      ),
    );
  }
}
