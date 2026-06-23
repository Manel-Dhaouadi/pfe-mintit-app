import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:my_carrefour/views/scanner_page.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:local_auth/local_auth.dart';

class AcceuilScannerPage extends StatefulWidget {
  const AcceuilScannerPage({super.key});

  @override
  _AcceuilScannerPageState createState() => _AcceuilScannerPageState();
}

class _AcceuilScannerPageState extends State<AcceuilScannerPage>
    with SingleTickerProviderStateMixin {
  String _userName = 'Scanneur';
  final LocalAuthentication _localAuth = LocalAuthentication();
  late AnimationController _animationController;
  late Animation<double> _scaleAnimation;

  // Essential colors for Carrefour theme
  final Color _primaryBlue = const Color(0xFF0078D7);
  final Color _darkBlue = const Color(0xFF005A9E);
  final Color _glowBlue = const Color(0xFF00A2FF);
  final Color _accentBlue = const Color(0xFF00C6FF);

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 200),
    );
    _scaleAnimation = Tween<double>(begin: 1.0, end: 0.95).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeInOut),
    );
    _loadUserInfo();
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  Future<void> _loadUserInfo() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _userName = (prefs.getString('userName') ?? 'Scanneur').split(' ').first;
    });
  }

  Future<void> _logout() async {
    HapticFeedback.mediumImpact();
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('token');
    await prefs.remove('userId');
    await prefs.remove('userName');
    if (mounted) {
      Navigator.pushReplacementNamed(context, '/signin');
    }
  }

  Future<bool> _authenticateWithBiometrics() async {
    try {
      if (!await _localAuth.canCheckBiometrics ||
          (await _localAuth.getAvailableBiometrics()).isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Biométrie non disponible ou non configurée'),
            backgroundColor: Colors.red,
          ),
        );
        return false;
      }
      return await _localAuth.authenticate(
        localizedReason: 'Scanner votre empreinte pour confirmer le pointage',
        options: const AuthenticationOptions(biometricOnly: true),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Erreur biométrique: $e'),
          backgroundColor: Colors.red,
        ),
      );
      return false;
    }
  }

  Future<void> _startPointageWithBiometrics() async {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder:
          (context) => Center(
            child: CircularProgressIndicator(
              valueColor: AlwaysStoppedAnimation<Color>(_accentBlue),
            ),
          ),
    );

    bool authenticated = await _authenticateWithBiometrics();
    Navigator.of(context).pop();

    if (authenticated) {
      HapticFeedback.mediumImpact();
      _navigateToScanner();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Pointage démarré !'),
          backgroundColor: Colors.green,
        ),
      );
    }
  }

  void _navigateToScanner() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const ScannerPage(startPointage: true),
      ),
    );
  }

  void _showPointageDialog() {
    showDialog(
      context: context,
      builder:
          (context) => BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
            child: AlertDialog(
              backgroundColor: Colors.white.withOpacity(0.9),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
                side: BorderSide(color: _glowBlue.withOpacity(0.5), width: 2),
              ),
              title: Text(
                'Démarrer le pointage',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: _darkBlue,
                  fontSize: 20,
                ),
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    'Confirmez pour commencer le scanning des produits.',
                    style: TextStyle(color: Colors.black87, fontSize: 16),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 20),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      _buildDialogOption(
                        icon: Icons.touch_app,
                        label: 'Bouton',
                        onTap: () {
                          Navigator.of(context).pop();
                          _navigateToScanner();
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Pointage démarré !'),
                              backgroundColor: Colors.green,
                            ),
                          );
                        },
                      ),
                      _buildDialogOption(
                        icon: Icons.fingerprint,
                        label: 'Empreinte',
                        onTap: _startPointageWithBiometrics,
                      ),
                    ],
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text(
                    'Annuler',
                    style: TextStyle(color: Colors.grey),
                  ),
                ),
              ],
            ),
          ),
    );
  }

  Widget _buildDialogOption({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: _primaryBlue.withOpacity(0.2),
              borderRadius: BorderRadius.circular(12),
              boxShadow: [
                BoxShadow(color: _glowBlue.withOpacity(0.3), blurRadius: 8),
              ],
            ),
            child: Icon(icon, color: _accentBlue, size: 36),
          ),
          const SizedBox(height: 8),
          Text(
            label,
            style: TextStyle(color: _darkBlue, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Text(
          'Bonjour, Scanner $_userName',
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            color: Colors.white,
            fontSize: 20,
            shadows: [
              Shadow(
                color: Colors.black38,
                blurRadius: 6,
                offset: Offset(0, 2),
              ),
            ],
          ),
        ),
        flexibleSpace: ClipRect(
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
            child: Container(color: _darkBlue.withOpacity(0.5)),
          ),
        ),
        actions: [
          IconButton(
            icon: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withOpacity(0.2),
                boxShadow: [
                  BoxShadow(color: _glowBlue.withOpacity(0.4), blurRadius: 10),
                ],
              ),
              child: const Icon(Icons.exit_to_app, color: Colors.white),
            ),
            onPressed: _logout,
            tooltip: 'Déconnexion',
          ),
        ],
      ),
      body: Stack(
        children: [
          Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Color(0xFF7FDBFF),
                  Color(0xFF0078D7),
                  Color(0xFF005A9E),
                ],
              ),
            ),
          ),
          SafeArea(
            child: Center(
              child: SingleChildScrollView(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    SizedBox(
                      width: MediaQuery.of(context).size.width * 0.8,
                      child: _buildGlassHeader(),
                    ),
                    const SizedBox(height: 24),
                    SizedBox(
                      width: MediaQuery.of(context).size.width * 0.8,
                      child: AnimatedBuilder(
                        animation: _scaleAnimation,
                        builder:
                            (context, child) => Transform.scale(
                              scale: _scaleAnimation.value,
                              child: child,
                            ),
                        child: _buildFeatureCard(
                          icon: Icons.qr_code_scanner,
                          title: 'Scanner d\'inventaire',
                          description:
                              'Scannez les produits et mettez à jour leurs emplacements',
                          onTap: () {
                            HapticFeedback.selectionClick();
                            _animationController.forward().then(
                              (_) => _animationController.reverse(),
                            );
                            _showPointageDialog();
                          },
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGlassHeader() {
    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
        child: Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.2),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: _glowBlue.withOpacity(0.3), width: 2),
            boxShadow: [
              BoxShadow(color: _glowBlue.withOpacity(0.15), blurRadius: 20),
            ],
          ),
          child: const Column(
            children: [
              Text(
                'Démarrez votre gestion d’inventaire',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                  shadows: [
                    Shadow(
                      color: Colors.black38,
                      blurRadius: 4,
                      offset: Offset(0, 2),
                    ),
                  ],
                ),
                textAlign: TextAlign.center,
              ),
              SizedBox(height: 10),
              Text(
                'Scannez les produits avec précision',
                style: TextStyle(fontSize: 16, color: Colors.white70),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFeatureCard({
    required IconData icon,
    required String title,
    required String description,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
          child: Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.2),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: _glowBlue.withOpacity(0.3), width: 2),
              boxShadow: [
                BoxShadow(color: _glowBlue.withOpacity(0.1), blurRadius: 15),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: _primaryBlue.withOpacity(0.3),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(icon, size: 32, color: _accentBlue),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Text(
                        title,
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Text(
                  description,
                  style: const TextStyle(fontSize: 16, color: Colors.white70),
                ),
                const SizedBox(height: 16),
                Align(
                  alignment: Alignment.centerRight,
                  child: Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: _primaryBlue.withOpacity(0.3),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.arrow_forward,
                      color: Colors.white70,
                      size: 20,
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
