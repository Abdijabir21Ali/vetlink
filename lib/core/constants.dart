class AppConstants {
  // App Info
  static const String appName = 'VetLink Market';
  static const String appVersion = '1.0.0';

  // Roles
  static const String rolePastoralist = 'Pastoralist';
  static const String roleVet = 'Vet';
  static const String roleBuyer = 'Buyer';
  static const String roleAdmin = 'Admin';

  // Animal Types
  static const List<String> animalTypes = [
    'Cattle',
    'Goats',
    'Sheep',
    'Camels',
    'Donkeys',
  ];

  // Health Statuses
  static const List<String> healthStatuses = [
    'Healthy',
    'Under Treatment',
    'Critical',
    'Recovered',
    'Not Checked',
  ];

  // Time Slots
  static const List<String> timeSlots = ['Morning', 'Afternoon', 'Evening'];

  // Colors
  static const int primaryBlue = 0xFF1A3C6E;
  static const int primaryGreen = 0xFF6B8F3E;
  static const int bgColor = 0xFFEFF5F0;
}
