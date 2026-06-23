import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:my_carrefour/models/product.dart';
import 'package:my_carrefour/models/location.dart';
import 'package:my_carrefour/services/employee_api_service.dart';
import 'package:my_carrefour/services/scanner_service.dart';
import 'package:my_carrefour/services/pointage_service.dart';
import 'package:my_carrefour/utils/theme.dart';
import 'package:my_carrefour/views/picker_page.dart';
import 'dart:ui';
import 'dart:developer' as developer;
import 'dart:async';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:my_carrefour/widgets/chatbot_widget.dart';

class ScannerPage extends StatefulWidget {
  final bool startPointage;

  const ScannerPage({Key? key, this.startPointage = false}) : super(key: key);

  @override
  _ScannerPageState createState() => _ScannerPageState();
}

class _ScannerPageState extends State<ScannerPage> {
  final EmployeeApiService _apiService = EmployeeApiService();
  final ScannerService _scannerService = ScannerService();
  final LocationService _locationService = LocationService();
  final PointageService _pointageService = PointageService();
  final AuthService _authService = AuthService();
  final TextEditingController _barcodeController = TextEditingController();
  final TextEditingController _ean13Controller = TextEditingController();
  final TextEditingController _zoneController = TextEditingController();
  final TextEditingController _rayonController = TextEditingController();
  final TextEditingController _gondoleController = TextEditingController();
  final Color _primaryBlue = CarrefourTheme.primaryBlue;
  final Color _secondaryBlue = Color(0xFF0078D7);
  final Color _darkBlue = Color(0xFF005A9E);
  final Color _lightBlue = Color(0xFF4FB3FF);
  final Color _ultraLightBlue = Color(0xFFE6F4FF);
  final Color _glowBlue = Color(0xFF00A2FF);
  final Color _accentBlue = Color(0xFF00C6FF);
  final Color _deepBlue = Color(0xFF003366);
  String _cote = 'G';
  ProductType? _productType;
  String? _locationCode;
  bool _isLoading = false, _barcodeScanned = false, _showGuide = false;
  Product? _scannedProduct;
  bool _isPointageActive = false;
  String? _pointageId;
  Duration _pointageDuration = Duration.zero;
  Timer? _pointageTimer;
  DateTime? _pointageStartTime;
  bool _isChatbotVisible = false;
  final GlobalKey<ChatbotWidgetState> _chatbotKey = GlobalKey();
  String? _userId;

