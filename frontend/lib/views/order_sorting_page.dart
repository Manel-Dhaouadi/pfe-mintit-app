import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:my_carrefour/models/pick_item.dart';
import 'package:my_carrefour/services/product_info_service.dart';
import 'dart:math' as math;
import 'dart:async';
import 'package:my_carrefour/services/pointage_service.dart';
import 'package:my_carrefour/views/acceuil_scanner_page.dart';

class OrderSortingPage extends StatefulWidget {
  final List<PickItem> pickedItems;
  final DateTime? pointageStartTime;
  final Duration elapsedTime;
  final String? currentPointageId;

  const OrderSortingPage({
    super.key,
    required this.pickedItems,
    this.pointageStartTime,
    this.elapsedTime = Duration.zero,
    this.currentPointageId,
  });

  @override
  State<OrderSortingPage> createState() => _OrderSortingPageState();
}

class _OrderSortingPageState extends State<OrderSortingPage> {
  late List<PickItem> _sortedItems;
  bool _isLoading = true;
  String _searchQuery = '';
  Map<String, Map<String, int>> _productOrders = {};
  int _expandedIndex = -1;
  Map<String, String> _productImageUrls = {};
  Timer? _timer;
  DateTime? _pointageStartTime;
  Duration _elapsedTime = Duration.zero;
  String? _currentPointageId;

  // Couleurs
  final Color _primaryBlue = const Color(0xFF005A9E);
  final Color _secondaryBlue = const Color(0xFF0078D7);
  final Color _darkBlue = const Color(0xFF005A9E);
  final Color _lightBlue = const Color(0xFF4FB3FF);
  final Color _ultraLightBlue = const Color(0xFFE6F4FF);
  final Color _glowBlue = const Color(0xFF00A2FF);
  final Color _deepBlue = const Color(0xFF003366);
  final Color _skyBlue = const Color(0xFF7FDBFF);
  final Color _customGreen = const Color(0xFF30A64A);
  final Color _lightCustomGreen = const Color(0xFF81C784);

  @override
  void initState() {
    super.initState();
    _extractImageUrls();
    _processData();
    _initializePointage();
  }

