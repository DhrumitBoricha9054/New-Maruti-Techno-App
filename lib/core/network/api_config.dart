/// API endpoint and base URL configuration for New Maruti Techno backend.
abstract final class ApiConfig {
  static const String productionBaseUrl = 'https://api.newmarutitechno.com';
  static const String localDevBaseUrl = 'http://127.0.0.1:4000';
  static const String androidEmulatorBaseUrl = 'http://10.0.2.2:4000';

  static const String baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: productionBaseUrl,
  );
}
