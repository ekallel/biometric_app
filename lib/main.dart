import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:local_auth/local_auth.dart';
import 'package:flutter_tts/flutter_tts.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Biometric Auth',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF2196F3)),
        useMaterial3: true,
        fontFamily: 'Roboto',
      ),
      home: const LoginPage(),
    );
  }
}

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final LocalAuthentication _auth = LocalAuthentication();
  final FlutterTts _tts = FlutterTts();
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _setupTts();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await _speak("Authentifiez-vous avec votre empreinte digitale");
      await _speak("Placez votre doigt sur le capteur");
      _authenticate();
    });
  }

  Future<void> _setupTts() async {
    await _tts.setLanguage("fr-FR");
    await _tts.setSpeechRate(0.5);
    await _tts.setVolume(1.0);
    await _tts.setPitch(1.0);
  }

  Future<void> _speak(String text) async {
    await _tts.stop();
    await Future.delayed(const Duration(milliseconds: 300));
    await _tts.speak(text);
    await Future.delayed(Duration(milliseconds: text.length * 80));
  }

  Future<void> _vibrate() async {
    HapticFeedback.heavyImpact();
    await Future.delayed(const Duration(milliseconds: 300));
    HapticFeedback.heavyImpact();
    await Future.delayed(const Duration(milliseconds: 300));
    HapticFeedback.heavyImpact();
  }

  Future<void> _authenticate() async {
    setState(() => _isLoading = true);

    try {
      final bool canCheck = await _auth.canCheckBiometrics;
      final bool isSupported = await _auth.isDeviceSupported();

      if (!canCheck || !isSupported) {
        await _vibrate();
        await _speak("Biométrie non disponible sur cet appareil");
        setState(() => _isLoading = false);
        return;
      }

      final bool success = await _auth.authenticate(
        localizedReason: 'Placez votre doigt sur le capteur',
        options: const AuthenticationOptions(
          biometricOnly: false,
          stickyAuth: true,
          useErrorDialogs: true,
        ),
      );

      setState(() => _isLoading = false);

      if (success) {
        await _speak("Bienvenue");
        await Future.delayed(const Duration(milliseconds: 1000));
        if (mounted) {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (_) => HomePage(tts: _tts)),
          );
        }
      } else {
        await _vibrate();
        await _speak("Réessayez");
        await Future.delayed(const Duration(milliseconds: 1000));
        _authenticate();
      }
    } on PlatformException catch (e) {
      setState(() => _isLoading = false);
      await _vibrate();
      switch (e.code) {
        case 'NotEnrolled':
          await _speak("Aucune empreinte enregistrée");
          break;
        case 'LockedOut':
          await _speak("Trop de tentatives. Réessayez plus tard");
          break;
        case 'PermanentlyLockedOut':
          await _speak("Capteur bloqué. Utilisez votre code PIN");
          break;
        default:
          await _speak("Une erreur est survenue. Réessayez");
          _authenticate();
      }
    }
  }

  @override
  void dispose() {
    _tts.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: GestureDetector(
          onTap: _isLoading ? null : _authenticate,
          child: Container(
            width: double.infinity,
            height: double.infinity,
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0xFFEEF4FF),  // bleu très clair en haut
                  Color(0xFFFFFFFF),  // blanc en bas
                ],
              ),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [

                // Titre app
                const Text(
                  "Connexion sécurisée",
                  style: TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF1565C0),
                    letterSpacing: 0.5,
                  ),
                ),

                const SizedBox(height: 8),

                const Text(
                  "Authentification biométrique",
                  style: TextStyle(
                    fontSize: 14,
                    color: Color(0xFF90A4AE),
                    letterSpacing: 0.3,
                  ),
                ),

                const SizedBox(height: 48),

                // Icône empreinte avec ombre douce
                Container(
                  width: 160,
                  height: 160,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF2196F3).withOpacity(0.2),
                        blurRadius: 30,
                        spreadRadius: 5,
                      ),
                    ],
                    border: Border.all(
                      color: const Color(0xFF90CAF9),
                      width: 2,
                    ),
                  ),
                  child: _isLoading
                      ? const Padding(
                    padding: EdgeInsets.all(40),
                    child: CircularProgressIndicator(
                      color: Color(0xFF2196F3),
                      strokeWidth: 3,
                    ),
                  )
                      : const Icon(
                    Icons.fingerprint,
                    size: 100,
                    color: Color(0xFF2196F3),
                  ),
                ),

                const SizedBox(height: 40),

                // Texte principal
                const Text(
                  "S'authentifier",
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF1565C0),
                  ),
                ),

                const SizedBox(height: 10),

                const Text(
                  "Appuyez n'importe où\nou sur l'icône",
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 16,
                    color: Color(0xFF90A4AE),
                    height: 1.5,
                  ),
                ),

                const SizedBox(height: 48),

                // Bouton principal
                Semantics(
                  label: "S'authentifier avec l'empreinte digitale",
                  button: true,
                  child: Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFF2196F3).withOpacity(0.3),
                          blurRadius: 15,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: ElevatedButton.icon(
                      onPressed: _isLoading ? null : _authenticate,
                      icon: const Icon(Icons.fingerprint, size: 28),
                      label: const Text(
                        "S'authentifier",
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 0.5,
                        ),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF2196F3),
                        foregroundColor: Colors.white,
                        minimumSize: const Size(280, 58),
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 20),

                // Bouton répéter
                TextButton.icon(
                  onPressed: () => _speak(
                    "Authentifiez-vous avec votre empreinte digitale",
                  ),
                  icon: const Icon(
                    Icons.volume_up_rounded,
                    color: Color(0xFF90A4AE),
                    size: 20,
                  ),
                  label: const Text(
                    "Répéter le message",
                    style: TextStyle(
                      color: Color(0xFF90A4AE),
                      fontSize: 14,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class HomePage extends StatefulWidget {
  final FlutterTts tts;
  const HomePage({super.key, required this.tts});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      widget.tts.speak("Bienvenue ! Vous êtes connecté avec succès");
    });
  }

  Future<void> _logout() async {
    await widget.tts.speak("Déconnexion. Au revoir");
    await Future.delayed(const Duration(milliseconds: 1500));
    if (mounted) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const LoginPage()),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Container(
          width: double.infinity,
          height: double.infinity,
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Color(0xFFE8F5E9),  // vert très clair en haut
                Color(0xFFFFFFFF),  // blanc en bas
              ],
            ),
          ),
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(32.0),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [

                  // Icône succès
                  Container(
                    width: 160,
                    height: 160,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: Colors.green.withOpacity(0.2),
                          blurRadius: 30,
                          spreadRadius: 5,
                        ),
                      ],
                      border: Border.all(
                        color: const Color(0xFFA5D6A7),
                        width: 2,
                      ),
                    ),
                    child: const Icon(
                      Icons.check_circle_rounded,
                      size: 90,
                      color: Color(0xFF43A047),
                    ),
                  ),

                  const SizedBox(height: 40),

                  const Text(
                    'Bienvenue !',
                    style: TextStyle(
                      fontSize: 34,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF2E7D32),
                      letterSpacing: 0.5,
                    ),
                  ),

                  const SizedBox(height: 12),

                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFC8E6C9),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: const Text(
                      '✅ Authentification réussie',
                      style: TextStyle(
                        fontSize: 16,
                        color: Color(0xFF2E7D32),
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),

                  const SizedBox(height: 60),

                  // Bouton déconnexion
                  Semantics(
                    label: "Se déconnecter",
                    button: true,
                    child: Container(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.red.withOpacity(0.2),
                            blurRadius: 15,
                            offset: const Offset(0, 6),
                          ),
                        ],
                      ),
                      child: ElevatedButton.icon(
                        onPressed: _logout,
                        icon: const Icon(Icons.logout_rounded, size: 24),
                        label: const Text(
                          'Se déconnecter',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFFE53935),
                          foregroundColor: Colors.white,
                          minimumSize: const Size(280, 58),
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 16),

                  // Bouton répéter
                  TextButton.icon(
                    onPressed: () => widget.tts.speak(
                      "Bienvenue ! Vous êtes connecté avec succès",
                    ),
                    icon: const Icon(
                      Icons.volume_up_rounded,
                      color: Color(0xFF90A4AE),
                      size: 20,
                    ),
                    label: const Text(
                      "Répéter le message",
                      style: TextStyle(
                        color: Color(0xFF90A4AE),
                        fontSize: 14,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}