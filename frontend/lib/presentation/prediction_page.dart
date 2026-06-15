import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/theme.dart';
import '../data/api_service.dart';

class PredictionPage extends ConsumerStatefulWidget {
  const PredictionPage({super.key});

  @override
  ConsumerState<PredictionPage> createState() => _PredictionPageState();
}

class _PredictionPageState extends ConsumerState<PredictionPage> {
  final _formKey = GlobalKey<FormState>();

  final List<String> _carModels = [
    '800',
    'alto 800',
    'alto k10',
    'amaze',
    'baleno',
    'brio',
    'camry',
    'ciaz',
    'city',
    'corolla',
    'corolla altis',
    'creta',
    'dzire',
    'elantra',
    'eon',
    'ertiga',
    'etios cross',
    'etios g',
    'etios gd',
    'etios liva',
    'fortuner',
    'grand i10',
    'i10',
    'i20',
    'ignis',
    'innova',
    'itz',
    'jazz',
    'land cruiser',
    'omni',
    's cross',
    'swift',
    'sx4',
    'verna',
    'vitara brezza',
    'wagon r',
    'xcent',
  ];

  String _selectedModel = 'swift';
  final _yearController = TextEditingController();
  final _mileageController = TextEditingController();
  String _fuelType = 'Petrol';
  String _transmission = 'Manual';

  bool _isLoading = false;
  Map<String, dynamic>? _predictionResult;

