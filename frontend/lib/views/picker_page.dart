import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:my_carrefour/widgets/chatbot_widget.dart';
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:my_carrefour/models/pick_item.dart';
import 'package:my_carrefour/services/picker_service.dart';
import 'package:my_carrefour/views/order_sorting_page.dart';
import 'dart:async';
import 'package:my_carrefour/services/pointage_service.dart';

class AuthService {
  static const String _tokenKey = 'auth_token';
  static const String _userKey = 'user_data';

  Future<void> saveAuthData(String token, Map<String, dynamic> user) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_tokenKey, token);
    await prefs.setString(_userKey, jsonEncode(user));
  }

  Future<Map<String, dynamic>?> loadAuthData() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString(_tokenKey);
    final userData = prefs.getString(_userKey);
    if (token != null && userData != null) {
      return {'token': token, 'user': jsonDecode(userData)};
    }
    return null;
  }

  Future<String?> getUserId() async {
    final authData = await loadAuthData();
    return authData?['user']['id'];
  }

  Future<String?> getToken() async {
    final authData = await loadAuthData();
    return authData?['token'];
  }
}

class PickerPage extends StatefulWidget {
  final bool startPointage;
  const PickerPage({Key? key, this.startPointage = false}) : super(key: key);

  @override
  _PickerPageState createState() => _PickerPageState();
}

class _PickerPageState extends State<PickerPage> {
  final PickerService _pickerService = PickerService();
  final PointageService _pointageService = PointageService();
  final AuthService _authService = AuthService();
  List<PickItem> _pickItems = [];
  List<PickItem> _filteredItems = [];
  bool _isLoading = true;
  bool _error = false;
  String? _errorMessage;
  ScrollController _scrollController = ScrollController();
  DateTime? _pointageStartTime;
  Duration _elapsedTime = Duration.zero;
  Timer? _timer;
  String? _currentItemId;
  String? _currentPointageId;
  final Color _primaryBlue = Color(0xFF005A9E);
  final Color _secondaryBlue = Color(0xFF0078D7);
  final Color _darkBlue = Color(0xFF005A9E);
  final Color _lightBlue = Color(0xFF4FB3FF);
  final Color _ultraLightBlue = Color(0xFFE6F4FF);
  final Color _glowBlue = Color(0xFF00A2FF);
  final Color _accentBlue = Color(0xFF00C6FF);
  final Color _deepBlue = Color(0xFF003366);
  final Color _customGreen = Color(0xFF30A64A);
  bool _isChatbotVisible = false;
  final GlobalKey<ChatbotWidgetState> _chatbotKey = GlobalKey();
  String? _userId;