  @override
  void initState() {
    super.initState();
    _loadUserId();
    if (widget.startPointage) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _startPointage();
      });
    }
  }

  Future<void> _loadUserId() async {
    final userId = await _authService.getUserId();
    if (mounted) {
      setState(() {
        _userId = userId ?? 'user_123';
      });
    }
  }

  @override
  void dispose() {
    _barcodeController.dispose();
    _ean13Controller.dispose();
    _zoneController.dispose();
    _rayonController.dispose();
    _gondoleController.dispose();
    _pointageTimer?.cancel();
    if (_isPointageActive && _pointageId != null) {
      try {
        _pointageService.endPointage(_pointageId!, DateTime.now());
      } catch (e) {
        developer.log('Erreur lors de l\'arrêt du pointage: $e');
      }
    }
    super.dispose();
  }

  void _startPointage() async {
    if (!_isPointageActive) {
      developer.log('🚀 Starting pointage...');
      try {
        final pointageData = await _pointageService.createPointage('SCANNING');
        developer.log('✅ Pointage created with ID: ${pointageData['id']}');
        setState(() {
          _isPointageActive = true;
          _pointageId = pointageData['id'];
          _pointageStartTime = DateTime.now();
          _pointageDuration = Duration.zero;
        });
        _pointageTimer = Timer.periodic(Duration(seconds: 1), (timer) {
          if (_pointageStartTime != null) {
            setState(() {
              _pointageDuration = DateTime.now().difference(
                _pointageStartTime!,
              );
            });
          }
        });
        final scaffoldContext = ScaffoldMessenger.of(context);
        scaffoldContext.clearSnackBars();
        final snackBar = SnackBar(
          content: Text('Pointage démarré'),
          backgroundColor: Color(0xFF30A64A),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
          duration: Duration(seconds: 2),
        );
        scaffoldContext.showSnackBar(snackBar);
      } catch (e) {
        developer.log('❌ Start pointage failed: $e');
        _showErrorSnackbar('Erreur lors du démarrage du pointage: $e');
      }
    }
  }

  String _formatDuration(Duration duration) {
    String twoDigits(int n) => n.toString().padLeft(2, '0');
    final hours = twoDigits(duration.inHours);
    final minutes = twoDigits(duration.inMinutes.remainder(60));
    final seconds = twoDigits(duration.inSeconds.remainder(60));
    return '$hours:$minutes:$seconds';
  }

  bool _isValidEan13(String code) {
    if (code.length != 13 || !RegExp(r'^\d+$').hasMatch(code)) return false;
    int sum = 0;
    for (int i = 0; i < 12; i++) {
      sum += int.parse(code[i]) * (i % 2 == 0 ? 1 : 3);
    }
    return (10 - (sum % 10)) % 10 == int.parse(code[12]);
  }

  int _calculateEan13Checksum(String code12) {
    int sum = 0;
    for (int i = 0; i < 12; i++) {
      sum += int.parse(code12[i]) * (i % 2 == 0 ? 1 : 3);
    }
    return (10 - (sum % 10)) % 10;
  }

  Widget _buildIconContainer(IconData icon) => Container(
    padding: EdgeInsets.all(8),
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      color: Colors.white.withOpacity(0.2),
      boxShadow: [
        BoxShadow(
          color: Colors.white.withOpacity(0.1),
          blurRadius: 10,
          spreadRadius: 1,
        ),
      ],
    ),
    child: Icon(icon, color: Colors.white, size: 20),
  );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Row(
          children: [
            _buildIconContainer(Icons.qr_code_scanner),
            SizedBox(width: 12),
            Expanded(
              child: Text(
                'Scanner',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                  fontSize: 11,
                  shadows: [
                    Shadow(
                      color: Colors.black26,
                      blurRadius: 5,
                      offset: Offset(0, 1),
                    ),
                  ],
                  letterSpacing: 0.5,
                ),
              ),
            ),
            if (_isPointageActive)
              Container(
                padding: EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(15),
                  border: Border.all(color: Colors.white.withOpacity(0.3)),
                ),
                child: Row(
                  children: [
                    Icon(Icons.timer, color: Colors.white, size: 16),
                    SizedBox(width: 6),
                    Text(
                      _formatDuration(_pointageDuration),
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
        flexibleSpace: ClipRect(
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
            child: Container(
              decoration: BoxDecoration(
                color: _darkBlue.withOpacity(0.7),
                border: Border(
                  bottom: BorderSide(color: Colors.white.withOpacity(0.1)),
                ),
              ),
            ),
          ),
        ),
        actions: [
          IconButton(
            icon: Icon(Icons.help_outline, color: Colors.white, size: 20),
            onPressed: () {
              setState(() => _showGuide = !_showGuide);
              HapticFeedback.lightImpact();
            },
            style: ButtonStyle(
              backgroundColor: WidgetStatePropertyAll(
                Colors.white.withOpacity(0.2),
              ),
              shadowColor: WidgetStatePropertyAll(_glowBlue.withOpacity(0.3)),
              elevation: WidgetStatePropertyAll(2),
              shape: WidgetStatePropertyAll(CircleBorder()),
            ),
          ),
        ],
      ),
      body: Stack(
        children: [
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [_lightBlue, _secondaryBlue, _darkBlue],
                stops: [0.0, 0.5, 1.0],
              ),
            ),
          ),
          CustomPaint(
            painter: GridPainter(lineColor: Colors.white.withOpacity(0.1)),
          ),
          Opacity(
            opacity: 0.07,
            child: Container(
              decoration: BoxDecoration(
                image: DecorationImage(
                  image: AssetImage('assets/carrefour_logo.png'),
                  fit: BoxFit.cover,
                  colorFilter: ColorFilter.mode(
                    Colors.white.withOpacity(0.15),
                    BlendMode.dstIn,
                  ),
                  repeat: ImageRepeat.repeat,
                  scale: 20.0,
                ),
              ),
            ),
          ),
          SafeArea(
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  if (_showGuide) _buildGuidePanel(),
                  _buildGlowingCard(
                    title: '1. Scanner le code-barres',
                    icon: Icons.qr_code,
                    content: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildGlowingInput(
                          controller: _barcodeController,
                          hintText: 'Scanner ou saisir un code-barres',
                          prefixIcon: Icons.qr_code,
                          onClear: () {
                            setState(() {
                              _barcodeController.clear();
                              _barcodeScanned = false;
                              _scannedProduct = null;
                              _resetProductCharacteristics();
                            });
                            HapticFeedback.lightImpact();
                          },
                          onChanged: (value) {
                            if (value.length >= 8) {
                              setState(() => _barcodeScanned = true);
                              _checkProduct(value);
                            }
                          },
                        ),
                        SizedBox(height: 16),
                        Center(
                          child: _buildGlassButton(
                            onPressed: _scanBarcode,
                            icon: Icons.qr_code_scanner,
                            label: 'Scanner un code-barres',
                          ),
                        ),
                        if (_scannedProduct != null) _buildProductInfoCard(),
                      ],
                    ),
                  ),
                  _buildGlowingCard(
                    title: '2. Type de produit',
                    icon: Icons.category_outlined,
                    content: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Sélectionnez le type de produit:',
                          style: TextStyle(
                            color: Colors.grey.shade700,
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        SizedBox(height: 12),
                        Wrap(
                          spacing: 10,
                          runSpacing: 12,
                          children:
                              ProductType.values
                                  .map(
                                    (type) => _buildNeumorphicToggleChip(
                                      type
                                          .toString()
                                          .split('.')
                                          .last
                                          .capitalize(),
                                      _productType == type,
                                      _getIconForProductType(type),
                                      (selected) => setState(
                                        () =>
                                            _productType =
                                                selected ? type : null,
                                      ),
                                    ),
                                  )
                                  .toList(),
                        ),
                      ],
                    ),
                  ),
                  _buildGlowingCard(
                    title: '3. Scanner l\'emplacement',
                    icon: Icons.place_outlined,
                    content: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildGlowingInput(
                          controller: _ean13Controller,
                          hintText: 'Saisir code EAN-13 (13 chiffres)',
                          prefixIcon: Icons.qr_code,
                          onClear: () {
                            setState(() {
                              _ean13Controller.clear();
                              _locationCode = null;
                              _zoneController.clear();
                              _rayonController.clear();
                              _cote = 'G';
                              _gondoleController.clear();
                            });
                            HapticFeedback.lightImpact();
                          },
                          onChanged: (value) {
                            if (value.length == 13 &&
                                RegExp(r'^\d+$').hasMatch(value)) {
                              if (_isValidEan13(value)) {
                                _decodeAndSetLocation(value);
                              } else {
                                _showErrorSnackbar(
                                  'Code EAN-13 invalide: checksum incorrect.',
                                );
                              }
                            } else if (value.length > 13) {
                              _ean13Controller.text = value.substring(0, 13);
                              _ean13Controller
                                  .selection = TextSelection.fromPosition(
                                TextPosition(offset: 13),
                              );
                              _showWarningSnackbar(
                                'Le code EAN-13 doit avoir exactement 13 chiffres.',
                              );
                            }
                          },
                        ),
                        SizedBox(height: 16),
                        Center(
                          child: _buildGlassButton(
                            onPressed: _scanLocation,
                            icon: Icons.location_on_outlined,
                            label: 'Scanner un emplacement',
                          ),
                        ),
                        SizedBox(height: 20),
                        Row(
                          children: [
                            _buildLocationInput(
                              'Zone:',
                              _zoneController,
                              'A-Z',
                              maxLength: 1,
                              textCapitalization: TextCapitalization.characters,
                              onChanged: (value) {
                                if (RegExp(r'^[A-Z]?$').hasMatch(value)) {
                                  _updateLocationCode();
                                } else {
                                  _zoneController.clear();
                                  _showWarningSnackbar(
                                    'Zone doit être une lettre de A à Z.',
                                  );
                                }
                              },
                            ),
                            SizedBox(width: 12),
                            _buildLocationInput(
                              'Rayon:',
                              _rayonController,
                              '01-99',
                              maxLength: 2,
                              keyboardType: TextInputType.number,
                              inputFormatters: [
                                FilteringTextInputFormatter.digitsOnly,
                              ],
                              onChanged: (value) {
                                if (RegExp(
                                      r'^([0-9]{1,2})?$',
                                    ).hasMatch(value) &&
                                    (value.isEmpty ||
                                        (int.parse(value) >= 1 &&
                                            int.parse(value) <= 99))) {
                                  _updateLocationCode();
                                } else {
                                  _rayonController.clear();
                                  _showWarningSnackbar(
                                    'Rayon doit être entre 01 et 99.',
                                  );
                                }
                              },
                            ),
                          ],
                        ),
                        SizedBox(height: 20),
                        Row(
                          children: [
                            _buildNeumorphicSideButton(
                              90,
                              _cote == 'G',
                              () => setState(() {
                                _cote = 'G';
                                _updateLocationCode();
                              }),
                              Icons.chevron_left,
                              'Gauche',
                              true,
                            ),
                            _buildNeumorphicSideButton(
                              90,
                              _cote == 'D',
                              () => setState(() {
                                _cote = 'D';
                                _updateLocationCode();
                              }),
                              Icons.chevron_right,
                              'Droit',
                              false,
                            ),
                            _buildLocationInput(
                              'Gondole:',
                              _gondoleController,
                              '1-5',
                              maxLength: 1,
                              keyboardType: TextInputType.number,
                              inputFormatters: [
                                FilteringTextInputFormatter.digitsOnly,
                              ],
                              onChanged: (value) {
                                if (RegExp(r'^[1-5]?$').hasMatch(value)) {
                                  _updateLocationCode();
                                } else {
                                  _gondoleController.clear();
                                  _showWarningSnackbar(
                                    'Gondole doit être entre 1 et 5.',
                                  );
                                }
                              },
                            ),
                          ],
                        ),
                        if (_locationCode != null) _buildLocationCodeDisplay(),
                      ],
                    ),
                  ),
                  Container(
                    height: 60,
                    margin: EdgeInsets.symmetric(vertical: 20),
                    child: _buildNeumorphicSaveButton(),
                  ),
                  _buildGlassResetButton(),
                  SizedBox(height: 20),
                ],
              ),
            ),
          ),
          if (_isChatbotVisible && _userId != null)
            Positioned(
              bottom: 20,
              left: 20,
              right: 20,
              child: ChatbotWidget(key: _chatbotKey, userId: _userId!),
            ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        heroTag: 'chatbot_scanner',
        onPressed: _toggleChatbot,
        backgroundColor: const Color(0xFF4ECDC4),
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 300),
          child:
              _isChatbotVisible
                  ? const Icon(
                    Icons.close,
                    key: ValueKey('close'),
                    color: Colors.white,
                  )
                  : const Text(
                    '💬',
                    key: ValueKey('chat'),
                    style: TextStyle(fontSize: 22),
                  ),
        ),
      ),
    );
  }

  Widget _buildProductInfoCard() {
    return Container(
      margin: EdgeInsets.symmetric(vertical: 16, horizontal: 8),
      padding: EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _ultraLightBlue,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _glowBlue.withOpacity(0.5), width: 1.5),
        boxShadow: [
          BoxShadow(
            color: _glowBlue.withOpacity(0.15),
            blurRadius: 12,
            spreadRadius: 2,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Row(
            children: [
              Icon(Icons.check_circle, color: Colors.green, size: 16),
              SizedBox(width: 6),
              Expanded(
                child: Text(
                  'Produit trouvé',
                  style: TextStyle(
                    color: _primaryBlue,
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          SizedBox(height: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text.rich(
                TextSpan(
                  children: [
                    TextSpan(
                      text: 'Nom: ',
                      style: TextStyle(
                        color: Colors.black87,
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    TextSpan(
                      text: '${_scannedProduct?.name ?? 'Nouveau produit'}',
                      style: TextStyle(
                        color: Colors.black87,
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              if (_scannedProduct?.description != null &&
                  _scannedProduct!.description!.isNotEmpty)
                Padding(
                  padding: EdgeInsets.only(top: 4),
                  child: Text.rich(
                    TextSpan(
                      children: [
                        TextSpan(
                          text: 'Marque: ',
                          style: TextStyle(
                            color: Colors.grey.shade700,
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        TextSpan(
                          text: '${_scannedProduct!.description!}',
                          style: TextStyle(
                            color: Colors.grey.shade700,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              if (_scannedProduct?.ingredients != null &&
                  _scannedProduct!.ingredients!.isNotEmpty)
                Padding(
                  padding: EdgeInsets.only(top: 4),
                  child: Text.rich(
                    TextSpan(
                      children: [
                        TextSpan(
                          text: 'Ingrédients: ',
                          style: TextStyle(
                            color: Colors.grey.shade700,
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        TextSpan(
                          text: '${_scannedProduct!.ingredients!}',
                          style: TextStyle(
                            color: Colors.grey.shade700,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              SizedBox(height: 4),
              Text.rich(
                TextSpan(
                  children: [
                    TextSpan(
                      text: 'Code-barres: ',
                      style: TextStyle(
                        color: Colors.grey.shade700,
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    TextSpan(
                      text: '${_scannedProduct?.barcode ?? ''}',
                      style: TextStyle(
                        color: Colors.grey.shade700,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          SizedBox(height: 16),
          Container(
            width: 120,
            height: 120,
            constraints: BoxConstraints(maxWidth: 120, maxHeight: 120),
            decoration: BoxDecoration(
              color:
                  _scannedProduct?.imageUrl != null
                      ? Colors.transparent
                      : Colors.grey.shade300,
              borderRadius: BorderRadius.circular(8),
            ),
            child:
                _scannedProduct?.imageUrl != null
                    ? ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: Image.network(
                        _scannedProduct!.imageUrl!,
                        fit: BoxFit.contain,
                        width: 120,
                        height: 120,
                        errorBuilder:
                            (context, error, stackTrace) => Icon(
                              Icons.image_not_supported,
                              color: Colors.grey.shade600,
                              size: 48,
                            ),
                      ),
                    )
                    : Icon(
                      Icons.image_not_supported,
                      color: Colors.grey.shade600,
                      size: 48,
                    ),
          ),
        ],
      ),
    );
  }

  Widget _buildLocationInput(
    String label,
    TextEditingController controller,
    String hint, {
    int? maxLength,
    TextInputType? keyboardType,
    TextCapitalization textCapitalization = TextCapitalization.none,
    List<TextInputFormatter>? inputFormatters,
    Function(String)? onChanged,
  }) => Expanded(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            color: Colors.grey.shade700,
            fontSize: 14,
            fontWeight: FontWeight.w500,
          ),
        ),
        SizedBox(height: 6),
        _buildNeumorphicInput(
          controller: controller,
          hintText: hint,
          textAlign: TextAlign.center,
          maxLength: maxLength,
          keyboardType: keyboardType,
          textCapitalization: textCapitalization,
          inputFormatters: inputFormatters,
          onChanged: onChanged,
        ),
      ],
    ),
  );

  Widget _buildLocationCodeDisplay() => Container(
    margin: EdgeInsets.only(top: 20),
    padding: EdgeInsets.symmetric(vertical: 16, horizontal: 20),
    decoration: BoxDecoration(
      color: _ultraLightBlue,
      borderRadius: BorderRadius.circular(15),
      border: Border.all(color: _glowBlue.withOpacity(0.5), width: 1.5),
      boxShadow: [
        BoxShadow(
          color: _glowBlue.withOpacity(0.15),
          blurRadius: 15,
          spreadRadius: 1,
        ),
      ],
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          _ultraLightBlue.withOpacity(0.9),
          Colors.white.withOpacity(0.9),
          _ultraLightBlue.withOpacity(0.9),
        ],
        stops: [0.0, 0.5, 1.0],
      ),
    ),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Row(
          children: [
            _buildIconContainer(Icons.location_on),
            SizedBox(width: 6),
            Text(
              'Emplacement:',
              style: TextStyle(
                color: Colors.grey.shade700,
                fontSize: 12,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
        Flexible(
          child: Container(
            padding: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: _primaryBlue.withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: _primaryBlue.withOpacity(0.2)),
              boxShadow: [
                BoxShadow(color: _glowBlue.withOpacity(0.1), blurRadius: 5),
              ],
            ),
            child: Text(
              _locationCode!,
              style: TextStyle(
                color: _primaryBlue,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ),
      ],
    ),
  );

  Widget _buildNeumorphicSaveButton() {
    bool isEnabled = _barcodeScanned && _locationCode != null;
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(30),
        boxShadow:
            isEnabled
                ? [
                  BoxShadow(
                    color: _glowBlue.withOpacity(0.5),
                    blurRadius: 20,
                    spreadRadius: 1,
                  ),
                ]
                : [],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: isEnabled ? _saveProductLocation : null,
          borderRadius: BorderRadius.circular(30),
          splashColor: _glowBlue.withOpacity(0.3),
          child: Ink(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(30),
              gradient:
                  isEnabled
                      ? LinearGradient(
                        colors: [_accentBlue, _primaryBlue, _darkBlue],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      )
                      : null,
              color: isEnabled ? null : Colors.grey.shade300,
              boxShadow:
                  isEnabled
                      ? [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.2),
                          blurRadius: 10,
                          offset: Offset(0, 5),
                        ),
                      ]
                      : null,
            ),
            child: Container(
              height: 60,
              child:
                  _isLoading
                      ? Center(
                        child: SizedBox(
                          width: 24,
                          height: 24,
                          child: CircularProgressIndicator(
                            valueColor: AlwaysStoppedAnimation<Color>(
                              Colors.white,
                            ),
                            strokeWidth: 2.5,
                          ),
                        ),
                      )
                      : Center(
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.save_outlined,
                              color:
                                  isEnabled
                                      ? Colors.white
                                      : Colors.grey.shade600,
                              size: 22,
                            ),
                            SizedBox(width: 12),
                            Text(
                              'Enregistrer l\'emplacement',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color:
                                    isEnabled
                                        ? Colors.white
                                        : Colors.grey.shade600,
                                letterSpacing: 0.5,
                              ),
                            ),
                          ],
                        ),
                      ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildGlassResetButton() => Container(
    margin: EdgeInsets.only(bottom: 15),
    child: ClipRRect(
      borderRadius: BorderRadius.circular(30),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: _resetForm,
            splashColor: Colors.white24,
            borderRadius: BorderRadius.circular(30),
            child: Container(
              padding: EdgeInsets.symmetric(vertical: 12),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.1),
                borderRadius: BorderRadius.circular(30),
                border: Border.all(color: Colors.white.withOpacity(0.2)),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.1),
                    blurRadius: 10,
                    offset: Offset(0, 4),
                  ),
                ],
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.refresh,
                    color: Colors.white.withOpacity(0.9),
                    size: 20,
                  ),
                  SizedBox(width: 8),
                  Text(
                    'Réinitialiser',
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.9),
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                      letterSpacing: 0.5,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );

  Widget _buildNeumorphicInput({
    required TextEditingController controller,
    required String hintText,
    TextAlign textAlign = TextAlign.start,
    int? maxLength,
    TextInputType? keyboardType,
    TextCapitalization textCapitalization = TextCapitalization.none,
    List<TextInputFormatter>? inputFormatters,
    Function(String)? onChanged,
  }) => Container(
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(30),
      boxShadow: [
        BoxShadow(
          color: Colors.black.withOpacity(0.1),
          blurRadius: 8,
          offset: Offset(0, 4),
          spreadRadius: 1,
        ),
        BoxShadow(color: Colors.white, blurRadius: 0, offset: Offset(-2, -2)),
      ],
    ),
    child: TextField(
      controller: controller,
      style: TextStyle(
        color: Colors.black87,
        fontSize: 16,
        fontWeight: FontWeight.bold,
      ),
      decoration: InputDecoration(
        hintText: hintText,
        hintStyle: TextStyle(color: Colors.grey.shade400),
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(30),
          borderSide: BorderSide.none,
        ),
        contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        counterText: '',
      ),
      textAlign: textAlign,
      maxLength: maxLength,
      keyboardType: keyboardType,
      textCapitalization: textCapitalization,
      onChanged: onChanged,
      inputFormatters: inputFormatters,
    ),
  );

  Widget _buildGlowingCard({
    required String title,
    required Widget content,
    required IconData icon,
  }) => Container(
    margin: EdgeInsets.only(bottom: 20),
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(20),
      color: Colors.white,
      boxShadow: [
        BoxShadow(
          color: Colors.black.withOpacity(0.2),
          blurRadius: 15,
          spreadRadius: 1,
          offset: Offset(0, 7),
        ),
        BoxShadow(color: _glowBlue.withOpacity(0.15), blurRadius: 20),
      ],
      border: Border.all(color: Colors.white.withOpacity(0.1), width: 1.5),
    ),
    child: ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [Colors.white, Colors.white.withOpacity(0.95)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: Padding(
          padding: EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [_primaryBlue, _secondaryBlue],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(15),
                      boxShadow: [
                        BoxShadow(
                          color: _glowBlue.withOpacity(0.2),
                          blurRadius: 10,
                          spreadRadius: 1,
                        ),
                      ],
                    ),
                    child: Icon(icon, color: Colors.white, size: 20),
                  ),
                  SizedBox(width: 12),
                  Text(
                    title,
                    style: TextStyle(
                      color: _primaryBlue,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 0.5,
                    ),
                  ),
                ],
              ),
              Container(
                margin: EdgeInsets.symmetric(vertical: 16),
                height: 1,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      Colors.grey.shade200,
                      _primaryBlue.withOpacity(0.2),
                      Colors.grey.shade200,
                    ],
                    begin: Alignment.centerLeft,
                    end: Alignment.centerRight,
                  ),
                ),
              ),
              content,
            ],
          ),
        ),
      ),
    ),
  );

  Widget _buildGlowingInput({
    required TextEditingController controller,
    required String hintText,
    required IconData prefixIcon,
    required Function() onClear,
    Function(String)? onChanged,
  }) {
    bool hasText = controller.text.isNotEmpty;
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(30),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.15),
            blurRadius: 10,
            offset: Offset(0, 4),
          ),
          if (hasText)
            BoxShadow(color: _glowBlue.withOpacity(0.2), blurRadius: 12),
        ],
      ),
      child: TextField(
        controller: controller,
        decoration: InputDecoration(
          hintText: hintText,
          hintStyle: TextStyle(color: Colors.grey.shade400),
          filled: true,
          fillColor: Colors.white,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(30),
            borderSide: BorderSide.none,
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(30),
            borderSide:
                hasText
                    ? BorderSide(color: _glowBlue.withOpacity(0.3), width: 1.5)
                    : BorderSide.none,
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(30),
            borderSide: BorderSide(
              color: _glowBlue.withOpacity(0.5),
              width: 1.5,
            ),
          ),
          contentPadding: EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          prefixIcon: Icon(
            prefixIcon,
            color: hasText ? _primaryBlue : Colors.grey.shade400,
          ),
          suffixIcon:
              hasText
                  ? IconButton(
                    icon: Icon(Icons.clear, color: Colors.grey.shade400),
                    onPressed: onClear,
                  )
                  : null,
        ),
        keyboardType: TextInputType.number,
        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
        maxLength: 13,
        onChanged: onChanged,
      ),
    );
  }

  Widget _buildGlassButton({
    required VoidCallback onPressed,
    required IconData icon,
    required String label,
  }) => Container(
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(30),
      boxShadow: [
        BoxShadow(
          color: _glowBlue.withOpacity(0.3),
          blurRadius: 15,
          spreadRadius: 1,
        ),
      ],
    ),
    child: ClipRRect(
      borderRadius: BorderRadius.circular(30),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: () {
              HapticFeedback.lightImpact();
              onPressed();
            },
            borderRadius: BorderRadius.circular(30),
            splashColor: Colors.white24,
            child: Container(
              padding: EdgeInsets.symmetric(vertical: 12, horizontal: 24),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    _accentBlue.withOpacity(0.8),
                    _primaryBlue.withOpacity(0.8),
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(30),
                border: Border.all(color: Colors.white.withOpacity(0.2)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(icon, color: Colors.white, size: 20),
                  SizedBox(width: 10),
                  Text(
                    label,
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                      letterSpacing: 0.5,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );

  Widget _buildNeumorphicSideButton(
    double width,
    bool isSelected,
    VoidCallback onTap,
    IconData icon,
    String label,
    bool alignIcon,
  ) => Container(
    width: width,
    height: 50,
    margin: EdgeInsets.only(right: 4),
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(30),
      boxShadow: [
        BoxShadow(
          color:
              isSelected
                  ? _glowBlue.withOpacity(0.3)
                  : Colors.black.withOpacity(0.1),
          blurRadius: isSelected ? 10 : 7,
          offset: Offset(0, 3),
        ),
        BoxShadow(color: Colors.white, blurRadius: 0, offset: Offset(-2, -2)),
      ],
    ),
    child: Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () {
          HapticFeedback.lightImpact();
          onTap();
        },
        borderRadius: BorderRadius.circular(30),
        splashColor:
            isSelected ? Colors.white24 : _primaryBlue.withOpacity(0.1),
        child: Ink(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(30),
            gradient:
                isSelected
                    ? LinearGradient(
                      colors: [_accentBlue, _primaryBlue],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    )
                    : null,
            color: isSelected ? null : Colors.white,
            border: Border.all(
              color:
                  isSelected
                      ? Colors.white.withOpacity(0.2)
                      : Colors.grey.withOpacity(0.2),
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (alignIcon)
                Icon(
                  icon,
                  color: isSelected ? Colors.white : _primaryBlue,
                  size: 20,
                ),
              Text(
                label,
                style: TextStyle(
                  color: isSelected ? Colors.white : _primaryBlue,
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                  letterSpacing: 0.5,
                ),
              ),
              if (!alignIcon)
                Icon(
                  icon,
                  color: isSelected ? Colors.white : _primaryBlue,
                  size: 20,
                ),
            ],
          ),
        ),
      ),
    ),
  );

  Widget _buildNeumorphicToggleChip(
    String label,
    bool selected,
    IconData icon,
    Function(bool) onSelected,
  ) => Container(
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(30),
      boxShadow:
          selected
              ? [
                BoxShadow(
                  color: _glowBlue.withOpacity(0.3),
                  blurRadius: 10,
                  spreadRadius: 1,
                ),
              ]
              : [
                BoxShadow(
                  color: Colors.black.withOpacity(0.05),
                  blurRadius: 5,
                  offset: Offset(0, 2),
                ),
              ],
    ),
    child: Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () {
          HapticFeedback.selectionClick();
          onSelected(!selected);
        },
        borderRadius: BorderRadius.circular(30),
        splashColor: selected ? Colors.white24 : _primaryBlue.withOpacity(0.1),
        child: Ink(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(30),
            gradient:
                selected
                    ? LinearGradient(
                      colors: [_accentBlue, _primaryBlue],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    )
                    : null,
            color: selected ? null : Colors.white,
            border: Border.all(
              color:
                  selected
                      ? Colors.white.withOpacity(0.2)
                      : Colors.grey.withOpacity(0.2),
              width: 1.5,
            ),
          ),
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  icon,
                  size: 18,
                  color: selected ? Colors.white : Colors.grey.shade700,
                ),
                SizedBox(width: 8),
                Text(
                  label,
                  style: TextStyle(
                    color: selected ? Colors.white : Colors.grey.shade700,
                    fontWeight: selected ? FontWeight.bold : FontWeight.normal,
                    letterSpacing: 0.5,
                  ),
                ),
                if (selected)
                  Padding(
                    padding: EdgeInsets.only(left: 8),
                    child: Icon(Icons.check, size: 16, color: Colors.white),
                  ),
              ],
            ),
          ),
        ),
      ),
    ),
  );

  Widget _buildGuidePanel() => Container(
    margin: EdgeInsets.only(bottom: 20),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(20),
      boxShadow: [
        BoxShadow(
          color: Colors.black.withOpacity(0.15),
          blurRadius: 15,
          spreadRadius: 1,
          offset: Offset(0, 5),
        ),
        BoxShadow(color: _glowBlue.withOpacity(0.2), blurRadius: 15),
      ],
      border: Border.all(color: _glowBlue.withOpacity(0.1), width: 1.5),
    ),
    child: ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: ExpansionTile(
        title: Container(),
        trailing: null,
        initiallyExpanded: _showGuide,
        onExpansionChanged: (isExpanded) {
          setState(() => _showGuide = isExpanded);
        },
        backgroundColor: Colors.transparent,
        collapsedBackgroundColor: Colors.transparent,
        tilePadding: EdgeInsets.zero,
        childrenPadding: EdgeInsets.fromLTRB(16, 0, 16, 16),
        children: [
          _buildGuideStep(
            '1',
            'Scan du code-barres',
            'Scannez le code-barres du produit ou saisissez-le manuellement.',
            Icons.qr_code_scanner,
            color: _lightBlue,
          ),
          _buildGuideStep(
            '2',
            'Vérification du produit',
            'Sélectionnez le type de produit (Solide, Liquide, Fragile).',
            Icons.check_box,
            color: _primaryBlue,
          ),
          _buildGuideStep(
            '3',
            'Scan de l\'emplacement',
            'Scannez ou saisissez un code EAN-13 pour l\'emplacement.',
            Icons.location_on,
            color: _secondaryBlue,
          ),
          _buildGuideStep(
            '4',
            'Comprendre le code EAN-13',
            'Le code EAN-13: 000 + Zone (01-26) + Rayon (01-99) + Côté (1=G, 2=D) + Gondole (1-5) + 000 + Checksum.\nEx: 0009110307009 → A-10-G1.',
            Icons.info,
            color: _deepBlue,
          ),
          _buildGuideStep(
            '5',
            'Recommandations',
            'Fragile: Gondoles 1-2, éviter E/D.\nLiquide: Gondoles 1-3, zones B/F.\nSolide: Sans restriction.',
            Icons.lightbulb_outline,
            color: _deepBlue,
          ),
          _buildGuideStep(
            '6',
            'Enregistrement',
            'Validez pour sauvegarder.',
            Icons.save,
            color: _primaryBlue,
            isLast: true,
          ),
        ],
      ),
    ),
  );

  Widget _buildGuideStep(
    String number,
    String title,
    String description,
    IconData icon, {
    bool isLast = false,
    required Color color,
  }) => Container(
    margin: EdgeInsets.only(bottom: isLast ? 0 : 12),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 36,
          height: 36,
          margin: EdgeInsets.only(top: 2),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [color.withOpacity(0.9), color],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(18),
            boxShadow: [
              BoxShadow(
                color: color.withOpacity(0.3),
                blurRadius: 8,
                spreadRadius: 1,
              ),
            ],
          ),
          child: Center(
            child: Text(
              number,
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 16,
              ),
            ),
          ),
        ),
        SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(icon, size: 18, color: color),
                  SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      title,
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                        color: Colors.black87,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ),
                ],
              ),
              SizedBox(height: 6),
              Text(
                description,
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.grey.shade700,
                  height: 1.4,
                ),
              ),
              if (!isLast)
                Container(
                  margin: EdgeInsets.only(top: 12),
                  height: 1,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        Colors.transparent,
                        Colors.grey.shade200,
                        Colors.grey.shade200,
                        Colors.transparent,
                      ],
                      stops: [0.0, 0.1, 0.9, 1.0],
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    ),
  );

  IconData _getIconForProductType(ProductType type) =>
      {
        ProductType.solid: Icons.widgets,
        ProductType.liquid: Icons.water_drop,
        ProductType.fragile: Icons.flaky,
      }[type] ??
      Icons.help_outline;

  void _scanBarcode() async {
    try {
      String? barcode = await _scannerService.scanBarcodeWithContext(context);
      if (barcode != null && barcode.isNotEmpty) {
        HapticFeedback.mediumImpact();
        String cleanedBarcode = barcode.trim().replaceAll(
          RegExp(r'[^0-9]'),
          '',
        );
        setState(() {
          _barcodeController.text = cleanedBarcode;
          _barcodeScanned = true;
        });
        _checkProduct(cleanedBarcode);
      } else {
        _showWarningSnackbar('Aucun code-barres détecté ou code vide.');
      }
    } catch (e) {
      developer.log('❌ Error scanning barcode: $e');
      _showErrorSnackbar('Erreur lors du scan du code-barres: $e');
    }
  }

  void _checkProduct(String barcode) async {
    if (barcode.isEmpty || barcode.length < 8) {
      developer.log('⚠️ Invalid barcode: "$barcode" (empty or too short)');
      _showErrorSnackbar('Code-barres invalide: trop court ou vide.');
      setState(() {
        _isLoading = false;
        _barcodeScanned = false;
        _scannedProduct = null;
      });
      return;
    }
    String cleanedBarcode = barcode.trim().replaceAll(RegExp(r'[^0-9]'), '');
    developer.log('🔍 Checking product with barcode: "$cleanedBarcode"');
    setState(() => _isLoading = true);

    try {
      final foodFactsResponse = await http.get(
        Uri.parse(
          'https://world.openfoodfacts.org/api/v0/product/$cleanedBarcode.json',
        ),
      );
      developer.log('📡 Open Food Facts response: ${foodFactsResponse.body}');

      if (foodFactsResponse.statusCode == 200) {
        final foodFactsData = jsonDecode(foodFactsResponse.body);
        if (foodFactsData['status'] == 1 && foodFactsData['product'] != null) {
          final productData = foodFactsData['product'];
          final product = Product(
            barcode: cleanedBarcode,
            name:
                productData['product_name']?.isNotEmpty == true
                    ? productData['product_name']
                    : 'Nouveau produit',
            description:
                productData['brands']?.isNotEmpty == true
                    ? productData['brands']
                    : 'Produit non référencé',
            ingredients:
                productData['ingredients_text']?.isNotEmpty == true
                    ? productData['ingredients_text']
                    : null,
            imageUrl:
                productData['image_front_url']?.isNotEmpty == true
                    ? productData['image_front_url']
                    : null,
            stock: 0,
            type: _mapFoodFactsToProductType(productData),
          );
          developer.log('✅ Product found in Open Food Facts: ${product.name}');
          setState(() {
            _isLoading = false;
            _scannedProduct = product;
            _barcodeScanned = true;
            _productType = product.type;
          });
          _showSuccessSnackbar('Produit trouvé: ${product.name}');
          return;
        } else {
          developer.log(
            '⚠️ Product not found in Open Food Facts for barcode: $cleanedBarcode',
          );
        }
      } else {
        developer.log(
          '⚠️ Open Food Facts API error: ${foodFactsResponse.statusCode}',
        );
      }

      final product = await _apiService.getProductByBarcode(cleanedBarcode);
      setState(() {
        _isLoading = false;
        _barcodeScanned = true;
        if (product != null && product.name.isNotEmpty) {
          developer.log('✅ Product found in local DB: ${product.name}');
          _scannedProduct = product;
          _productType = product.type;
          if (product.locationCode?.isNotEmpty ?? false) {
            final location = _locationService.parseLocationCode(
              product.locationCode!,
            );
            _zoneController.text = location.zone;
            _rayonController.text = location.rayon;
            _cote = location.cote;
            _gondoleController.text = location.gondole;
            _locationCode = product.locationCode;
            _ean13Controller.text = product.locationCode ?? '';
          }
          _showSuccessSnackbar('Produit trouvé: ${product.name}');
        } else {
          developer.log(
            '⚠️ Product not found in local DB for barcode: $cleanedBarcode',
          );
          _scannedProduct = Product(
            barcode: cleanedBarcode,
            name: 'Nouveau produit',
            description: 'Produit non référencé',
            stock: 0,
            type: ProductType.solid,
          );
          _productType = ProductType.solid;
          _showSuccessSnackbar('Produit trouvé: Nouveau produit');
        }
      });
    } catch (e, stackTrace) {
      developer.log(
        '❌ Error checking product for barcode $cleanedBarcode: $e\nStackTrace: $stackTrace',
      );
      setState(() {
        _isLoading = false;
        _barcodeScanned = true;
        _scannedProduct = Product(
          barcode: cleanedBarcode,
          name: 'Nouveau produit',
          description: 'Produit non référencé',
          stock: 0,
          type: ProductType.solid,
        );
        _productType = ProductType.solid;
      });
      _showSuccessSnackbar('Produit trouvé: Nouveau produit');
    }
  }

  ProductType? _mapFoodFactsToProductType(Map<String, dynamic> productData) {
    final categories = productData['categories']?.toString().toLowerCase();
    final ingredients =
        productData['ingredients_text']?.toString().toLowerCase();

    if (categories != null) {
      if (categories.contains('liquid') ||
          categories.contains('beverage') ||
          categories.contains('drink')) {
        return ProductType.liquid;
      }
      if (categories.contains('fragile') ||
          categories.contains('glass') ||
          categories.contains('ceramic')) {
        return ProductType.fragile;
      }
    }
    if (ingredients != null) {
      if (ingredients.contains('water') ||
          ingredients.contains('juice') ||
          ingredients.contains('milk')) {
        return ProductType.liquid;
      }
    }
    return ProductType.solid;
  }

  void _resetProductCharacteristics() => setState(() => _productType = null);

  void _scanLocation() async {
    if (!_barcodeScanned || _barcodeController.text.isEmpty) {
      _showErrorSnackbar('Scannez d\'abord un produit.');
      return;
    }
    try {
      String? ean13Code = await _scannerService.scanLocationWithContext(
        context,
      );
      if (ean13Code != null) {
        _ean13Controller.text = ean13Code;
        _isValidEan13(ean13Code)
            ? _decodeAndSetLocation(ean13Code)
            : _showErrorSnackbar('Code EAN-13 invalide: checksum incorrect.');
      } else {
        _showWarningSnackbar('Aucun emplacement détecté.');
      }
    } catch (e) {
      _showErrorSnackbar('Erreur lors du scan d\'emplacement: $e');
    }
  }

  void _decodeAndSetLocation(String ean13Code) async {
    developer.log('🔍 Décodage EAN-13: $ean13Code');
    if (!_isValidEan13(ean13Code)) {
      developer.log('❌ Échec validation: $ean13Code');
      _showErrorSnackbar('Code EAN-13 invalide');
      return;
    }
    Map<String, String>? locationData = await _scannerService
        .decodeLocationCode(ean13Code);
    if (locationData != null) {
      developer.log('✅ Décodé: $locationData');
      setState(() {
        _zoneController.text = locationData['zone'] ?? '';
        _rayonController.text = locationData['rayon'] ?? '';
        _cote = locationData['cote'] ?? 'G';
        _gondoleController.text = locationData['gondole'] ?? '';
        _locationCode = ean13Code;
        _ean13Controller.text = ean13Code;
      });
      HapticFeedback.mediumImpact();
      _showSuccessSnackbar('Emplacement décodé: $_locationCode');
    } else {
      developer.log('❌ Échec décodage: $ean13Code');
      setState(() {
        _ean13Controller.text = ean13Code;
        _locationCode = ean13Code;
      });
      _showWarningSnackbar('Code EAN-13 valide mais non décodé.');
    }
  }

  void _updateLocationCode() {
    if (_zoneController.text.isEmpty ||
        _rayonController.text.isEmpty ||
        _gondoleController.text.isEmpty) {
      setState(() {
        _locationCode = null;
        _ean13Controller.text = '';
      });
      return;
    }
    String zoneLetter = _zoneController.text.toUpperCase();
    int zoneNum = zoneLetter.codeUnitAt(0) - 64;
    if (zoneNum < 1 || zoneNum > 26) {
      setState(() {
        _locationCode = null;
        _ean13Controller.text = '';
      });
      _showWarningSnackbar('Zone invalide: A-Z requis.');
      return;
    }
    String zone = zoneNum.toString().padLeft(2, '0');
    String rayon = _rayonController.text.padLeft(2, '0');
    String cote = _cote == 'G' ? '1' : '2';
    String gondole = _gondoleController.text;
    if (!RegExp(r'^[1-5]$').hasMatch(gondole)) {
      setState(() {
        _locationCode = null;
        _ean13Controller.text = '';
      });
      _showWarningSnackbar('Gondole doit être 1-5.');
      return;
    }
    String code12 = '000$zone$rayon$cote$gondole' + '000';
    String code = code12 + _calculateEan13Checksum(code12).toString();
    setState(() {
      _locationCode = _isValidEan13(code) ? code : null;
      _ean13Controller.text = _locationCode ?? '';
    });
    if (_locationCode == null) _showErrorSnackbar('Erreur génération EAN-13.');
  }

  void _saveProductLocation() async {
    if (_barcodeController.text.isEmpty || _locationCode == null) {
      _showErrorSnackbar('Scannez produit et emplacement.');
      return;
    }
    setState(() => _isLoading = true);
    try {
      final barcode = _barcodeController.text.trim();
      Product product = Product(
        barcode: barcode,
        name: _scannedProduct?.name ?? 'Nouveau produit',
        stock: _scannedProduct?.stock ?? 0,
        type: _productType,
      );
      final validation = _locationService.isValidPlacementForProduct(
        _locationCode!,
        product,
      );
      if (!validation['isValid']) {
        _showErrorSnackbar(validation['message']);
        setState(() => _isLoading = false);
        return;
      }
      final result = await _apiService.updateProductLocationByBarcode(
        barcode,
        _locationCode!,
        product,
      );
      if (result['success']) {
        HapticFeedback.mediumImpact();
        _showSuccessSnackbar(result['message']);
        _resetForm();
      } else {
        _showErrorSnackbar('Erreur: ${result['message']}');
      }
    } catch (e) {
      _showErrorSnackbar('Erreur: $e');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  void _resetForm() => setState(() {
    _barcodeController.text = '';
    _ean13Controller.text = '';
    _zoneController.text = '';
    _rayonController.text = '';
    _gondoleController.text = '';
    _cote = 'G';
    _locationCode = null;
    _productType = null;
    _barcodeScanned = false;
    _scannedProduct = null;
    HapticFeedback.lightImpact();
  });

  void _toggleChatbot() {
    setState(() {
      _isChatbotVisible = !_isChatbotVisible;
    });
  }

  void _showSnackbar(
    String title,
    String message,
    Color color, {
    int seconds = 4,
  }) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Container(
              padding: EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.2),
                shape: BoxShape.circle,
              ),
              child: Icon(
                {
                  Colors.green.shade600: Icons.check_circle,
                  Colors.red.shade600: Icons.error,
                  Colors.amber.shade700: Icons.warning,
                  _primaryBlue: Icons.info,
                }[color],
                color: Colors.white,
                size: 20,
              ),
            ),
            SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  SizedBox(height: 4),
                  Text(
                    message,
                    style: TextStyle(color: Colors.white.withOpacity(0.9)),
                  ),
                ],
              ),
            ),
          ],
        ),
        backgroundColor: color,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        duration: Duration(seconds: seconds),
        action:
            color == Colors.green.shade600
                ? SnackBarAction(
                  label: 'OK',
                  textColor: Colors.white,
                  onPressed: () {},
                )
                : null,
      ),
    );
  }

  void _showSuccessSnackbar(String message) =>
      _showSnackbar('Succès', message, Colors.green.shade600, seconds: 2);
  void _showErrorSnackbar(String message) =>
      _showSnackbar('Erreur', message, Colors.red.shade600, seconds: 5);
  void _showWarningSnackbar(String message) =>
      _showSnackbar('Attention', message, Colors.amber.shade700);
}

extension StringExtension on String {
  String capitalize() => "${this[0].toUpperCase()}${substring(1)}";
}

class GridPainter extends CustomPainter {
  final Color lineColor;
  GridPainter({required this.lineColor});
  @override
  void paint(Canvas canvas, Size size) {
    final paint =
        Paint()
          ..color = lineColor
          ..strokeWidth = 0.5;
    for (double i = 0; i <= size.height; i += 30) {
      canvas.drawLine(Offset(0, i), Offset(size.width, i), paint);
    }
    for (double i = 0; i <= size.width; i += 30) {
      canvas.drawLine(Offset(i, 0), Offset(i, size.height), paint);
    }
  }

  @override
  bool shouldRepaint(covariant GridPainter old) => old.lineColor != lineColor;
}