  Future<void> _submitPrediction() async {
    if (_formKey.currentState!.validate()) {
      setState(() => _isLoading = true);
      try {
        final apiService = ref.read(apiServiceProvider);
        final result = await apiService.predictPrice(
          brand: _selectedModel,
          model: _selectedModel,
          year: int.parse(_yearController.text),
          mileage: double.parse(_mileageController.text),
          fuelType: _fuelType,
          transmission: _transmission,
        );
        if (mounted) {
          setState(() {
            _isLoading = false;
            _predictionResult = result;
          });
        }
      } catch (e) {
        if (mounted) {
          setState(() => _isLoading = false);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(e.toString()), backgroundColor: Colors.red.shade400),
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isWide = MediaQuery.of(context).size.width > 900;

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => context.go('/landing'),
        ),
        title: const Text('Car Valuation'),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 960),
            child: isWide
                ? Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(flex: 5, child: _buildForm()),
                      const SizedBox(width: 28),
                      Expanded(flex: 4, child: _buildResultCard()),
                    ],
                  )
                : Column(
                    children: [
                      _buildForm(),
                      const SizedBox(height: 24),
                      _buildResultCard(),
                    ],
                  ),
          ),
        ),
      ),
    );
  }

  // ─── Form Card ────────────────────────────────────────────────
  Widget _buildForm() {
    return Container(
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppTheme.cardBorder),
      ),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.directions_car_rounded, color: AppTheme.primary, size: 22),
                const SizedBox(width: 10),
                Text('Vehicle Details',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(fontSize: 20)),
              ],
            ),
            const SizedBox(height: 24),

            // Vehicle Model dropdown
            DropdownButtonFormField<String>(
              value: _selectedModel,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Vehicle Model'),
              items: _carModels
                  .map((e) => DropdownMenuItem(value: e, child: Text(e)))
                  .toList(),
              onChanged: (val) => setState(() => _selectedModel = val!),
              dropdownColor: AppTheme.surface,
              menuMaxHeight: 320,
            ),
            const SizedBox(height: 16),

            // Year & Mileage
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _yearController,
                    keyboardType: TextInputType.number,
                    validator: (v) {
                      if (v == null || v.isEmpty) return 'Required';
                      final yr = int.tryParse(v);
                      if (yr == null || yr < 2000 || yr > 2026) return '2000–2026';
                      return null;
                    },
                    decoration: const InputDecoration(
                      labelText: 'Year',
                      prefixIcon: Icon(Icons.calendar_today_rounded, size: 18),
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: TextFormField(
                    controller: _mileageController,
                    keyboardType: TextInputType.number,
                    validator: (v) => v == null || v.isEmpty ? 'Required' : null,
                    decoration: const InputDecoration(
                      labelText: 'Kms Driven',
                      prefixIcon: Icon(Icons.speed_rounded, size: 18),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Fuel & Transmission
            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<String>(
                    value: _fuelType,
                    decoration: const InputDecoration(labelText: 'Fuel Type'),
                    items: ['Petrol', 'Diesel', 'CNG']
                        .map((e) => DropdownMenuItem(value: e, child: Text(e)))
                        .toList(),
                    onChanged: (val) => setState(() => _fuelType = val!),
                    dropdownColor: AppTheme.surface,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: DropdownButtonFormField<String>(
                    value: _transmission,
                    decoration: const InputDecoration(labelText: 'Transmission'),
                    items: ['Manual', 'Automatic']
                        .map((e) => DropdownMenuItem(value: e, child: Text(e)))
                        .toList(),
                    onChanged: (val) => setState(() => _transmission = val!),
                    dropdownColor: AppTheme.surface,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 28),

            // Submit button
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton(
                onPressed: _isLoading ? null : _submitPrediction,
                child: _isLoading
                    ? const SizedBox(
                        height: 20, width: 20,
                        child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white))
                    : const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.auto_awesome, size: 18),
                          SizedBox(width: 8),
                          Text('Predict Car Price'),
                        ],
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ─── Result Card ──────────────────────────────────────────────
  Widget _buildResultCard() {
    if (_isLoading) {
      return Container(
        height: 360,
        decoration: BoxDecoration(
          color: AppTheme.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppTheme.cardBorder),
        ),
        child: const Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircularProgressIndicator(color: AppTheme.primary),
              SizedBox(height: 16),
              Text('Analyzing market data…',
                  style: TextStyle(color: AppTheme.textSecondary)),
            ],
          ),
        ),
      );
    }

    if (_predictionResult == null) {
      return Container(
        height: 360,
        padding: const EdgeInsets.all(32),
        decoration: BoxDecoration(
          color: AppTheme.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppTheme.cardBorder),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.query_stats_rounded, size: 64,
                color: AppTheme.textSecondary.withOpacity(0.3)),
            const SizedBox(height: 16),
            Text('Awaiting Prediction',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    color: AppTheme.textSecondary, fontSize: 18)),
            const SizedBox(height: 8),
            Text(
              'Fill in the vehicle details and hit predict to see market valuation.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppTheme.textSecondary.withOpacity(0.7), fontSize: 14),
            ),
          ],
        ),
      );
    }

    // ── Active result ──
    final price = _predictionResult!['predicted_price'];
    final rangeMin = _predictionResult!['market_range']['min'];
    final rangeMax = _predictionResult!['market_range']['max'];
    final confidence = _predictionResult!['confidence'];

    String _fmt(dynamic v) {
      final n = (v is int) ? v.toDouble() : (v as double);
      if (n >= 100000) {
        return '₹${(n / 100000).toStringAsFixed(2)} L';
      }
      return '₹${n.toStringAsFixed(0)}';
    }

    return Container(
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppTheme.primary.withOpacity(0.25)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: Colors.green.shade50,
                  shape: BoxShape.circle,
                ),
                child: Icon(Icons.check_rounded, color: Colors.green.shade600, size: 18),
              ),
              const SizedBox(width: 10),
              Text('Prediction Complete',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(fontSize: 17)),
            ],
          ),
          const SizedBox(height: 24),

          // Price
          Text('Estimated Value',
              style: TextStyle(color: AppTheme.textSecondary, fontSize: 13)),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              _fmt(price),
              style: Theme.of(context).textTheme.displayLarge?.copyWith(
                fontSize: 42,
                color: AppTheme.primary,
              ),
            ),
          ),
          const SizedBox(height: 20),

          const Divider(color: AppTheme.cardBorder),
          const SizedBox(height: 16),

          _infoRow('Market Range', '${_fmt(rangeMin)} – ${_fmt(rangeMax)}'),
          const SizedBox(height: 14),
          _infoRow('Confidence', '$confidence%'),
          const SizedBox(height: 14),
          _infoRow('Vehicle', _selectedModel),
          const SizedBox(height: 14),
          _infoRow('Currency', 'INR'),

          const SizedBox(height: 24),

          // Confidence bar
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Confidence Level',
                  style: TextStyle(color: AppTheme.textSecondary, fontSize: 12)),
              const SizedBox(height: 6),
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: LinearProgressIndicator(
                  value: (confidence as num).toDouble() / 100,
                  minHeight: 8,
                  backgroundColor: const Color(0xFFE2E8F0),
                  valueColor: AlwaysStoppedAnimation<Color>(
                    confidence >= 80 ? Colors.green.shade500 : AppTheme.primary,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _infoRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Text(
            label,
            style: TextStyle(color: AppTheme.textSecondary, fontSize: 14),
            overflow: TextOverflow.ellipsis,
          ),
        ),
        const SizedBox(width: 8),
        Flexible(
          child: Text(
            value,
            style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
            textAlign: TextAlign.right,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}
