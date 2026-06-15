import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../core/theme.dart';
import '../data/api_service.dart';

class HistoryPage extends ConsumerStatefulWidget {
  const HistoryPage({super.key});

  @override
  ConsumerState<HistoryPage> createState() => _HistoryPageState();
}

class _HistoryPageState extends ConsumerState<HistoryPage> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  bool _isLoadingHistory = true;
  bool _isLoadingAnalytics = true;
  List<dynamic> _historyList = [];
  Map<String, dynamic> _analyticsData = {};
  String? _error;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _loadAllData();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadAllData() async {
    setState(() {
      _isLoadingHistory = true;
      _isLoadingAnalytics = true;
      _error = null;
    });

    final apiService = ref.read(apiServiceProvider);

    try {
      final history = await apiService.getHistory();
      if (mounted) {
        setState(() {
          _historyList = history;
          _isLoadingHistory = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = 'Failed to load history: ${e.toString()}';
          _isLoadingHistory = false;
        });
      }
    }

    try {
      final analytics = await apiService.getAnalytics();
      if (mounted) {
        setState(() {
          _analyticsData = analytics;
          _isLoadingAnalytics = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoadingAnalytics = false;
        });
      }
    }
  }

  Future<void> _deleteItem(int id) async {
    final apiService = ref.read(apiServiceProvider);
    try {
      await apiService.deleteHistory(id);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Record deleted successfully'), backgroundColor: Colors.green),
      );
      _loadAllData();
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Delete failed: $e'), backgroundColor: Colors.red),
      );
    }
  }

  String _fmtPrice(dynamic val) {
    if (val == null) return 'N/A';
    final n = (val is int) ? val.toDouble() : (val as double);
    if (n >= 100000) {
      return '₹${(n / 100000).toStringAsFixed(2)} Lakhs';
    }
    return '₹${n.toStringAsFixed(0)}';
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final isDesktop = size.width > 800;

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => context.go('/landing'),
        ),
        title: const Text('Database History & Analytics'),
        centerTitle: true,
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: AppTheme.primary,
          labelColor: AppTheme.primary,
          unselectedLabelColor: AppTheme.textSecondary,
          tabs: const [
            Tab(icon: Icon(Icons.history_rounded), text: 'Prediction History'),
            Tab(icon: Icon(Icons.bar_chart_rounded), text: 'Market Analytics'),
          ],
        ),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1000),
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: TabBarView(
              controller: _tabController,
              children: [
                _buildHistoryTab(isDesktop),
                _buildAnalyticsTab(isDesktop),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ─── History Tab ───────────────────────────────────────────────
  Widget _buildHistoryTab(bool isDesktop) {
    if (_isLoadingHistory) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_error != null) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.error_outline_rounded, size: 64, color: Colors.redAccent),
            const SizedBox(height: 16),
            Text(_error!, style: const TextStyle(color: Colors.redAccent, fontSize: 16)),
            const SizedBox(height: 16),
            ElevatedButton(onPressed: _loadAllData, child: const Text('Try Again')),
          ],
        ),
      );
    }

    if (_historyList.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.inventory_2_outlined, size: 80, color: AppTheme.textSecondary.withOpacity(0.3)),
            const SizedBox(height: 16),
            const Text(
              'No predictions saved in database yet.',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
            ),
            const SizedBox(height: 8),
            Text(
              'Predict a car valuation to see records stored in your SQLite database.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppTheme.textSecondary, fontSize: 14),
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: () => context.push('/predict'),
              child: const Text('Create Prediction'),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      itemCount: _historyList.length,
      itemBuilder: (context, index) {
        final item = _historyList[index];
        final id = item['id'] as int;
        final brand = item['brand'] as String;
        final model = item['model'] as String;
        final year = item['year'] as int;
        final fuel = item['fuel_type'] as String;
        final trans = item['transmission'] as String;
        final mileage = item['mileage'] as double;
        final price = item['predicted_price'] as double;
        final date = item['created_at'] != null ? item['created_at'].toString().split('T')[0] : 'N/A';

        return Card(
          margin: const EdgeInsets.only(bottom: 16),
          elevation: 0.5,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(color: AppTheme.cardBorder),
          ),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppTheme.primary.withOpacity(0.08),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(Icons.directions_car_filled_rounded, color: AppTheme.primary, size: 28),
                ),
                const SizedBox(width: 20),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${brand.toUpperCase()} - $model',
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                      ),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 12,
                        runSpacing: 4,
                        children: [
                          _badgeText('Year: $year'),
                          _badgeText(fuel),
                          _badgeText(trans),
                          _badgeText('${mileage.toStringAsFixed(0)} km'),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Saved: $date',
                        style: TextStyle(color: AppTheme.textSecondary, fontSize: 11),
                      ),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      _fmtPrice(price),
                      style: const TextStyle(
                        color: AppTheme.primary,
                        fontWeight: FontWeight.bold,
                        fontSize: 18,
                      ),
                    ),
                    const SizedBox(height: 8),
                    IconButton(
                      icon: const Icon(Icons.delete_outline_rounded, color: Colors.redAccent, size: 20),
                      onPressed: () => _showDeleteConfirm(id),
                      tooltip: 'Delete prediction',
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _badgeText(String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: const Color(0xFFF1F5F9),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        text,
        style: const TextStyle(color: Color(0xFF475569), fontSize: 12, fontWeight: FontWeight.w500),
      ),
    );
  }

  void _showDeleteConfirm(int id) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Prediction?'),
        content: const Text('Are you sure you want to permanently delete this database record?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              _deleteItem(id);
            },
            child: const Text('Delete', style: TextStyle(color: Colors.redAccent)),
          ),
        ],
      ),
    );
  }

  // ─── Analytics Tab ─────────────────────────────────────────────
  Widget _buildAnalyticsTab(bool isDesktop) {
    if (_isLoadingAnalytics) {
      return const Center(child: CircularProgressIndicator());
    }

    final total = _analyticsData['total_predictions'] ?? 0;
    final avgPrice = _analyticsData['average_price'] ?? 0.0;
    final popular = _analyticsData['most_predicted_brand'] ?? 'N/A';
    final recent = _analyticsData['recent_trend'] as List<dynamic>? ?? [];

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 8),
          const Text(
            'SQLite Database Dashboard',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 22, color: AppTheme.primary),
          ),
          const SizedBox(height: 4),
          Text(
            'Real-time aggregation stats based on predictions saved in SQLite.',
            style: TextStyle(color: AppTheme.textSecondary, fontSize: 14),
          ),
          const SizedBox(height: 24),

          // Cards Row
          GridView.count(
            crossAxisCount: isDesktop ? 3 : 1,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 16,
            crossAxisSpacing: 16,
            childAspectRatio: isDesktop ? 1.8 : 2.5,
            children: [
              _buildAnalyticsCard(
                icon: Icons.numbers_rounded,
                title: 'Total Valuations',
                value: '$total',
                color: Colors.blue,
              ),
              _buildAnalyticsCard(
                icon: Icons.monetization_on_rounded,
                title: 'Average Estimate',
                value: _fmtPrice(avgPrice),
                color: Colors.green,
              ),
              _buildAnalyticsCard(
                icon: Icons.star_rounded,
                title: 'Most Popular Brand',
                value: popular.toString().toUpperCase(),
                color: Colors.orange,
              ),
            ],
          ),

          const SizedBox(height: 32),
          const Text(
            'Recent Database Entries',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
          ),
          const SizedBox(height: 12),

          if (recent.isEmpty)
            Container(
              padding: const EdgeInsets.all(24),
              width: double.infinity,
              decoration: BoxDecoration(
                color: AppTheme.surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppTheme.cardBorder),
              ),
              child: const Center(
                child: Text('No recent entries found.'),
              ),
            )
          else
            Container(
              decoration: BoxDecoration(
                color: AppTheme.surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppTheme.cardBorder),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: DataTable(
                  horizontalMargin: 20,
                  columns: const [
                    DataColumn(label: Text('Vehicle')),
                    DataColumn(label: Text('Model')),
                    DataColumn(label: Text('Valuation Price')),
                  ],
                  rows: recent.map((r) {
                    final brand = r['brand'] as String;
                    final model = r['model'] as String;
                    final price = r['price'] as double;
                    return DataRow(
                      cells: [
                        DataCell(Text(brand.toUpperCase(), style: const TextStyle(fontWeight: FontWeight.w600))),
                        DataCell(Text(model)),
                        DataCell(Text(_fmtPrice(price), style: const TextStyle(color: AppTheme.primary, fontWeight: FontWeight.bold))),
                      ],
                    );
                  }).toList(),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildAnalyticsCard({
    required IconData icon,
    required String title,
    required String value,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.cardBorder),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: color.withOpacity(0.08),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: color, size: 24),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  title,
                  style: TextStyle(color: AppTheme.textSecondary, fontSize: 13),
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                Text(
                  value,
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
