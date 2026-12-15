import 'dart:convert';
import 'package:http/http.dart' as http;
import 'models.dart';

/// Validation rule for a parameter.
class ValidationRule {
  final String type;
  final bool required;
  final num? min;
  final num? max;
  final int? minLength;
  final int? maxLength;
  final String? format;
  final List<String>? enumValues;

  const ValidationRule({
    required this.type,
    required this.required,
    this.min,
    this.max,
    this.minLength,
    this.maxLength,
    this.format,
    this.enumValues,
  });
}

/// Exception thrown when parameter validation fails.
class NobelprizesValidationException implements Exception {
  final List<String> errors;

  NobelprizesValidationException(this.errors);

  @override
  String toString() => 'NobelprizesValidationException: ${errors.join("; ")}';
}

/// Format validation patterns.
final _formatPatterns = {
  'email': RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$'),
  'url': RegExp(r'^https?://.+'),
  'ip': RegExp(r'^(?:(?:25[0-5]|2[0-4][0-9]|[01]?[0-9][0-9]?)\.){3}(?:25[0-5]|2[0-4][0-9]|[01]?[0-9][0-9]?)$|^([0-9a-fA-F]{1,4}:){7}[0-9a-fA-F]{1,4}$'),
  'date': RegExp(r'^\d{4}-\d{2}-\d{2}$'),
  'hexColor': RegExp(r'^#?([0-9a-fA-F]{3}|[0-9a-fA-F]{6})$'),
};

/// Nobel Prizes API client.
///
/// For more information, visit: https://apiverve.com/marketplace/nobelprizes?utm_source=dart&utm_medium=referral&utm_content=readme
///
/// Parameters:
/// * [firstname] - The first name of the Nobel Prize winner to get information about
/// * [lastname] - The last name of the Nobel Prize winner to get information about (accents optional: Schrodinger matches Schrödinger)
/// * [category] - The category of the Nobel Prize to get information about (official names like Physiology or Medicine and Economic Sciences are accepted)
/// * [year] - The year of the Nobel Prize to get information about [min: 1901, max: 2030]
/// * [limit] - Maximum number of laureates to return, 1 to 50. Defaults to 10, or to the whole year when year is given [min: 1, max: 50]
class NobelprizesClient {
  final String apiKey;
  final String baseUrl;
  final http.Client _httpClient;

  /// Validation rules for parameters.
  static final Map<String, ValidationRule> _validationRules = <String, ValidationRule>{
    'firstname': ValidationRule(type: 'string', required: false),
    'lastname': ValidationRule(type: 'string', required: false),
    'category': ValidationRule(type: 'string', required: false),
    'year': ValidationRule(type: 'integer', required: false, min: 1901, max: 2030),
    'limit': ValidationRule(type: 'integer', required: false, min: 1, max: 50),
  };

  NobelprizesClient(this.apiKey, {
    this.baseUrl = 'https://api.apiverve.com/v1/nobelprizes',
    http.Client? httpClient,
  }) : _httpClient = httpClient ?? http.Client();

  /// Validates parameters against defined rules.
  /// Throws [NobelprizesValidationException] if validation fails.
  void _validateParams(Map<String, dynamic> params) {
    final errors = <String>[];

    for (final entry in _validationRules.entries) {
      final paramName = entry.key;
      final rule = entry.value;
      final value = params[paramName];

      // Check required
      if (rule.required && (value == null || (value is String && value.isEmpty))) {
        errors.add('Required parameter [$paramName] is missing');
        continue;
      }

      if (value == null) continue;

      // Type-specific validation
      if (rule.type == 'integer' || rule.type == 'number') {
        final numValue = value is num ? value : num.tryParse(value.toString());
        if (numValue == null) {
          errors.add('Parameter [$paramName] must be a valid ${rule.type}');
          continue;
        }
        if (rule.min != null && numValue < rule.min!) {
          errors.add('Parameter [$paramName] must be at least ${rule.min}');
        }
        if (rule.max != null && numValue > rule.max!) {
          errors.add('Parameter [$paramName] must be at most ${rule.max}');
        }
      } else if (rule.type == 'string' && value is String) {
        if (rule.minLength != null && value.length < rule.minLength!) {
          errors.add('Parameter [$paramName] must be at least ${rule.minLength} characters');
        }
        if (rule.maxLength != null && value.length > rule.maxLength!) {
          errors.add('Parameter [$paramName] must be at most ${rule.maxLength} characters');
        }
        if (rule.format != null && _formatPatterns.containsKey(rule.format)) {
          if (!_formatPatterns[rule.format]!.hasMatch(value)) {
            errors.add('Parameter [$paramName] must be a valid ${rule.format}');
          }
        }
      }

      // Enum validation
      if (rule.enumValues != null && rule.enumValues!.isNotEmpty) {
        if (!rule.enumValues!.contains(value.toString())) {
          errors.add('Parameter [$paramName] must be one of: ${rule.enumValues!.join(", ")}');
        }
      }
    }

    if (errors.isNotEmpty) {
      throw NobelprizesValidationException(errors);
    }
  }

  /// Execute a request to the Nobel Prizes API.
  ///
  /// Parameters are validated before sending the request.
  Future<NobelprizesResponse> execute(Map<String, dynamic> params) async {
    // Validate parameters
    _validateParams(params);
    if (apiKey.isEmpty) {
      throw NobelprizesException('API key is required. Get your API key at: https://apiverve.com');
    }

    try {
      final uri = Uri.parse(baseUrl).replace(
        queryParameters: params.map((key, value) => MapEntry(key, value.toString())),
      );

      final response = await _httpClient.get(
        uri,
        headers: {
          'x-api-key': apiKey,
        },
      );

      if (response.statusCode == 200) {
        final json = jsonDecode(response.body) as Map<String, dynamic>;
        return NobelprizesResponse.fromJson(json);
      } else if (response.statusCode == 401) {
        throw NobelprizesException('Invalid API key');
      } else if (response.statusCode == 404) {
        throw NobelprizesException('Resource not found');
      } else {
        throw NobelprizesException('API error: ${response.statusCode}');
      }
    } catch (e) {
      if (e is NobelprizesException) rethrow;
      throw NobelprizesException('Request failed: $e');
    }
  }


  /// Close the HTTP client.
  void close() {
    _httpClient.close();
  }
}

/// Exception thrown by the Nobel Prizes API client.
class NobelprizesException implements Exception {
  final String message;

  NobelprizesException(this.message);

  @override
  String toString() => 'NobelprizesException: $message';
}
