import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:firebase_core/firebase_core.dart';
import 'screens/splash_screen.dart';
import 'screens/welcome_screen.dart';
import 'screens/login_screen.dart';
import 'screens/register_screen.dart';
import 'screens/forgot_password_screen.dart';
import 'screens/home_screen.dart';
import 'screens/alerts_screen.dart';
import 'screens/donors_screen.dart';
import 'screens/location_screen.dart';
import 'screens/navigation_screen.dart';
import 'screens/chat_screen.dart';
import 'screens/donor_chat_screen.dart';
import 'screens/profile_screen.dart';
import 'screens/edit_profile_screen.dart';
import 'screens/emergency_contacts_screen.dart';
import 'screens/medical_information_screen.dart';
import 'screens/medical_reports_screen.dart';
import 'screens/help_about_screen.dart';
import 'screens/settings_screen.dart';
import 'screens/notifications_screen.dart';
import 'screens/alert_receiver_screen.dart';
import 'screens/blood_request_alert_screen.dart';
import 'screens/donor_accepted_screen.dart';
import 'screens/emotional_support_alert_screen.dart';
import 'services/push_notification_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();
  runApp(const SERSApp());
}

class SERSApp extends StatelessWidget {
  const SERSApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'SERS - Smart Emergency Response System',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        fontFamily: 'Nunito',
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF0A2463),
          brightness: Brightness.light,
        ),
      ),
      initialRoute: '/',
      routes: {
        '/': (context) => const SplashScreen(),
        '/welcome': (context) => const WelcomeScreen(),
        '/login': (context) => const LoginScreen(),
        '/register': (context) => const RegisterScreen(),
        '/forgot-password': (context) => const ForgotPasswordScreen(),
        '/home': (context) => const HomeScreen(),
        '/alerts': (context) => const AlertsScreen(),
        '/donors': (context) => const DonorsScreen(),
        '/location': (context) => const LocationScreen(),
        '/navigation': (context) {
          final args = ModalRoute.of(context)?.settings.arguments as Map<String, dynamic>?;
          if (args == null) return const LocationScreen();
          return NavigationScreen(
            startLocation: args['startLocation'],
            destination: args['destination'],
            destinationName: args['destinationName'],
          );
        },
        '/chat': (context) => const ChatScreen(),
        '/profile': (context) => const ProfileScreen(),
        '/edit-profile': (context) => const EditProfileScreen(),
        '/emergency-contacts': (context) => const EmergencyContactsScreen(),
        '/medical-information': (context) => const MedicalInformationScreen(),
        '/medical-reports': (context) => const MedicalReportsScreen(),
        '/help-about': (context) => const HelpAboutScreen(),
        '/settings': (context) => const SettingsScreen(),
        '/notifications': (context) => const NotificationsScreen(),
        '/alert-receiver': (context) {
          final args = ModalRoute.of(context)?.settings.arguments as Map<String, dynamic>?;
          if (args == null) return const SizedBox.shrink();
          return AlertReceiverScreen(alertData: args['alertData']);
        },
        '/blood-request-alert': (context) {
          final args = ModalRoute.of(context)?.settings.arguments as Map<String, dynamic>?;
          if (args == null) return const SizedBox.shrink();
          return BloodRequestAlertScreen(requestData: args['requestData']);
        },
        '/donor-accepted': (context) {
          final args = ModalRoute.of(context)?.settings.arguments as Map<String, dynamic>?;
          if (args == null) return const SizedBox.shrink();
          return DonorAcceptedScreen(response: args['response']);
        },
        '/emotional-support-alert': (context) {
          final args = ModalRoute.of(context)?.settings.arguments as Map<String, dynamic>?;
          if (args == null) return const SizedBox.shrink();
          return EmotionalSupportAlertScreen(alertData: args['alertData']);
        },
      },
    );
  }
}
