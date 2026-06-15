import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:dio/dio.dart';
import 'package:image_picker/image_picker.dart';
import '../core/theme.dart';
import '../data/api_service.dart';

class VisionPage extends ConsumerStatefulWidget {
  const VisionPage({super.key});

  @override
  ConsumerState<VisionPage> createState() => _VisionPageState();
}

class _VisionPageState extends ConsumerState<VisionPage> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final ImagePicker _imagePicker = ImagePicker();

  Uint8List? _selectedImage;
  String? _selectedFileName;
  bool _isLoading = false;

  // Detection results
  Map<String, dynamic>? _vehicleResult;
  Map<String, dynamic>? _damageResult;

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
  final _yearController = TextEditingController(text: '2015');
  final _mileageController = TextEditingController(text: '30000');
  String _fuelType = 'Petrol';
  String _transmission = 'Manual';

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    _yearController.dispose();
    _mileageController.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    try {
      final XFile? pickedFile = await _imagePicker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1920,
        maxHeight: 1080,
      );

      if (pickedFile != null) {
        final bytes = await pickedFile.readAsBytes();
        setState(() {
          _selectedImage = bytes;
          _selectedFileName = pickedFile.name;
          _vehicleResult = null;
          _damageResult = null;
        });
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error picking image: $e'), backgroundColor: Colors.red.shade400),
      );
    }
  }

  Future<void> _analyseVehicle() async {
    if (_selectedImage == null) return;
    setState(() { _isLoading = true; _vehicleResult = null; });
    try {
      final dio = ref.read(dioProvider);
      final formData = FormData.fromMap({
        'file': MultipartFile.fromBytes(_selectedImage!, filename: _selectedFileName ?? 'image.jpg'),
        'model': _selectedModel,
        'year': int.tryParse(_yearController.text) ?? 2015,
        'mileage': double.tryParse(_mileageController.text) ?? 30000.0,
        'fuel_type': _fuelType,
        'transmission': _transmission,
      });
      final resp = await dio.post('/detect-vehicle', data: formData);
      setState(() => _vehicleResult = resp.data);
    } catch (e) {
      _showError(e.toString());
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _analyseDamage() async {
    if (_selectedImage == null) return;
    setState(() { _isLoading = true; _damageResult = null; });
    try {
      final dio = ref.read(dioProvider);
      final formData = FormData.fromMap({
        'file': MultipartFile.fromBytes(_selectedImage!, filename: _selectedFileName ?? 'image.jpg'),
        'model': _selectedModel,
        'year': int.tryParse(_yearController.text) ?? 2015,
        'mileage': double.tryParse(_mileageController.text) ?? 30000.0,
        'fuel_type': _fuelType,
        'transmission': _transmission,
      });
      final resp = await dio.post('/detect-damage', data: formData);
      setState(() => _damageResult = resp.data);
    } catch (e) {
      _showError(e.toString());
    } finally {
      setState(() => _isLoading = false);
    }
  }

  void _showError(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), backgroundColor: Colors.red.shade400),
    );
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
        title: const Text('AI Vision Analysis'),
        centerTitle: true,
        bottom: TabBar(
          controller: _tabController,
          labelColor: AppTheme.primary,
          unselectedLabelColor: AppTheme.textSecondary,
          indicatorColor: AppTheme.primary,
          tabs: const [
            Tab(icon: Icon(Icons.directions_car), text: 'Detect Vehicle'),
            Tab(icon: Icon(Icons.build_circle), text: 'Detect Damage'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildTab(isWide, isVehicleTab: true),
          _buildTab(isWide, isVehicleTab: false),
        ],
      ),
    );
  }

  Widget _buildTab(bool isWide, {required bool isVehicleTab}) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 960),
          child: isWide
              ? Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Expanded(flex: 5, child: _buildUploadCard(isVehicleTab)),
                  const SizedBox(width: 28),
                  Expanded(flex: 5, child: isVehicleTab ? _buildVehicleResults() : _buildDamageResults()),
                ])
              : Column(children: [
                  _buildUploadCard(isVehicleTab),
                  const SizedBox(height: 24),
                  isVehicleTab ? _buildVehicleResults() : _buildDamageResults(),
                ]),
        ),
      ),
    );
  }

  // ─── Upload Card ──────────────────────────────────────────────
  Widget _buildUploadCard(bool isVehicleTab) {
    return Container(
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppTheme.cardBorder),
      ),
      child: Column(
        children: [
          // Image preview area
          Container(
            height: 240,
            width: double.infinity,
            decoration: BoxDecoration(
              color: const Color(0xFFF1F5F9),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppTheme.cardBorder),
            ),
            child: _selectedImage != null
                ? ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: Image.memory(_selectedImage!, fit: BoxFit.cover, width: double.infinity),
                  )
                : Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.image_outlined, size: 56, color: AppTheme.textSecondary.withOpacity(0.3)),
                      const SizedBox(height: 8),
                      Text('No image selected', style: TextStyle(color: AppTheme.textSecondary.withOpacity(0.5), fontSize: 14)),
                    ],
                  ),
          ),
          const SizedBox(height: 16),

          // Upload Image button — always visible & clickable
          SizedBox(
            width: double.infinity,
            height: 48,
            child: OutlinedButton.icon(
              onPressed: _pickImage,
              icon: const Icon(Icons.cloud_upload_rounded, size: 20),
              label: Text(_selectedImage == null ? 'Upload Car Image' : 'Change Image'),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppTheme.primary,
                side: BorderSide(color: AppTheme.primary.withOpacity(0.4)),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
          ),
          
          // Car details for valuation
          const Divider(height: 32, color: AppTheme.cardBorder),
          Row(
            children: [
              Icon(Icons.calculate_outlined, color: AppTheme.primary, size: 20),
              const SizedBox(width: 8),
              Text('Car Details for Valuation', style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15)),
            ],
          ),
          const SizedBox(height: 16),
          DropdownButtonFormField<String>(
            value: _selectedModel,
            isExpanded: true,
            decoration: const InputDecoration(labelText: 'Car Model'),
            items: _carModels.map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(),
            onChanged: (val) => setState(() => _selectedModel = val!),
            dropdownColor: AppTheme.surface,
            menuMaxHeight: 250,
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: TextFormField(
                  controller: _yearController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Year',
                    prefixIcon: Icon(Icons.calendar_today_rounded, size: 16),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextFormField(
                  controller: _mileageController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Kms Driven',
                    prefixIcon: Icon(Icons.speed_rounded, size: 16),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: DropdownButtonFormField<String>(
                  value: _fuelType,
                  decoration: const InputDecoration(labelText: 'Fuel'),
                  items: ['Petrol', 'Diesel', 'CNG'].map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(),
                  onChanged: (val) => setState(() => _fuelType = val!),
                  dropdownColor: AppTheme.surface,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: DropdownButtonFormField<String>(
                  value: _transmission,
                  decoration: const InputDecoration(labelText: 'Gearbox'),
                  items: ['Manual', 'Automatic'].map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(),
                  onChanged: (val) => setState(() => _transmission = val!),
                  dropdownColor: AppTheme.surface,
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),

          // Detect / Analyse button
          SizedBox(
            width: double.infinity,
            height: 50,
            child: ElevatedButton.icon(
              onPressed: _selectedImage == null || _isLoading
                  ? null
                  : (isVehicleTab ? _analyseVehicle : _analyseDamage),
              icon: _isLoading
                  ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                  : Icon(isVehicleTab ? Icons.search_rounded : Icons.health_and_safety_rounded, size: 18),
              label: Text(isVehicleTab ? 'Detect Vehicles & Price' : 'Analyse Damage & Price'),
            ),
          ),
        ],
      ),
    );
  }

  // ─── Vehicle Results ──────────────────────────────────────────
  Widget _buildVehicleResults() {
    if (_vehicleResult == null) {
      return _emptyResultCard('Upload a photo and tap Detect Vehicles & Price to identify cars, bikes, and trucks using YOLOv8.');
    }
    final annotated = _vehicleResult!['annotated_image'] as String?;
    final detections = _vehicleResult!['detections'] as List<dynamic>;
    final vehicleCount = _vehicleResult!['vehicles_found'] as int;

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
          _resultHeader('$vehicleCount vehicle(s) detected'),
          const SizedBox(height: 16),
          if (annotated != null)
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Image.memory(base64Decode(annotated), fit: BoxFit.cover, width: double.infinity),
            ),
          const SizedBox(height: 16),
          ...detections.map((d) => _detectionTile(d as Map<String, dynamic>)),
          _buildValuationSection(_vehicleResult!),
        ],
      ),
    );
  }

  // ─── Damage Results ───────────────────────────────────────────
  Widget _buildDamageResults() {
    if (_damageResult == null) {
      return _emptyResultCard('Upload a photo and tap Analyse Damage & Price to assess vehicle condition using YOLOv8.');
    }
    final annotated = _damageResult!['annotated_image'] as String?;
    final severity = _damageResult!['severity'] as String;
    final details = _damageResult!['details'] as String;
    final conditionScore = _damageResult!['condition_score'] as int;
    final confidence = _damageResult!['confidence'];

    Color severityColor;
    if (severity == 'No Damage') {
      severityColor = Colors.green.shade600;
    } else if (severity == 'Minor Scratch') {
      severityColor = Colors.orange.shade600;
    } else {
      severityColor = Colors.red.shade600;
    }

    return Container(
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: severityColor.withOpacity(0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _resultHeader('Damage Analysis'),
          const SizedBox(height: 20),
          if (annotated != null)
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Image.memory(base64Decode(annotated), fit: BoxFit.cover, width: double.infinity),
            ),
          const SizedBox(height: 20),

          // Severity badge
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              color: severityColor.withOpacity(0.1),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(severity, style: TextStyle(color: severityColor, fontWeight: FontWeight.w700)),
          ),
          const SizedBox(height: 16),
          Text(details, style: TextStyle(color: AppTheme.textSecondary, height: 1.5)),
          const SizedBox(height: 20),
          const Divider(color: AppTheme.cardBorder),
          const SizedBox(height: 12),
          _infoRow('Condition Score', '$conditionScore / 10'),
          const SizedBox(height: 8),
          _infoRow('Detection Confidence', '$confidence%'),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: conditionScore / 10,
              minHeight: 8,
              backgroundColor: const Color(0xFFE2E8F0),
              valueColor: AlwaysStoppedAnimation<Color>(severityColor),
            ),
          ),
          if (_damageResult!['detections'] != null && (_damageResult!['detections'] as List).isNotEmpty) ...[
            const SizedBox(height: 20),
            const Divider(color: AppTheme.cardBorder),
            const SizedBox(height: 12),
            const Text(
              'Detected Defects',
              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
            ),
            const SizedBox(height: 8),
            ...(_damageResult!['detections'] as List<dynamic>).map((d) => _detectionTile(d as Map<String, dynamic>)),
          ],
          _buildValuationSection(_damageResult!),
        ],
      ),
    );
  }

  // ─── Valuation Section ─────────────────────────────────────────
  Widget _buildValuationSection(Map<String, dynamic> result) {
    if (result['valuation'] == null) return const SizedBox.shrink();

    final valuation = result['valuation'] as Map<String, dynamic>;
    final basePrice = valuation['base_price'];
    final adjustedPrice = valuation['adjusted_price'];
    final conditionLabel = valuation['condition_label'];
    final discount = valuation['discount_applied_percent'];

    String _fmt(dynamic v) {
      final n = (v is int) ? v.toDouble() : (v as double);
      if (n >= 100000) {
        return '₹${(n / 100000).toStringAsFixed(2)} Lakhs';
      }
      return '₹${n.toStringAsFixed(0)}';
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 20),
        const Divider(color: AppTheme.cardBorder),
        const SizedBox(height: 16),
        Row(
          children: [
            Icon(Icons.auto_awesome, color: AppTheme.primary, size: 20),
            const SizedBox(width: 8),
            const Text(
              'Smart Valuation (Condition Adjusted)',
              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppTheme.primary.withOpacity(0.05),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppTheme.primary.withOpacity(0.15)),
          ),
          child: Column(
            children: [
              _infoRow('Base Market Value', _fmt(basePrice)),
              const SizedBox(height: 10),
              _infoRow('Condition Category', '$conditionLabel'),
              const SizedBox(height: 10),
              _infoRow('Damage Discount', '-$discount%'),
              const SizedBox(height: 12),
              const Divider(color: AppTheme.cardBorder),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Estimated Value',
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                  ),
                  Text(
                    _fmt(adjustedPrice),
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 20,
                      color: AppTheme.primary,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  // ─── Helpers ──────────────────────────────────────────────────
  Widget _emptyResultCard(String message) {
    return Container(
      height: 300,
      padding: const EdgeInsets.all(32),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppTheme.cardBorder),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.image_search_rounded, size: 56, color: AppTheme.textSecondary.withOpacity(0.3)),
          const SizedBox(height: 16),
          Text(message, textAlign: TextAlign.center,
              style: TextStyle(color: AppTheme.textSecondary.withOpacity(0.7), fontSize: 14)),
        ],
      ),
    );
  }

  Widget _resultHeader(String text) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(color: Colors.green.shade50, shape: BoxShape.circle),
          child: Icon(Icons.check_rounded, color: Colors.green.shade600, size: 18),
        ),
        const SizedBox(width: 10),
        Flexible(
          child: Text(text, style: Theme.of(context).textTheme.titleLarge?.copyWith(fontSize: 17)),
        ),
      ],
    );
  }

  Widget _detectionTile(Map<String, dynamic> det) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(children: [
            const Icon(Icons.label_rounded, size: 16, color: AppTheme.primary),
            const SizedBox(width: 8),
            Text(det['label'], style: const TextStyle(fontWeight: FontWeight.w600)),
          ]),
          Text('${det['confidence']}%', style: TextStyle(color: AppTheme.textSecondary)),
        ],
      ),
    );
  }

  Widget _infoRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: TextStyle(color: AppTheme.textSecondary, fontSize: 14)),
        Text(value, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
      ],
    );
  }
}
