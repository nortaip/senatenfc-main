import 'dart:async';
import 'dart:io';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:camera/camera.dart';
import 'package:nfc_manager/nfc_manager.dart';
import 'package:path_provider/path_provider.dart';
import 'package:senatenfc/components/BottomInfoWidget.dart';
import 'package:senatenfc/components/CustomSnackbar.dart';
import 'package:http/http.dart' as http;
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

// ─────────────────────────────────────────────
// Model
// ─────────────────────────────────────────────

class Reads {
  final String cardId;
  final String nfcDate;
  final String readType;
  final String userImageBase64;
  final String scanType;
  final String location;
  final String companyId;
  const Reads({
    required this.cardId,
    required this.nfcDate,
    required this.readType,
    required this.userImageBase64,
    required this.scanType,
    required this.location,
    required this.companyId,
  });

  Map<String, dynamic> toJson() => {
    'CardId': cardId,
    'NfcDate': nfcDate,
    'ReadType': readType,
    'UserImage': userImageBase64,
    'ScanType': scanType,
    'Location': location,
    'CompanyId': companyId,
  };

  factory Reads.fromJson(Map<String, dynamic> json) {
    return Reads(
      cardId: json['CardId'] as String? ?? '',
      nfcDate: json['NfcDate'] as String? ?? '',
      readType: json['ReadType'] as String? ?? '',
      userImageBase64: json['UserImage'] as String? ?? '',
      scanType: json['ScanType'] as String? ?? 'exit',
      location: json['Location'] as String? ?? '',
      companyId: json['CompanyId'] as String? ?? '',
    );
  }
}

// ─────────────────────────────────────────────
// Screen
// ─────────────────────────────────────────────

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

// ─────────────────────────────────────────────
// State
// ─────────────────────────────────────────────