  void _initializePointage() {
    if (widget.pointageStartTime != null) {
      setState(() {
        _pointageStartTime = widget.pointageStartTime;
        _elapsedTime = widget.elapsedTime;
        _currentPointageId = widget.currentPointageId;
      });
      _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
        if (_pointageStartTime != null && mounted) {
          setState(() {
            _elapsedTime = DateTime.now().difference(_pointageStartTime!);
          });
        }
      });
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
        behavior: SnackBarBehavior.floating,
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
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        duration: const Duration(seconds: 4),
      ),
    );
  }

  void _extractImageUrls() {
    for (var item in widget.pickedItems) {
      if (item.imageUrl.isNotEmpty) {
        _productImageUrls[item.name] = item.imageUrl;
      } else if (item.barcode.isNotEmpty) {
        _fetchProductImage(item.name, item.barcode);
      }
    }
  }

  Future<void> _fetchProductImage(String productName, String barcode) async {
    try {
      final productInfo = await ProductInfoService.getProductInfoByBarcode(
        barcode,
      );
      final imageUrl = productInfo['imageUrl'] ?? '';
      if (imageUrl.isNotEmpty && mounted) {
        setState(() {
          _productImageUrls[productName] = imageUrl;
        });
      }
    } catch (e) {}
  }

  Future<void> _processData() async {
    setState(() => _isLoading = true);
    try {
      await Future.delayed(const Duration(milliseconds: 1500));
      _sortedItems = List.from(widget.pickedItems);
      Map<String, Map<String, int>> tempProductOrders = {};
      Map<String, List<PickItem>> productGroups = {};

      for (var item in _sortedItems) {
        productGroups.putIfAbsent(item.name, () => []).add(item);
      }

      var commandeCounter = 1;
      for (var productName in productGroups.keys) {
        tempProductOrders[productName] = {};
        var items = productGroups[productName]!;
        var totalQuantity = items.fold(0, (sum, item) => sum + item.quantity);
        var numCommandes =
            totalQuantity > 0 ? (totalQuantity > 3 ? 3 : totalQuantity) : 1;
        var remainingQuantity = totalQuantity;

        for (var i = 0; i < numCommandes; i++) {
          var commandeId = 'Commande ${commandeCounter + i}';
          var quantityForCommande =
              i == numCommandes - 1
                  ? remainingQuantity
                  : math.Random().nextInt(
                        (remainingQuantity - (numCommandes - i - 1)).clamp(
                          1,
                          remainingQuantity,
                        ),
                      ) +
                      1;
          tempProductOrders[productName]![commandeId] = quantityForCommande;
          remainingQuantity -= quantityForCommande;
        }
        commandeCounter += numCommandes;
      }

      if (mounted) {
        setState(() {
          _productOrders = tempProductOrders;
          _isLoading = false;
        });
      }
    } catch (err) {
      if (mounted) {
        setState(() => _isLoading = false);
        _showErrorSnackbar('Erreur lors du tri: $err');
      }
    }
  }

  Future<void> _stopPointage({bool showMessage = true}) async {
    if (_pointageStartTime != null && _currentPointageId != null) {
      try {
        final pointageService = PointageService();
        await pointageService.endPointage(_currentPointageId!, DateTime.now());
        _timer?.cancel();
        setState(() {
          _pointageStartTime = null;
          _currentPointageId = null;
          _elapsedTime = Duration.zero;
        });
        if (showMessage) {
          _showSuccessSnackbar('Pointage terminé.');
        }
      } catch (err) {
        _showErrorSnackbar('Erreur lors de la fin du pointage: $err');
      }
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    if (_pointageStartTime != null && _currentPointageId != null) {
      final pointageService = PointageService();
      pointageService.endPointage(_currentPointageId!, DateTime.now());
    }
    super.dispose();
  }

  void _filterItems(String query) {
    setState(() => _searchQuery = query);
  }

  List<String> get _filteredProducts {
    if (_searchQuery.isEmpty) return _productOrders.keys.toList();
    return _productOrders.keys
        .where((p) => p.toLowerCase().contains(_searchQuery.toLowerCase()))
        .toList();
  }

  int get _totalOrders {
    return _productOrders.values.expand((orders) => orders.keys).toSet().length;
  }

  int get _totalItems {
    return _productOrders.values
        .expand((orders) => orders.values)
        .fold(0, (sum, qty) => sum + qty);
  }

  void _toggleExpanded(int index) {
    setState(() => _expandedIndex = _expandedIndex == index ? -1 : index);
  }

  Widget _buildProductImage(String productName) {
    const double imageSize = 80;
    final imageUrl = _productImageUrls[productName] ?? '';
    return Container(
      width: imageSize,
      height: imageSize,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(8),
        color: imageUrl.isNotEmpty ? Colors.transparent : Colors.grey.shade300,
        boxShadow: [
          BoxShadow(
            color: _glowBlue.withOpacity(0.15),
            blurRadius: 12,
            spreadRadius: 2,
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child:
            imageUrl.isNotEmpty
                ? Image.network(
                  imageUrl,
                  fit: BoxFit.contain,
                  loadingBuilder: (context, child, progress) {
                    return progress == null
                        ? child
                        : Center(
                          child: CircularProgressIndicator(
                            value:
                                progress.expectedTotalBytes != null
                                    ? progress.cumulativeBytesLoaded /
                                        progress.expectedTotalBytes!
                                    : null,
                            valueColor: AlwaysStoppedAnimation<Color>(
                              _primaryBlue,
                            ),
                          ),
                        );
                  },
                  errorBuilder:
                      (_, __, ___) => Icon(
                        Icons.image_not_supported,
                        color: Colors.grey.shade600,
                        size: 36,
                      ),
                )
                : Icon(
                  Icons.image_not_supported,
                  color: Colors.grey.shade600,
                  size: 36,
                ),
      ),
    );
  }

  Widget _buildHelpModal(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).padding.bottom),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: _glowBlue.withOpacity(0.3),
            blurRadius: 20,
            spreadRadius: 5,
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 20),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [_primaryBlue, _deepBlue],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(20),
              ),
            ),
            child: const Text(
              'Aide sur le tri des commandes',
              style: TextStyle(
                color: Colors.white,
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
              textAlign: TextAlign.center,
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildHelpItem(
                  icon: Icons.sort,
                  title: 'Groupement par produit',
                  description:
                      'Les produits similaires sont regroupés ensemble.',
                ),
                const Divider(),
                _buildHelpItem(
                  icon: Icons.inventory_2,
                  title: 'Répartition par commande',
                  description:
                      'Chaque produit doit être réparti entre une ou plusieurs commandes.',
                ),
                const Divider(),
                _buildHelpItem(
                  icon: Icons.touch_app,
                  title: 'Interaction',
                  description:
                      'Touchez un produit pour voir sa répartition détaillée.',
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(20),
            child: ElevatedButton(
              onPressed: () => Navigator.pop(context),
              style: ElevatedButton.styleFrom(
                backgroundColor: _customGreen,
                foregroundColor: Colors.white,
                minimumSize: const Size(double.infinity, 50),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(25),
                ),
              ),
              child: const Text('J\'ai compris'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHelpItem({
    required IconData icon,
    required String title,
    required String description,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: _skyBlue.withOpacity(0.1),
            shape: BoxShape.circle,
          ),
          child: Icon(icon, color: _primaryBlue, size: 24),
        ),
        const SizedBox(width: 15),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                  color: _deepBlue,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                description,
                style: TextStyle(fontSize: 14, color: _deepBlue),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildCompletionDialog(BuildContext context) {
    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      backgroundColor: Colors.white,
      contentPadding: const EdgeInsets.all(24),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 80,
            height: 80,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                colors: [_customGreen, _lightCustomGreen],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              boxShadow: [
                BoxShadow(
                  color: _customGreen.withOpacity(0.7),
                  blurRadius: 15,
                  spreadRadius: 5,
                ),
              ],
            ),
            child: const Icon(Icons.done_all, color: Colors.white, size: 40),
          ),
          const SizedBox(height: 20),
          Text(
            'Avez-vous terminé le tri des produits par commande ?',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: _deepBlue,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'Confirmez pour finaliser ou continuez le tri.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 14, color: _deepBlue),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(
            'Continuer le tri',
            style: TextStyle(color: _primaryBlue, fontWeight: FontWeight.w600),
          ),
        ),
        ElevatedButton(
          onPressed: () async {
            Navigator.pop(context);
            try {
              await _stopPointage(showMessage: true);
              if (mounted) {
                Navigator.pushAndRemoveUntil(
                  context,
                  MaterialPageRoute(builder: (_) => const AcceuilScannerPage()),
                  (route) => false,
                );
              }
            } catch (err) {
              _showErrorSnackbar('Erreur lors de la finalisation: $err');
            }
          },
          style: ElevatedButton.styleFrom(
            backgroundColor: _customGreen,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(30),
            ),
            elevation: 5,
          ),
          child: const Text(
            'Terminer le tri',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
        ),
      ],
    );
  }

  Widget _buildProductCard(String productName, int index) {
    final isExpanded = index == _expandedIndex;
    final orders = _productOrders[productName]!;
    final totalQuantity = orders.values.fold(0, (sum, qty) => sum + qty);
    final barcode =
        _sortedItems.firstWhere((item) => item.name == productName).barcode;

    return Container(
      margin: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: _glowBlue.withOpacity(0.2),
            blurRadius: 15,
            spreadRadius: 1,
            offset: const Offset(0, 7),
          ),
          BoxShadow(color: _glowBlue.withOpacity(0.15), blurRadius: 20),
        ],
        border: Border.all(color: Colors.white.withOpacity(0.1), width: 1.5),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          onTap: () => _toggleExpanded(index),
          borderRadius: BorderRadius.circular(20),
          child: Stack(
            children: [
              Positioned.fill(
                child: Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [Colors.white, Colors.white.withOpacity(0.95)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                  ),
                ),
              ),
              Positioned(
                top: 8,
                right: 8,
                child: Icon(
                  Icons.arrow_drop_down_circle,
                  color: _primaryBlue,
                  size: 24,
                ),
              ),
              Positioned(
                bottom: 8,
                right: 8,
                child: Icon(Icons.check_circle, color: _customGreen, size: 28),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildProductImage(productName),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                productName,
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                  color: _primaryBlue,
                                ),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'Trié',
                                style: TextStyle(
                                  fontSize: 16,
                                  color: _customGreen,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 8),
                              if (barcode.isNotEmpty)
                                Text(
                                  'Code: $barcode',
                                  style: TextStyle(
                                    fontSize: 14,
                                    color: _deepBlue,
                                  ),
                                  maxLines: 1,
                                ),
                              const SizedBox(height: 8),
                              Row(
                                children: [
                                  Icon(
                                    Icons.business_center_outlined,
                                    size: 16,
                                    color: _primaryBlue,
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    '${orders.length} commande${orders.length > 1 ? 's' : ''}',
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w500,
                                      color: _primaryBlue,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 6,
                                ),
                                decoration: BoxDecoration(
                                  color: _skyBlue.withOpacity(0.2),
                                  borderRadius: BorderRadius.circular(20),
                                  border: Border.all(
                                    color: _skyBlue.withOpacity(0.5),
                                  ),
                                ),
                                child: Text(
                                  'Total: $totalQuantity',
                                  style: TextStyle(
                                    fontSize: 14,
                                    color: _deepBlue,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  AnimatedCrossFade(
                    firstChild: const SizedBox(),
                    secondChild: _buildExpandedDetails(orders),
                    crossFadeState:
                        isExpanded
                            ? CrossFadeState.showSecond
                            : CrossFadeState.showFirst,
                    duration: const Duration(milliseconds: 300),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildExpandedDetails(Map<String, int> orders) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: _ultraLightBlue,
        borderRadius: const BorderRadius.only(
          bottomLeft: Radius.circular(20),
          bottomRight: Radius.circular(20),
        ),
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Répartition par commande:',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 16,
              color: _deepBlue,
            ),
          ),
          const SizedBox(height: 12),
          ...orders.entries.map(
            (entry) => Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Icon(Icons.label_outline, size: 16, color: _primaryBlue),
                      const SizedBox(width: 12),
                      Text(
                        entry.key,
                        style: TextStyle(
                          color: _deepBlue,
                          fontWeight: FontWeight.w500,
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: _customGreen.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(15),
                      border: Border.all(color: _customGreen.withOpacity(0.5)),
                    ),
                    child: Text(
                      'x${entry.value}',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: _customGreen,
                        fontSize: 14,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStats() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [_primaryBlue, _deepBlue],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: _glowBlue.withOpacity(0.3),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text.rich(
            TextSpan(
              children: [
                const TextSpan(
                  text: 'Articles: ',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w500,
                    fontSize: 16,
                  ),
                ),
                TextSpan(
                  text: '$_totalItems',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
              ],
            ),
          ),
          Text.rich(
            TextSpan(
              children: [
                const TextSpan(
                  text: 'Commandes: ',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w500,
                    fontSize: 16,
                  ),
                ),
                TextSpan(
                  text: '$_totalOrders',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [_lightBlue, _secondaryBlue, _darkBlue],
          stops: const [0.0, 0.5, 1.0],
        ),
      ),
      child: Center(
        child: Container(
          width: MediaQuery.of(context).size.width * 0.85,
          padding: const EdgeInsets.symmetric(vertical: 30, horizontal: 25),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(25),
            boxShadow: [
              BoxShadow(
                color: _glowBlue.withOpacity(0.3),
                blurRadius: 20,
                spreadRadius: 5,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 100,
                height: 100,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    colors: [_primaryBlue, _skyBlue],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: _glowBlue.withOpacity(0.5),
                      blurRadius: 15,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.search_off_rounded,
                  color: Colors.white,
                  size: 60,
                ),
              ),
              const SizedBox(height: 25),
              Text(
                'AUCUN PRODUIT TROUVÉ',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1.5,
                  color: _primaryBlue,
                ),
              ),
              const SizedBox(height: 15),
              Text(
                'Aucun produit ne correspond à votre recherche.',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: _deepBlue,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 15),
              Text(
                'Essayez de modifier votre recherche ou vérifiez les produits ramassés.',
                style: TextStyle(fontSize: 16, height: 1.4, color: _deepBlue),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 30),
              Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(colors: [_skyBlue, _deepBlue]),
                  borderRadius: BorderRadius.circular(50),
                  boxShadow: [
                    BoxShadow(
                      color: _glowBlue.withOpacity(0.4),
                      spreadRadius: 1,
                      blurRadius: 8,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: ElevatedButton.icon(
                  onPressed: () => setState(() => _searchQuery = ''),
                  icon: const Icon(Icons.refresh_rounded),
                  label: const Text(
                    'RÉINITIALISER LA RECHERCHE',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.transparent,
                    shadowColor: Colors.transparent,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 30,
                      vertical: 15,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(50),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLoadingIndicator() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          CircularProgressIndicator(
            valueColor: AlwaysStoppedAnimation<Color>(_skyBlue),
          ),
          const SizedBox(height: 20),
          Text(
            'Organisation des commandes...',
            style: TextStyle(
              color: Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMainContent() {
    return Column(
      children: [
        _buildStats(),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          child: TextField(
            onChanged: _filterItems,
            decoration: InputDecoration(
              hintText: 'Rechercher un produit...',
              hintStyle: TextStyle(color: Colors.white.withOpacity(0.7)),
              prefixIcon: const Icon(Icons.search, color: Colors.white),
              filled: true,
              fillColor: _skyBlue.withOpacity(0.2),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(30),
                borderSide: BorderSide.none,
              ),
              contentPadding: const EdgeInsets.symmetric(vertical: 10),
            ),
            style: const TextStyle(color: Colors.white),
          ),
        ),
        Expanded(
          child:
              _filteredProducts.isEmpty
                  ? _buildEmptyState()
                  : ListView.builder(
                    padding: const EdgeInsets.only(bottom: 100),
                    physics: const BouncingScrollPhysics(),
                    itemCount: _filteredProducts.length,
                    itemBuilder:
                        (context, index) =>
                            _buildProductCard(_filteredProducts[index], index),
                  ),
        ),
      ],
    );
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
              child: const Icon(Icons.sort, color: Colors.white, size: 20),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                'Trier les produits',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                  fontSize: 11,
                  shadows: [
                    const Shadow(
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
                    const Icon(Icons.timer, color: Colors.white, size: 16),
                    const SizedBox(width: 6),
                    Text(
                      _formatDuration(_elapsedTime),
                      style: const TextStyle(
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
            icon: const Icon(Icons.help_outline, color: Colors.white, size: 20),
            onPressed: () {
              HapticFeedback.lightImpact();
              showModalBottomSheet(
                context: context,
                backgroundColor: Colors.transparent,
                isScrollControlled: true,
                builder: _buildHelpModal,
              );
            },
            style: ButtonStyle(
              backgroundColor: MaterialStateProperty.all(
                Colors.white.withOpacity(0.2),
              ),
              shadowColor: MaterialStateProperty.all(
                _glowBlue.withOpacity(0.3),
              ),
              elevation: MaterialStateProperty.all(2),
              shape: MaterialStateProperty.all(const CircleBorder()),
            ),
          ),
          if (_pointageStartTime != null)
            IconButton(
              icon: const Icon(Icons.stop, color: Colors.white, size: 20),
              onPressed: () => _stopPointage(showMessage: true),
              style: ButtonStyle(
                backgroundColor: MaterialStateProperty.all(
                  Colors.white.withOpacity(0.2),
                ),
                shadowColor: MaterialStateProperty.all(
                  _glowBlue.withOpacity(0.3),
                ),
                elevation: MaterialStateProperty.all(2),
                shape: MaterialStateProperty.all(const CircleBorder()),
              ),
            ),
        ],
      ),
      floatingActionButton:
          _isLoading
              ? null
              : FloatingActionButton.extended(
                onPressed:
                    () => showDialog(
                      context: context,
                      builder: _buildCompletionDialog,
                    ),
                label: const Text('Terminer le tri'),
                icon: const Icon(Icons.check_circle),
                backgroundColor: _customGreen,
                foregroundColor: Colors.white,
                elevation: 5,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(30),
                ),
              ),
      body: Stack(
        children: [
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [_lightBlue, _secondaryBlue, _darkBlue],
                stops: const [0.0, 0.5, 1.0],
              ),
            ),
          ),
          SafeArea(
            child: _isLoading ? _buildLoadingIndicator() : _buildMainContent(),
          ),
        ],
      ),
    );
  }
}
