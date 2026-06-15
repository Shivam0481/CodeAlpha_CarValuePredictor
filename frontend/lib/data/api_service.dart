import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

// Provider for Dio instance
final dioProvider = Provider<Dio>((ref) {
  return Dio(BaseOptions(
    baseUrl: 'http://localhost:8000/api/v1',
    connectTimeout: const Duration(seconds: 10),
    receiveTimeout: const Duration(seconds: 10),
    headers: {
      'Content-Type': 'application/json',
      'Accept': 'application/json',
    },
  ));
});

// Provider for ApiService
final apiServiceProvider = Provider<ApiService>((ref) {
  return ApiService(ref.watch(dioProvider));
});

class ApiService {
  final Dio _dio;

  ApiService(this._dio);

  Future<Map<String, dynamic>> predictPrice({
    required String brand,
    required String model,
    required int year,
    required String fuelType,
    required String transmission,
    required double mileage,
  }) async {
    try {
      final response = await _dio.post('/predict', data: {
        'brand': brand,
        'model': model,
        'year': year,
        'fuel_type': fuelType,
        'transmission': transmission,
        'mileage': mileage,
      });
      return response.data;
    } on DioException catch (e) {
      throw Exception('API Error: ${e.response?.data['detail'] ?? e.message}');
    }
  }

  Future<List<dynamic>> getHistory() async {
    try {
      final response = await _dio.get('/history');
      return response.data as List<dynamic>;
    } on DioException catch (e) {
      throw Exception('Failed to load history: ${e.response?.data['detail'] ?? e.message}');
    }
  }

  Future<void> deleteHistory(int id) async {
    try {
      await _dio.delete('/history/$id');
    } on DioException catch (e) {
      throw Exception('Failed to delete history item: ${e.response?.data['detail'] ?? e.message}');
    }
  }

  Future<Map<String, dynamic>> getAnalytics() async {
    try {
      final response = await _dio.get('/analytics');
      return response.data as Map<String, dynamic>;
    } on DioException catch (e) {
      throw Exception('Failed to load analytics: ${e.response?.data['detail'] ?? e.message}');
    }
  }
}
