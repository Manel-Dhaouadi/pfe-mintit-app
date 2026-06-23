import 'package:flutter/material.dart';
import 'package:my_carrefour/views/scanner_page.dart';
import 'package:my_carrefour/views/picker_page.dart';
import 'dart:math' as math;

class RoleSelectionPage extends StatefulWidget {
  const RoleSelectionPage({super.key});

  @override
  State<RoleSelectionPage> createState() => _RoleSelectionPageState();
}

class _RoleSelectionPageState extends State<RoleSelectionPage>
    with TickerProviderStateMixin {
  late PageController _pageController;
  int _currentPage = 0;
  final Color _primaryBlue = const Color(0xFF005A9E);
  late AnimationController _scannerAnimationController;
  late AnimationController _pickerAnimationController;

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
    _scannerAnimationController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(reverse: true);
    _pickerAnimationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2500),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _pageController.dispose();
    _scannerAnimationController.dispose();
    _pickerAnimationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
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
                stops: [0.0, 0.5, 1.0],
              ),
            ),
          ),
          Column(
            children: [
              SafeArea(
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Row(
                    children: [
                      const Spacer(),
                      TextButton(
                        onPressed:
                            () => Navigator.pushReplacementNamed(
                              context,
                              '/signin',
                            ),
                        child: const Text(
                          'Passer',
                          style: TextStyle(color: Colors.white, fontSize: 16),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8.0),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    for (var i = 0; i < 2; i++)
                      Container(
                        margin: const EdgeInsets.symmetric(horizontal: 4),
                        width: i == _currentPage ? 20 : 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color:
                              i == _currentPage
                                  ? Colors.white
                                  : Colors.white.withOpacity(0.3),
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                  ],
                ),
              ),
              Expanded(
                child: PageView(
                  controller: _pageController,
                  onPageChanged: (page) => setState(() => _currentPage = page),
                  children: [
                    _buildRolePage(
                      title: 'Scanner de produits',
                      description:
                          'Scannez les produits et ajoutez-les à la liste de ramassage facilement.',
                      illustration: _buildScannerAnimation(),
                      onProceed:
                          () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder:
                                  (_) => const ScannerPage(startPointage: true),
                            ),
                          ),
                    ),
                    _buildRolePage(
                      title: 'Ramassage de produits',
                      description:
                          'Visualisez et ramassez les produits selon leur emplacement dans l\'entrepôt.',
                      illustration: _buildPickerAnimation(),
                      onProceed:
                          () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder:
                                  (_) => const PickerPage(startPointage: true),
                            ),
                          ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(20.0),
                child: ElevatedButton(
                  onPressed: () {
                    if (_currentPage == 0) {
                      _pageController.animateToPage(
                        1,
                        duration: const Duration(milliseconds: 300),
                        curve: Curves.easeInOut,
                      );
                    } else {
                      Navigator.pushReplacementNamed(context, '/signin');
                    }
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: _primaryBlue,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(30),
                    ),
                    minimumSize: const Size(double.infinity, 50),
                    elevation: 5,
                    shadowColor: Colors.black.withOpacity(0.3),
                  ),
                  child: Text(
                    _currentPage == 0 ? 'Suivant' : 'Terminer',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildRolePage({
    required String title,
    required String description,
    required Widget illustration,
    required VoidCallback onProceed,
  }) {
    return Padding(
      padding: const EdgeInsets.all(20.0),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Expanded(child: illustration),
          const SizedBox(height: 30),
          Text(
            title,
            style: const TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 16),
          Text(
            description,
            style: TextStyle(
              fontSize: 16,
              color: Colors.white.withOpacity(0.9),
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 30),
        ],
      ),
    );
  }

  Widget _buildScannerAnimation() {
    return AnimatedBuilder(
      animation: _scannerAnimationController,
      builder: (context, _) {
        return Center(
          child: Container(
            width: 280,
            height: 280,
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.2),
              shape: BoxShape.circle,
            ),
            child: Stack(
              alignment: Alignment.center,
              children: [
                Container(
                  width: 160,
                  height: 220,
                  child: CustomPaint(
                    painter: EmployeePainter(color: Colors.white),
                  ),
                ),
                Positioned(
                  top: 100,
                  right: 70,
                  child: Transform.translate(
                    offset: Offset(
                      0,
                      15 *
                          math.sin(
                            _scannerAnimationController.value * math.pi * 2,
                          ),
                    ),
                    child: Container(
                      width: 60,
                      height: 40,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(5),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.2),
                            blurRadius: 5,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Icon(
                        Icons.qr_code_scanner,
                        color: _primaryBlue,
                        size: 24,
                      ),
                    ),
                  ),
                ),
                Positioned(
                  top: 120,
                  right: 50,
                  child: Transform.translate(
                    offset: Offset(
                      0,
                      15 *
                          math.sin(
                            _scannerAnimationController.value * math.pi * 2,
                          ),
                    ),
                    child: Container(width: 50, height: 2, color: Colors.white),
                  ),
                ),
                Positioned(
                  bottom: 80,
                  left: 70,
                  child: Container(
                    width: 50,
                    height: 50,
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.8),
                      borderRadius: BorderRadius.circular(5),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.2),
                          blurRadius: 5,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Icon(
                      Icons.inventory_2,
                      color: _primaryBlue,
                      size: 24,
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildPickerAnimation() {
    return AnimatedBuilder(
      animation: _pickerAnimationController,
      builder: (context, _) {
        return Center(
          child: Container(
            width: 280,
            height: 280,
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.2),
              shape: BoxShape.circle,
            ),
            child: Stack(
              alignment: Alignment.center,
              children: [
                Positioned(
                  right: 30,
                  child: Container(
                    width: 100,
                    height: 200,
                    child: CustomPaint(
                      painter: ShelfPainter(
                        color: Colors.white.withOpacity(0.7),
                      ),
                    ),
                  ),
                ),
                Positioned(
                  left: 70,
                  child: Container(
                    width: 140,
                    height: 200,
                    child: CustomPaint(
                      painter: EmployeePainter(color: Colors.white),
                    ),
                  ),
                ),
                Positioned(
                  bottom:
                      70 +
                      10 *
                          math.sin(
                            _pickerAnimationController.value * math.pi * 2,
                          ),
                  left: 100,
                  child: Container(
                    width: 50,
                    height: 40,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(5),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.2),
                          blurRadius: 5,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Icon(Icons.shopping_cart, color: _primaryBlue),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class EmployeePainter extends CustomPainter {
  final Color color;
  EmployeePainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paintStroke =
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5;
    final paintFill =
        Paint()
          ..color = color
          ..style = PaintingStyle.fill;

    canvas.drawCircle(
      Offset(size.width / 2, size.height * 0.2),
      size.width * 0.15,
      paintFill,
    );

    final bodyPath =
        Path()
          ..moveTo(size.width * 0.4, size.height * 0.3)
          ..lineTo(size.width * 0.35, size.height * 0.6)
          ..lineTo(size.width * 0.65, size.height * 0.6)
          ..lineTo(size.width * 0.6, size.height * 0.3)
          ..close();
    canvas.drawPath(bodyPath, paintFill);

    canvas.drawLine(
      Offset(size.width * 0.4, size.height * 0.6),
      Offset(size.width * 0.3, size.height * 0.9),
      paintStroke,
    );
    canvas.drawLine(
      Offset(size.width * 0.6, size.height * 0.6),
      Offset(size.width * 0.7, size.height * 0.9),
      paintStroke,
    );
    canvas.drawLine(
      Offset(size.width * 0.4, size.height * 0.4),
      Offset(size.width * 0.15, size.height * 0.5),
      paintStroke,
    );
    canvas.drawLine(
      Offset(size.width * 0.6, size.height * 0.4),
      Offset(size.width * 0.85, size.height * 0.5),
      paintStroke,
    );
  }

  @override
  bool shouldRepaint(EmployeePainter oldDelegate) => false;
}

class ShelfPainter extends CustomPainter {
  final Color color;
  ShelfPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint =
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5;

    canvas.drawRect(Rect.fromLTWH(0, 0, size.width, size.height), paint);

    for (var i = 1; i < 4; i++) {
      canvas.drawLine(
        Offset(0, size.height * i / 4),
        Offset(size.width, size.height * i / 4),
        paint,
      );
    }

    final productPaint = Paint()..color = color;
    for (var i = 0; i < 3; i++) {
      for (var j = 0; j < 2; j++) {
        canvas.drawRect(
          Rect.fromLTWH(
            size.width * (j * 0.4 + 0.15),
            size.height * (i * 0.25 + 0.05),
            size.width * 0.2,
            size.height * 0.15,
          ),
          productPaint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(ShelfPainter oldDelegate) => false;
}
