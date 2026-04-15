import 'package:flutter/material.dart';

import '../screens/admin/admin_dashboard.dart';
import '../screens/auth/login_screen.dart';
import '../screens/auth/profile_screen.dart';
import '../screens/auth/register_screen.dart';
import '../screens/buyer/buyer_dashboard.dart';
import '../screens/buyer/livestock_detail_screen.dart';
import '../screens/buyer/saved_screen.dart';
import '../screens/pastoralist/add_livestock_screen.dart';
import '../screens/pastoralist/appointments_screen.dart';
import '../screens/pastoralist/emergency_screen.dart';
import '../screens/pastoralist/health_screen.dart';
import '../screens/pastoralist/pastoralist_dashboard.dart';
import '../screens/pastoralist/request_vet_screen.dart';
import '../screens/shared/notifications_screen.dart';
import '../screens/vet/livestock_records_screen.dart';
import '../screens/vet/vet_dashboard.dart';
import '../screens/vet/view_requests_screen.dart';

class AppRoutes {
  static const String welcome = '/';
  static const String login = '/login';
  static const String register = '/register';
  static const String profile = '/profile';
  static const String notifications = '/notifications';

  static const String pastoralistDashboard = '/pastoralist';
  static const String addLivestock = '/pastoralist/add-livestock';
  static const String requestVet = '/pastoralist/request-vet';
  static const String emergency = '/pastoralist/emergency';
  static const String appointments = '/pastoralist/appointments';
  static const String health = '/pastoralist/health';

  static const String vetDashboard = '/vet';
  static const String vetRequests = '/vet/requests';
  static const String livestockRecords = '/vet/records';

  static const String buyerDashboard = '/buyer';
  static const String livestockDetail = '/buyer/livestock-detail';
  static const String savedListings = '/buyer/saved';

  static const String adminDashboard = '/admin';

  static Map<String, WidgetBuilder> get routes => {
    login: (_) => const LoginScreen(),
    register: (_) => const RegisterScreen(),
    profile: (_) => const ProfileScreen(),
    notifications: (_) => const NotificationsScreen(),
    pastoralistDashboard: (_) => const PastoralistDashboard(),
    addLivestock: (_) => const AddLivestockScreen(),
    requestVet: (_) => const RequestVetScreen(),
    emergency: (_) => const EmergencyScreen(),
    appointments: (_) => const AppointmentsScreen(),
    health: (_) => const HealthScreen(),
    vetDashboard: (_) => const VetDashboard(),
    vetRequests: (_) => const ViewRequestsScreen(),
    livestockRecords: (_) => const LivestockRecordsScreen(),
    buyerDashboard: (_) => const BuyerDashboard(),
    livestockDetail: (_) => const LivestockDetailScreen(),
    savedListings: (_) => const SavedScreen(),
    adminDashboard: (_) => const AdminDashboard(),
  };
}