class _HomeScreenState extends State<HomeScreen>
    with SingleTickerProviderStateMixin {
  static const String _apiBase =
      'https://dwain-cramped-pseudoapologetically.ngrok-free.dev';

  static const String _prefsKey = 'offline_users';

  // Camera
  CameraController? _cameraController;
  bool _isCameraInitialized = false;

  // UI state
  bool _showFlash = false;
  bool _showScanSuccess = false;
  String? _lastScannedUid;

  // Network
  bool _hasInternet = true;

  // Batch timer
  Timer? _batchTimer;

  // Allowed cards
  List<String> _allowedCardIds = [];

  // Pulse animation
  late AnimationController _pulseCtrl;
  late Animation<double> _pulseAnim;

  // ── Lifecycle ──────────────────────────────

  @override
  void initState() {
    super.initState();
    _pulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(reverse: true);
    _pulseAnim = Tween<double>(
      begin: 0.9,
      end: 1.0,
    ).animate(CurvedAnimation(parent: _pulseCtrl, curve: Curves.easeInOut));

    _initCamera();
    _startNFC();
    _initInternetListener();
    _fetchAllowedCards();
    _batchTimer = Timer.periodic(const Duration(minutes: 1), (_) {
      _sendBatchUsers();
    });
  }

  @override
  void dispose() {
    _batchTimer?.cancel();
    _pulseCtrl.dispose();
    _cameraController?.dispose();
    NfcManager.instance.stopSession();
    super.dispose();
  }

  // ── Internet ───────────────────────────────

  Future<bool> _hasRealInternet() async {
    try {
      final result = await InternetAddress.lookup(
        'example.com',
      ).timeout(const Duration(seconds: 3));
      return result.isNotEmpty && result[0].rawAddress.isNotEmpty;
    } catch (_) {
      return false;
    }
  }

  void _initInternetListener() {
    Connectivity().onConnectivityChanged.listen((_) async {
      final hasNet = await _hasRealInternet();
      if (mounted) setState(() => _hasInternet = hasNet);
    });
    _checkInternet();
  }

  Future<void> _checkInternet() async {
    final hasNet = await _hasRealInternet();
    if (mounted) setState(() => _hasInternet = hasNet);
  }

  // ── API ────────────────────────────────────

  Future<void> _fetchAllowedCards() async {
    try {
      final response = await http
          .get(
            Uri.parse('$_apiBase/allowed-cards'),
            headers: {'Content-Type': 'application/json'},
          )
          .timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        print('API allowed-cards response: $data');
        if (data['success'] == true) {
          final list = data['cards'] as List<dynamic>;
          setState(() {
            _allowedCardIds = list.map((e) => e.toString()).toList();
          });
          debugPrint('Whitelist yükləndi: ${_allowedCardIds.length} kart');
        }
      }
    } catch (e) {
      debugPrint('_fetchAllowedCards error: $e');
    }
  }

  Future<void> _sendBatchUsers() async {
    final prefs = await SharedPreferences.getInstance();
    final data = prefs.getString(_prefsKey);
    if (data == null) return;

    final List<dynamic> usersList = jsonDecode(data);
    if (usersList.isEmpty) return;

    try {
      final response = await http
          .post(
            Uri.parse('$_apiBase/batchUsers'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({'users': usersList}),
          )
          .timeout(const Duration(seconds: 15));

      if (response.statusCode == 200) {
        debugPrint('Batch uğurla göndərildi: ${usersList.length} qeyd');
        await prefs.remove(_prefsKey);
      } else {
        debugPrint('Batch göndərilmədi: ${response.statusCode}');
      }
    } catch (e) {
      debugPrint('_sendBatchUsers error: $e');
    }
  }

  Future<void> _saveUserLocally(Reads user) async {
    // if (!_allowedCardIds.contains(user.cardId)) {
    //   _showSnackbar('Bu istifadəçi sizin işçiniz deyil.', SnackbarType.error);
    //   return;
    // }

    try {
      final prefs = await SharedPreferences.getInstance();
      final existing = prefs.getString(_prefsKey);
      final List<dynamic> list = existing != null ? jsonDecode(existing) : [];
      list.add(user.toJson());
      await prefs.setString(_prefsKey, jsonEncode(list));
      _showSnackbar('Qeyd yadda saxlanıldı', SnackbarType.success);
    } catch (e) {
      debugPrint('_saveUserLocally error: $e');
      _showSnackbar('Qeyd saxlanmadı', SnackbarType.error);
    }
  }

  // ── Camera ─────────────────────────────────

  Future<void> _initCamera() async {
    try {
      final cameras = await availableCameras();
      final front = cameras.firstWhere(
        (c) => c.lensDirection == CameraLensDirection.front,
        orElse: () => cameras.first,
      );

      _cameraController = CameraController(
        front,
        ResolutionPreset.high,
        enableAudio: false,
      );
      await _cameraController!.initialize();

      if (!mounted) return;
      setState(() => _isCameraInitialized = true);
    } catch (e) {
      debugPrint('_initCamera error: $e');
    }
  }

  Future<void> _takePhotoAndSave(String uid) async {
    // if (!_allowedCardIds.contains(uid)) {
    //   _showSnackbar('Bu istifadəçi sizin işçiniz deyil.', SnackbarType.error);
    //   return;
    // }

    try {
      final xfile = await _cameraController?.takePicture();
      if (xfile == null) return;

      final bytes = await File(xfile.path).readAsBytes();
      final base64Image = base64Encode(bytes);

      final read = Reads(
        cardId: uid,
        nfcDate: DateTime.now().toIso8601String(),
        readType: 'nfc_card',
        userImageBase64: base64Image,
        scanType: 'enter',
        location: 'Bakı Ofisi',
        companyId: 'COMP123', // Şirkət ID-sini burada təyin edin
      );

      await _saveUserLocally(read);
    } catch (e) {
      debugPrint('_takePhotoAndSave error: $e');
    }
  }

  // ── NFC ────────────────────────────────────

  Future<void> _startNFC() async {
    final isAvailable = await NfcManager.instance.isAvailable();
    if (!isAvailable) {
      _showSnackbar('NFC aktiv deyil və ya dəstəklənmir', SnackbarType.error);
      return;
    }

    NfcManager.instance.startSession(
      pollingOptions: {NfcPollingOption.iso14443},
      onDiscovered: (tag) async {
        try {
          String uid = '';
          final data = tag.data as dynamic;
          final idBytes = data.id as List<int>?;
          if (idBytes != null) {
            uid = idBytes
                .map((e) => e.toRadixString(16).padLeft(2, '0'))
                .join()
                .toUpperCase();
          }

          if (uid.isEmpty || !mounted) return;

          // Flash + success overlay
          setState(() {
            _showFlash = true;
            _lastScannedUid = uid;
          });
          await Future.delayed(const Duration(milliseconds: 250));
          setState(() {
            _showFlash = false;
            _showScanSuccess = true;
          });
          await Future.delayed(const Duration(seconds: 2));
          if (mounted) setState(() => _showScanSuccess = false);

          await _takePhotoAndSave(uid);
        } catch (e) {
          debugPrint('NFC onDiscovered error: $e');
        }
      },
    );
  }

  // ── Helpers ────────────────────────────────

  void _showSnackbar(String message, SnackbarType type) {
    if (!mounted) return;
    CustomSnackbar.show(context, message: message, type: type);
  }

  // ── Build ──────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final cameraH = size.height * 0.65;
    final bottomH = size.height * 0.35;

    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          Column(
            children: [
              // ── Kamera bölməsi ──────────────
              _buildCameraSection(cameraH),

              // ── Alt məlumat bölməsi ─────────
              BottomInfoWidget(bottomHeight: bottomH),
            ],
          ),

          // ── Flash ──────────────────────────
          if (_showFlash)
            Positioned.fill(
              child: Container(color: Colors.white.withOpacity(0.5)),
            ),

          // ── Scan success overlay ────────────
          if (_showScanSuccess) _buildScanSuccessOverlay(size, cameraH),

          // ── İnternet xəbərdarlığı ───────────
          if (!_hasInternet) _buildNoInternetBanner(),
        ],
      ),
    );
  }

  // ── Camera section ─────────────────────────

  Widget _buildCameraSection(double height) {
    return SizedBox(
      height: height,
      child: Stack(
        fit: StackFit.expand,
        children: [
          // Kamera preview
          _isCameraInitialized && _cameraController != null
              ? _buildCameraPreview()
              : _buildCameraPlaceholder(),

          // Status bar area - gradient overlay
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: Container(
              height: 100,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Colors.black.withOpacity(0.7), Colors.transparent],
                ),
              ),
            ),
          ),

          // Status bar content
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 8,
                ),
                child: Row(
                  children: [
                    // NFC ikonu + ad
                    const Row(
                      children: [
                        Icon(Icons.nfc_rounded, color: Colors.white, size: 20),
                        SizedBox(width: 8),
                        Text(
                          'Senate NFC',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -0.3,
                          ),
                        ),
                      ],
                    ),
                    const Spacer(),
                    // İnternet indikatoru
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: _hasInternet
                            ? Colors.green.withOpacity(0.85)
                            : Colors.red.withOpacity(0.85),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            _hasInternet
                                ? Icons.wifi_rounded
                                : Icons.wifi_off_rounded,
                            color: Colors.white,
                            size: 12,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            _hasInternet ? 'Online' : 'Offline',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // NFC tarama animasiyası — mərkəzdə
          Positioned.fill(
            child: Center(
              child: ScaleTransition(
                scale: _pulseAnim,
                child: Container(
                  width: 180,
                  height: 180,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: Colors.white.withOpacity(0.25),
                      width: 2,
                    ),
                  ),
                  child: Center(
                    child: Container(
                      width: 120,
                      height: 120,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: Colors.white.withOpacity(0.5),
                          width: 2,
                        ),
                      ),
                      child: Center(
                        child: Container(
                          width: 70,
                          height: 70,
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.15),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.nfc_rounded,
                            color: Colors.white,
                            size: 32,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),

          // Alt gradient
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: Container(
              height: 80,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.bottomCenter,
                  end: Alignment.topCenter,
                  colors: [Colors.black.withOpacity(0.6), Colors.transparent],
                ),
              ),
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
              child: Align(
                alignment: Alignment.bottomCenter,
                child: Text(
                  'Kartı cihaza yaxınlaşdırın',
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.85),
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    letterSpacing: 0.2,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCameraPreview() {
    return ClipRect(
      child: FittedBox(
        fit: BoxFit.cover,
        child: SizedBox(
          width: _cameraController!.value.previewSize!.height,
          height: _cameraController!.value.previewSize!.width,
          child: CameraPreview(_cameraController!),
        ),
      ),
    );
  }

  Widget _buildCameraPlaceholder() {
    return Container(
      color: const Color(0xFF1A1A2E),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(
              width: 28,
              height: 28,
              child: CircularProgressIndicator(
                color: Colors.white54,
                strokeWidth: 2,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'Kamera başladılır...',
              style: TextStyle(
                color: Colors.white.withOpacity(0.5),
                fontSize: 13,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── Scan success overlay ───────────────────

  Widget _buildScanSuccessOverlay(Size size, double cameraH) {
    return Positioned(
      top: 0,
      left: 0,
      right: 0,
      height: cameraH,
      child: Container(
        color: Colors.black.withOpacity(0.55),
        child: Center(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 22),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(24),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.3),
                  blurRadius: 30,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 56,
                  height: 56,
                  decoration: const BoxDecoration(
                    color: Color(0xFFF0FDF4),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.check_rounded,
                    color: Color(0xFF22C55E),
                    size: 30,
                  ),
                ),
                const SizedBox(height: 14),
                const Text(
                  'Kart oxundu',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: Colors.black87,
                  ),
                ),
                const SizedBox(height: 6),
                if (_lastScannedUid != null)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF1F5F9),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      _lastScannedUid!,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF64748B),
                        letterSpacing: 1,
                      ),
                    ),
                  ),
                const SizedBox(height: 4),
                Text(
                  'Şəkil çəkilir...',
                  style: TextStyle(fontSize: 12, color: Colors.grey.shade500),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ── No internet banner ─────────────────────

  Widget _buildNoInternetBanner() {
    return Positioned(
      top: 0,
      left: 0,
      right: 0,
      child: SafeArea(
        bottom: false,
        child: Container(
          margin: const EdgeInsets.fromLTRB(16, 8, 16, 0),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          decoration: BoxDecoration(
            color: const Color(0xFFEF4444),
            borderRadius: BorderRadius.circular(12),
            boxShadow: [
              BoxShadow(
                color: Colors.red.withOpacity(0.3),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: const Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.wifi_off_rounded, color: Colors.white, size: 16),
              SizedBox(width: 8),
              Text(
                'İnternet bağlantısı yoxdur — offline rejim',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
