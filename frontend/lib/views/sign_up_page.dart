import 'package:flutter/material.dart';
import 'package:my_carrefour/controllers/user_controller.dart';
import 'package:my_carrefour/models/user.dart';

class SignUpPage extends StatefulWidget {
  const SignUpPage({super.key});

  @override
  State<SignUpPage> createState() => _SignUpPageState();
}

class _SignUpPageState extends State<SignUpPage> with TickerProviderStateMixin {
  final TextEditingController firstNameController = TextEditingController();
  final TextEditingController lastNameController = TextEditingController();
  final TextEditingController phoneController = TextEditingController();
  final TextEditingController emailController = TextEditingController();
  final TextEditingController matriculeController = TextEditingController();
  final TextEditingController passwordController = TextEditingController();

  final UserController userController = UserController();
  final _formKey = GlobalKey<FormState>();
  bool _isLoading = false;
  bool _obscurePassword = true;
  String? _selectedRole = 'scanner';

  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;

  final Color _primaryBlue = const Color(0xFF0063CF);
  final Color _textDark = const Color(0xFF333333);
  final Color _accentRed = const Color(0xFFD32F2F);

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );
    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeInOut),
    );
    _animationController.forward();
  }

  @override
  void dispose() {
    _animationController.dispose();
    firstNameController.dispose();
    lastNameController.dispose();
    phoneController.dispose();
    emailController.dispose();
    matriculeController.dispose();
    passwordController.dispose();
    super.dispose();
  }

  bool isValidEmail(String email) {
    return RegExp(
      r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$',
    ).hasMatch(email);
  }

  bool isValidPassword(String password) {
    return password.length >= 6;
  }

  bool isValidPhone(String phone) {
    return RegExp(r'^\+?[1-9]\d{1,14}$').hasMatch(phone);
  }

  Future<void> _register() async {
    if (_formKey.currentState!.validate()) {
      setState(() => _isLoading = true);

      try {
        User user = User(
          firstname: firstNameController.text.trim(),
          lastname: lastNameController.text.trim(),
          phone:
              phoneController.text.trim().isEmpty
                  ? null
                  : phoneController.text.trim(),
          email: emailController.text.trim(),
          matricule:
              matriculeController.text.trim().isEmpty
                  ? null
                  : matriculeController.text.trim(),
          password: passwordController.text.trim(),
          role: _selectedRole ?? 'scanner', 
        );

        bool success = await userController.register(user);

        if (success) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: const Text('Inscription réussie'),
              backgroundColor: _primaryBlue,
            ),
          );
          Navigator.pushReplacementNamed(context, '/signin');
        } else {
          _showErrorSnackBar('Erreur lors de l\'inscription');
        }
      } catch (e) {
        String errorMessage =
            e.toString().contains('409')
                ? 'Email ou matricule existe déjà'
                : 'Une erreur est survenue';
        _showErrorSnackBar(errorMessage);
      } finally {
        setState(() => _isLoading = false);
      }
    }
  }

  void _showErrorSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: _accentRed,
        margin: const EdgeInsets.all(8),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
    );
  }

  InputDecoration _buildInputDecoration(String hintText, {Widget? suffixIcon}) {
    return InputDecoration(
      hintText: hintText,
      filled: true,
      fillColor: Colors.grey[100],
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(20),
        borderSide: BorderSide.none,
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(20),
        borderSide: BorderSide(color: _primaryBlue, width: 1.5),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(20),
        borderSide: BorderSide(color: _accentRed, width: 1.5),
      ),
      suffixIcon: suffixIcon,
    );
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width * 0.85;

    return Scaffold(
      body: Stack(
        children: [
          Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Color(0xFF4FB3FF),
                  Color(0xFF0078D7),
                  Color(0xFF005A9E),
                ],
              ),
            ),
          ),
          SafeArea(
            child: Center(
              child: SingleChildScrollView(
                child: FadeTransition(
                  opacity: _fadeAnimation,
                  child: Container(
                    width: screenWidth,
                    margin: const EdgeInsets.all(16),
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.2),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Form(
                      key: _formKey,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Image.asset(
                            'assets/carrefour_logo.png',
                            height: 50,
                            errorBuilder:
                                (_, __, ___) => Icon(
                                  Icons.shopping_cart,
                                  size: 50,
                                  color: _primaryBlue,
                                ),
                          ),
                          const SizedBox(height: 16),
                          Text(
                            'Créer un compte',
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                              color: _textDark,
                            ),
                          ),
                          const SizedBox(height: 16),
                          TextFormField(
                            controller: firstNameController,
                            decoration: _buildInputDecoration('Prénom'),
                            validator:
                                (value) =>
                                    value?.isEmpty ?? true
                                        ? 'Veuillez entrer votre prénom'
                                        : null,
                          ),
                          const SizedBox(height: 12),
                          TextFormField(
                            controller: lastNameController,
                            decoration: _buildInputDecoration('Nom'),
                            validator:
                                (value) =>
                                    value?.isEmpty ?? true
                                        ? 'Veuillez entrer votre nom'
                                        : null,
                          ),
                          const SizedBox(height: 12),
                          TextFormField(
                            controller: phoneController,
                            keyboardType: TextInputType.phone,
                            decoration: _buildInputDecoration(
                              'Numéro de téléphone',
                            ),
                            validator:
                                (value) =>
                                    value != null &&
                                            value.isNotEmpty &&
                                            !isValidPhone(value)
                                        ? 'Numéro invalide'
                                        : null,
                          ),
                          const SizedBox(height: 12),
                          TextFormField(
                            controller: emailController,
                            keyboardType: TextInputType.emailAddress,
                            decoration: _buildInputDecoration('Email'),
                            validator:
                                (value) =>
                                    value?.isEmpty ?? true
                                        ? 'Veuillez entrer votre email'
                                        : !isValidEmail(value!)
                                        ? 'Email invalide'
                                        : null,
                          ),
                          const SizedBox(height: 12),
                          TextFormField(
                            controller: matriculeController,
                            decoration: _buildInputDecoration(
                              'Immatriculation',
                            ),
                          ),
                          const SizedBox(height: 12),
                          TextFormField(
                            controller: passwordController,
                            obscureText: _obscurePassword,
                            decoration: _buildInputDecoration(
                              'Mot de passe',
                              suffixIcon: IconButton(
                                icon: Icon(
                                  _obscurePassword
                                      ? Icons.visibility_off
                                      : Icons.visibility,
                                  color: Colors.grey,
                                ),
                                onPressed:
                                    () => setState(
                                      () =>
                                          _obscurePassword = !_obscurePassword,
                                    ),
                              ),
                            ),
                            validator:
                                (value) =>
                                    value?.isEmpty ?? true
                                        ? 'Veuillez entrer votre mot de passe'
                                        : !isValidPassword(value!)
                                        ? 'Mot de passe trop court (6 caractères min)'
                                        : null,
                          ),
                          const SizedBox(height: 12),
                          DropdownButtonFormField<String>(
                            value: _selectedRole,
                            decoration: _buildInputDecoration('Rôle'),
                            items: const [
                              DropdownMenuItem(
                                value: 'scanner',
                                child: Text('Scanner'),
                              ),
                              DropdownMenuItem(
                                value: 'picker',
                                child: Text('Picker'),
                              ),
                            ],
                            onChanged:
                                (value) =>
                                    setState(() => _selectedRole = value),
                            validator:
                                (value) =>
                                    value == null
                                        ? 'Veuillez sélectionner un rôle'
                                        : null,
                          ),
                          const SizedBox(height: 16),
                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton(
                              onPressed: _isLoading ? null : _register,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: _primaryBlue,
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(
                                  vertical: 12,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(20),
                                ),
                              ),
                              child:
                                  _isLoading
                                      ? const SizedBox(
                                        height: 20,
                                        width: 20,
                                        child: CircularProgressIndicator(
                                          color: Colors.white,
                                          strokeWidth: 2,
                                        ),
                                      )
                                      : const Text(
                                        'S\'inscrire',
                                        style: TextStyle(
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                            ),
                          ),
                          const SizedBox(height: 12),
                          TextButton(
                            onPressed:
                                () => Navigator.pushReplacementNamed(
                                  context,
                                  '/signin',
                                ),
                            child: Text(
                              'Se connecter',
                              style: TextStyle(
                                color: _primaryBlue,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