  @override
  void initState() {
    super.initState();
    _loadUserId();
    _loadPickItems();
    if (widget.startPointage) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _startPointage('auto');
      });
    }
  }

  Future<void> _loadUserId() async {
    final userId = await _authService.getUserId();
    if (mounted) {
      setState(() {
        _userId = userId ?? 'user_123'; // Valeur par défaut si l'auth échoue
      });
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _timer?.cancel();
    if (_pointageStartTime != null && _currentPointageId != null) {
      try {
        _pointageService.endPointage(_currentPointageId!, DateTime.now());
      } catch (e) {
        print('Erreur lors de la fin du pointage : $e');
      }
    }
    super.dispose();
  }

  void _startPointage(String itemId) async {
    if (_pointageStartTime == null) {
      try {
        final response = await _pointageService.createPointage('picking');
        final String pointageId = response['id'];
        setState(() {
          _currentPointageId = pointageId;
          _pointageStartTime = DateTime.now().subtract(_elapsedTime);
          _currentItemId = itemId;
        });
        _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
          if (_pointageStartTime != null) {
            setState(() {
              _elapsedTime = DateTime.now().difference(_pointageStartTime!);
            });
          }
        });
        _showSuccessSnackbar('Pointage démarré');
      } catch (e) {
        print('Erreur lors du démarrage du pointage : $e');
        _showErrorSnackbar('Erreur lors du démarrage du pointage : $e');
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

  void _showSuccessSnackbar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: _customGreen,
        behavior: SnackBarBehavior.fixed,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  void _showErrorSnackbar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red.shade600,
        behavior: SnackBarBehavior.fixed,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        duration: const Duration(seconds: 4),
      ),
    );
  }

  void _stopPointage({bool showMessage = true}) async {
    if (_pointageStartTime != null && _currentPointageId != null) {
      try {
        _timer?.cancel();
        await _pointageService.endPointage(_currentPointageId!, DateTime.now());
        setState(() {
          _pointageStartTime = null;
          _currentPointageId = null;
          _currentItemId = null;
        });
        if (showMessage) {
          _showSuccessSnackbar('Pointage terminé et enregistré');
        }
      } catch (e) {
        print('Erreur lors de la fin du pointage : $e');
        _showErrorSnackbar('Erreur lors de la fin du pointage : $e');
      }
    }
  }

  Future<void> _loadPickItems() async {
    setState(() {
      _isLoading = true;
      _error = false;
      _errorMessage = null;
    });

    try {
      final items =
          await _pickerService
              .getPickItems(); // ✅ Depuis mock-orders.ts uniquement
      print('✅ Chargé ${items.length} éléments depuis mock-orders.ts');

      if (mounted) {
        setState(() {
          _pickItems = items;
          _filteredItems = items.where((item) => !item.isPicked).toList();
          _isLoading = false;
          if (_pickItems.isEmpty) {
            _error = true;
            _errorMessage = "Aucun produit disponible dans mock-orders.ts";
          }
        });
      }
    } catch (e) {
      print('❌ Erreur connexion backend mock-orders.ts : $e');
      if (mounted) {
        setState(() {
          _isLoading = false;
          _error = true;
          _errorMessage = "Impossible de se connecter au backend: $e";
        });
      }
    }
  }

  Future<void> _updatePickStatus(
    String itemId,
    bool isPicked, {
    bool showSnackbar = true,
  }) async {
    try {
      print('Tentative de mise à jour du statut pour : $itemId à $isPicked');

      if (!itemId.contains('_')) {
        throw Exception('Format d\'ID invalide : aucun underscore dans l\'ID');
      }

      if (isPicked) {
        setState(() {
          int index = _pickItems.indexWhere((item) => item.id == itemId);
          if (index != -1) {
            _pickItems[index] = _pickItems[index].copyWith(isPicked: true);
          }
          _filteredItems.removeWhere((item) => item.id == itemId);
        });
      } else {
        setState(() {
          int index = _pickItems.indexWhere((item) => item.id == itemId);
          if (index != -1) {
            _pickItems[index] = _pickItems[index].copyWith(isPicked: false);
          }
          int filteredIndex = _filteredItems.indexWhere(
            (item) => item.id == itemId,
          );
          if (filteredIndex == -1) {
            final item = _pickItems.firstWhere((item) => item.id == itemId);
            _filteredItems.add(item);
            _filteredItems.sort((a, b) => a.name.compareTo(b.name));
          }
        });
      }

      await _pickerService.updatePickStatus(itemId, isPicked);

      if (isPicked) {
        if (_currentItemId == itemId) {
          _stopPointage(showMessage: false);
        }
        if (showSnackbar) {
          _showSuccessSnackbar('Produit marqué comme ramassé');
        }
      } else if (showSnackbar) {
        _showSuccessSnackbar('Produit marqué comme non ramassé');
      }
    } catch (e) {
      print('Erreur lors de la mise à jour du statut : $e');
      if (mounted) {
        _showErrorSnackbar('Erreur lors de la mise à jour : $e');
        _loadPickItems();
      }
    }
  }

  void _filterItems(String query) {
    setState(() {
      if (query.isEmpty) {
        _filteredItems = _pickItems.where((item) => !item.isPicked).toList();
      } else {
        _filteredItems =
            _pickItems.where((item) {
              final lowerCaseQuery = query.toLowerCase();
              return !item.isPicked &&
                  (item.name.toLowerCase().contains(lowerCaseQuery) ||
                      item.barcode.toLowerCase().contains(lowerCaseQuery) ||
                      item.locationCode.toLowerCase().contains(
                        lowerCaseQuery,
                      ) ||
                      item.type.toLowerCase().contains(lowerCaseQuery));
            }).toList();
      }
      print(
        'Après filtrage avec la requête "$query", _filteredItems contient : ${_filteredItems.length} éléments',
      );
    });
  }

  Widget _buildStats() {
    int totalItems = _pickItems.length;
    int pickedCount = _pickItems.where((item) => item.isPicked).length;
    double progressPercent = totalItems > 0 ? pickedCount / totalItems : 0;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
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
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            'Ramassés : $pickedCount/$totalItems',
            style: TextStyle(
              color: _primaryBlue,
              fontSize: 18,
              fontWeight: FontWeight.bold,
              letterSpacing: 0.5,
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: _primaryBlue.withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: _primaryBlue.withOpacity(0.2)),
              boxShadow: [
                BoxShadow(color: _glowBlue.withOpacity(0.1), blurRadius: 5),
              ],
            ),
            child: Text(
              '${(progressPercent * 100).toInt()}%',
              style: TextStyle(
                color: _primaryBlue,
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProductImage(String imageUrl) {
    return Container(
      width: 80,
      height: 80,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(8),
        color: Colors.grey.shade200,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 4,
            spreadRadius: 1,
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child:
            imageUrl.isNotEmpty
                ? Image.network(
                  imageUrl,
                  fit: BoxFit.cover,
                  width: 80,
                  height: 80,
                  errorBuilder: (context, error, stackTrace) {
                    return Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.image_not_supported,
                            size: 32,
                            color: Colors.grey.shade600,
                          ),
                          SizedBox(height: 4),
                          Text(
                            'Image non\ndisponible',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 10,
                              color: Colors.grey.shade600,
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                  loadingBuilder: (context, child, loadingProgress) {
                    if (loadingProgress == null) return child;
                    return Center(
                      child: CircularProgressIndicator(
                        value:
                            loadingProgress.expectedTotalBytes != null
                                ? loadingProgress.cumulativeBytesLoaded /
                                    loadingProgress.expectedTotalBytes!
                                : null,
                        valueColor: AlwaysStoppedAnimation<Color>(
                          Colors.blueGrey,
                        ),
                      ),
                    );
                  },
                  cacheWidth: 160,
                  cacheHeight: 160,
                )
                : Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.image_not_supported,
                        size: 32,
                        color: Colors.grey.shade600,
                      ),
                      SizedBox(height: 4),
                      Text(
                        'Image non\ndisponible',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 10,
                          color: Colors.grey.shade600,
                        ),
                      ),
                    ],
                  ),
                ),
      ),
    );
  }

  Widget _buildPickItemCard(PickItem item, int index) {
    print(
      'Affichage de l\'élément : ${item.name}, isPicked : ${item.isPicked}',
    );
    return Dismissible(
      key: Key(item.id.toString()),
      direction: DismissDirection.horizontal,
      confirmDismiss: (direction) async {
        _startPointage(item.id);
        return await showDialog(
          context: context,
          builder: (BuildContext context) {
            return Dialog(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
              backgroundColor: Colors.white,
              child: Container(
                padding: EdgeInsets.all(20),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(20),
                  gradient: LinearGradient(
                    colors: [Colors.white, Colors.white.withOpacity(0.95)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: _glowBlue.withOpacity(0.15),
                      blurRadius: 12,
                      spreadRadius: 2,
                    ),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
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
                          child: Icon(
                            Icons.check_circle,
                            color: Colors.white,
                            size: 24,
                          ),
                        ),
                        SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            'Confirmer le ramassage',
                            style: TextStyle(
                              color: _primaryBlue,
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 0.5,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: 16),
                    Text(
                      'Voulez-vous marquer "${item.name.isNotEmpty ? item.name : 'Produit inconnu'}" comme ramassé ?',
                      style: TextStyle(
                        color: Colors.grey.shade700,
                        fontSize: 14,
                        height: 1.4,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    SizedBox(height: 20),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        _buildDialogButton(
                          label: 'Annuler',
                          color: Colors.grey,
                          onPressed: () => Navigator.of(context).pop(false),
                        ),
                        _buildDialogButton(
                          label: 'Oui',
                          color: _customGreen,
                          onPressed: () => Navigator.of(context).pop(true),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
      onDismissed: (direction) async {
        HapticFeedback.mediumImpact();
        await _updatePickStatus(item.id, true, showSnackbar: true);
      },
      background: Container(
        color: _customGreen,
        alignment: Alignment.centerLeft,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: const Icon(Icons.check_circle, color: Colors.white, size: 40),
      ),
      secondaryBackground: Container(
        color: _customGreen,
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: const Icon(Icons.check_circle, color: Colors.white, size: 40),
      ),
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
        padding: const EdgeInsets.all(12),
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
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildProductImage(item.imageUrl),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          item.isPicked
                              ? 'Produit ramassé'
                              : 'Produit à ramasser',
                          style: TextStyle(
                            color: _primaryBlue,
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Nom : ${item.name.isNotEmpty ? item.name : 'Nom inconnu'}',
                    style: TextStyle(
                      color: Colors.black87,
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                    ),
                    overflow: TextOverflow.ellipsis,
                    maxLines: 2,
                  ),
                  Text(
                    'Code-barres : ${item.barcode.isNotEmpty ? item.barcode : 'Non disponible'}',
                    style: TextStyle(color: Colors.grey.shade700, fontSize: 12),
                  ),
                  Text(
                    'Emplacement : ${item.locationCode.isNotEmpty ? item.locationCode : 'Non défini'}',
                    style: TextStyle(color: Colors.grey.shade700, fontSize: 12),
                  ),
                  Text(
                    'Quantité : ${item.quantity}',
                    style: TextStyle(color: Colors.grey.shade700, fontSize: 12),
                    overflow: TextOverflow.ellipsis,
                    maxLines: 1,
                  ),
                ],
              ),
            ),
            SizedBox(width: 16),
            GestureDetector(
              onTap: () {
                if (!item.isPicked) {
                  _startPointage(item.id);
                  _updatePickStatus(item.id, true, showSnackbar: true);
                } else {
                  _updatePickStatus(item.id, false, showSnackbar: true);
                }
              },
              child: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: item.isPicked ? Colors.grey : _customGreen,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  item.isPicked ? 'Annuler' : 'Ramasser',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDialogButton({
    required String label,
    required Color color,
    required VoidCallback onPressed,
  }) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(30),
        boxShadow: [
          BoxShadow(
            color: color.withOpacity(0.3),
            blurRadius: 10,
            spreadRadius: 1,
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onPressed,
          borderRadius: BorderRadius.circular(30),
          splashColor: color.withOpacity(0.3),
          child: Container(
            padding: EdgeInsets.symmetric(vertical: 12, horizontal: 24),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [color.withOpacity(0.8), color],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(30),
              border: Border.all(color: Colors.white.withOpacity(0.2)),
            ),
            child: Text(
              label,
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 15,
                letterSpacing: 0.5,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [_lightBlue, _secondaryBlue, _darkBlue],
          stops: [0.0, 0.5, 1.0],
        ),
      ),
      child: Center(
        child: Container(
          padding: const EdgeInsets.all(16), // Reduced from 20
          margin: const EdgeInsets.symmetric(
            horizontal: 16,
          ), // Added margin for better alignment
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: _glowBlue.withOpacity(0.15),
                blurRadius: 12,
                spreadRadius: 2,
              ),
            ],
          ),
          child: SingleChildScrollView(
            // Added to make content scrollable
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.verified_rounded,
                  color: _primaryBlue,
                  size: 50,
                ), // Reduced from 60
                const SizedBox(height: 12), // Reduced from 20
                Text(
                  'MISSION ACCOMPLIE !',
                  style: TextStyle(
                    fontSize: 18, // Reduced from 20
                    fontWeight: FontWeight.bold,
                    color: _primaryBlue,
                  ),
                ),
                const SizedBox(height: 8), // Reduced from 10
                Text(
                  'Tous les produits ont été ramassés !',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 14, // Reduced from 16
                    color: _deepBlue.withOpacity(0.7),
                  ),
                ),
                const SizedBox(height: 12), // Reduced from 20
                Container(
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
                            Navigator.of(context).push(
                              MaterialPageRoute(
                                builder:
                                    (context) => OrderSortingPage(
                                      pickedItems: _pickItems,
                                    ),
                              ),
                            );
                          },
                          borderRadius: BorderRadius.circular(30),
                          splashColor: Colors.white24,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              vertical: 10, // Reduced from 12
                              horizontal: 20, // Reduced from 24
                            ),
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
                              border: Border.all(
                                color: Colors.white.withOpacity(0.2),
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.arrow_forward_rounded,
                                  color: Colors.white,
                                  size: 18, // Reduced from 20
                                ),
                                const SizedBox(width: 8), // Reduced from 10
                                Text(
                                  'PASSER AU TRIAGE',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 14, // Reduced from 15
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
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildLoadingIndicator() {
    return Center(
      child: CircularProgressIndicator(
        valueColor: AlwaysStoppedAnimation<Color>(_lightBlue),
      ),
    );
  }

  Widget _buildErrorView() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.error_outline, color: _lightBlue, size: 60),
          const SizedBox(height: 20),
          Text(
            'Erreur de chargement',
            style: TextStyle(
              color: _primaryBlue,
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            _errorMessage ?? 'Échec du chargement des données',
            textAlign: TextAlign.center,
            style: TextStyle(color: _deepBlue.withOpacity(0.8), fontSize: 16),
          ),
          const SizedBox(height: 20),
          Container(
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
                    onTap: _loadPickItems,
                    borderRadius: BorderRadius.circular(30),
                    splashColor: Colors.white24,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        vertical: 12,
                        horizontal: 24,
                      ),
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
                        border: Border.all(
                          color: Colors.white.withOpacity(0.2),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.refresh, color: Colors.white, size: 20),
                          const SizedBox(width: 10),
                          Text(
                            'Réessayer',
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
          ),
        ],
      ),
    );
  }

  Widget _buildMainContent() {
    print(
      'Dans _buildMainContent, _filteredItems contient : ${_filteredItems.length} éléments',
    );
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: TextField(
            onChanged: _filterItems,
            decoration: InputDecoration(
              hintText: 'Rechercher un produit...',
              hintStyle: TextStyle(color: Colors.grey.shade400),
              prefixIcon: Icon(Icons.search, color: Colors.grey.shade400),
              filled: true,
              fillColor: Colors.white,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(30),
                borderSide: BorderSide.none,
              ),
              contentPadding: const EdgeInsets.symmetric(vertical: 16),
            ),
            style: TextStyle(color: Colors.black87),
          ),
        ),
        _buildStats(),
        Expanded(
          child:
              _filteredItems.isEmpty
                  ? _buildEmptyState()
                  : ListView.builder(
                    controller: _scrollController,
                    padding: const EdgeInsets.only(bottom: 16),
                    itemCount: _filteredItems.length,
                    itemBuilder: (context, index) {
                      return _buildPickItemCard(_filteredItems[index], index);
                    },
                  ),
        ),
      ],
    );
  }

  void _toggleChatbot() {
    setState(() {
      _isChatbotVisible = !_isChatbotVisible;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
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
              child: const Icon(
                Icons.shopping_basket,
                color: Colors.white,
                size: 20,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                'Ramasser les produits',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                  fontSize: 10,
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
            if (_pointageStartTime != null)
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(15),
                  border: Border.all(color: Colors.white.withOpacity(0.3)),
                ),
                child: Row(
                  children: [
                    Icon(Icons.timer, color: Colors.white, size: 16),
                    const SizedBox(width: 6),
                    Text(
                      _formatDuration(_elapsedTime),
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
        actions: const [], // Suppression de l'icône de guide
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
          SafeArea(
            child:
                _isLoading
                    ? _buildLoadingIndicator()
                    : _error
                    ? _buildErrorView()
                    : _buildMainContent(),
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
        heroTag: 'chatbot_cartoon',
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
}

extension PickItemExtension on PickItem {
  PickItem copyWith({
    String? id,
    String? productId,
    String? name,
    String? barcode,
    String? locationCode,
    int? quantity,
    bool? isPicked,
    String? imageUrl,
    String? orderId,
    String? type,
  }) {
    return PickItem(
      id: id ?? this.id,
      productId: productId ?? this.productId,
      name: name ?? this.name,
      barcode: barcode ?? this.barcode,
      locationCode: locationCode ?? this.locationCode,
      quantity: quantity ?? this.quantity,
      isPicked: isPicked ?? this.isPicked,
      imageUrl: imageUrl ?? this.imageUrl,
      orderId: orderId ?? this.orderId,
      type: type ?? this.type,
    );
  }
}
