import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:komah_project/core/theme/app_colors.dart';
import 'package:komah_project/features/payment/models/payment_data.dart';
import 'package:komah_project/features/payment/providers/payment_provider.dart';
import 'package:komah_project/routes/app_routes.dart';
import 'package:provider/provider.dart';

class UploadProofScreen extends StatefulWidget {
  const UploadProofScreen({super.key, required this.order});

  final PaymentOrder order;

  @override
  State<UploadProofScreen> createState() => _UploadProofScreenState();
}

class _UploadProofScreenState extends State<UploadProofScreen> {
  final ImagePicker _imagePicker = ImagePicker();
  CameraController? _cameraController;
  bool _cameraLoading = true;
  bool _flashEnabled = false;
  String? _cameraError;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _initializeCamera();
  }

  Future<void> _initializeCamera() async {
    try {
      final cameras = await availableCameras();
      if (cameras.isEmpty) {
        throw CameraException('no_camera', 'Kamera tidak tersedia.');
      }
      final controller = CameraController(
        cameras.first,
        ResolutionPreset.medium,
        enableAudio: false,
      );
      await controller.initialize();
      if (!mounted) {
        await controller.dispose();
        return;
      }
      setState(() {
        _cameraController = controller;
        _cameraLoading = false;
        _cameraError = null;
      });
    } on CameraException catch (error) {
      if (!mounted) return;
      setState(() {
        _cameraLoading = false;
        _cameraError = error.description ?? 'Kamera tidak dapat digunakan.';
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _cameraLoading = false;
        _cameraError = 'Kamera tidak tersedia: $error';
      });
    }
  }

  Future<void> _takePhoto() async {
    final controller = _cameraController;
    if (controller == null || !controller.value.isInitialized || _busy) return;
    final paymentProvider = context.read<PaymentProvider>();
    setState(() => _busy = true);
    try {
      final image = await controller.takePicture();
      if (!mounted) return;
      paymentProvider.setProofImage(image);
      await _releaseCamera();
      if (mounted) {
        _openPreview();
      }
    } on CameraException catch (error) {
      if (mounted) {
        _showMessage(
          'Foto tidak dapat diambil: ${error.description ?? error.code}',
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _pickFromGallery() async {
    if (_busy) return;
    final paymentProvider = context.read<PaymentProvider>();
    setState(() => _busy = true);
    try {
      final image = await _imagePicker.pickImage(source: ImageSource.gallery);
      if (image == null) return;
      if (!mounted) return;
      paymentProvider.setProofImage(image);
      await _releaseCamera();
      if (mounted) {
        _openPreview();
      }
    } catch (error) {
      if (mounted) _showMessage('Gambar tidak dapat dipilih: $error');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _toggleFlash() async {
    final controller = _cameraController;
    if (controller == null || !controller.value.isInitialized) return;
    final enable = !_flashEnabled;
    try {
      await controller.setFlashMode(enable ? FlashMode.torch : FlashMode.off);
      if (mounted) setState(() => _flashEnabled = enable);
    } on CameraException catch (error) {
      if (mounted) {
        _showMessage(
          'Flash tidak dapat digunakan: ${error.description ?? error.code}',
        );
      }
    }
  }

  void _openPreview() {
    Navigator.pushNamed(
      context,
      AppRoutes.previewProof,
      arguments: widget.order,
    );
  }

  Future<void> _releaseCamera() async {
    final controller = _cameraController;
    _cameraController = null;
    if (controller != null) await controller.dispose();
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  void dispose() {
    _cameraController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = _cameraController;
    return Scaffold(
      backgroundColor: const Color(0xFF17143B),
      body: SafeArea(
        child: Stack(
          children: [
            Positioned.fill(
              child:
                  controller != null && controller.value.isInitialized
                      ? CameraPreview(controller)
                      : const ColoredBox(color: Color(0xFF17143B)),
            ),
            Positioned(
              top: 8,
              left: 8,
              right: 8,
              child: Row(
                children: [
                  IconButton(
                    onPressed: () => Navigator.maybePop(context),
                    icon: const Icon(Icons.arrow_back, color: Colors.white),
                  ),
                  const Spacer(),
                  IconButton(
                    onPressed: _toggleFlash,
                    tooltip: 'Flash',
                    icon: Icon(
                      _flashEnabled ? Icons.flash_on : Icons.flash_off,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
            ),
            Positioned(
              top: 76,
              left: 24,
              right: 24,
              child: Column(
                children: [
                  const Text(
                    'Unggah Bukti',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Pastikan bukti pembayaran terlihat jelas',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.8),
                    ),
                  ),
                ],
              ),
            ),
            if (controller?.value.isInitialized ?? false)
              Center(
                child: IgnorePointer(
                  child: Container(
                    width: MediaQuery.sizeOf(context).width * 0.78,
                    height: MediaQuery.sizeOf(context).height * 0.43,
                    decoration: BoxDecoration(
                      border: Border.all(color: Colors.white, width: 2),
                    ),
                    child: const _FrameCorners(),
                  ),
                ),
              )
            else if (_cameraLoading)
              const Center(
                child: CircularProgressIndicator(color: AppColors.amber),
              )
            else
              Center(
                child: Padding(
                  padding: const EdgeInsets.all(32),
                  child: Text(
                    _cameraError ??
                        'Kamera tidak tersedia. Pilih gambar dari galeri.',
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.white),
                  ),
                ),
              ),
            Positioned(
              left: 24,
              right: 24,
              bottom: 24,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _CameraControl(
                    icon: Icons.photo_library_outlined,
                    label: 'Galeri',
                    onTap: _pickFromGallery,
                  ),
                  GestureDetector(
                    onTap: _takePhoto,
                    child: Container(
                      width: 72,
                      height: 72,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.white,
                        border: Border.all(color: Colors.white54, width: 5),
                      ),
                      child:
                          _busy
                              ? const Padding(
                                padding: EdgeInsets.all(20),
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: AppColors.purpleDark,
                                ),
                              )
                              : null,
                    ),
                  ),
                  const SizedBox(width: 56),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CameraControl extends StatelessWidget {
  const _CameraControl({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: SizedBox(
        width: 56,
        child: Column(
          children: [
            Icon(icon, color: Colors.white),
            const SizedBox(height: 4),
            Text(
              label,
              style: const TextStyle(color: Colors.white, fontSize: 11),
            ),
          ],
        ),
      ),
    );
  }
}

class _FrameCorners extends StatelessWidget {
  const _FrameCorners();

  @override
  Widget build(BuildContext context) {
    const cornerSize = 18.0;
    const cornerWidth = 3.0;
    return Stack(
      children: const [
        Positioned(
          top: 0,
          left: 0,
          child: _Corner(
            top: true,
            left: true,
            size: cornerSize,
            width: cornerWidth,
          ),
        ),
        Positioned(
          top: 0,
          right: 0,
          child: _Corner(
            top: true,
            left: false,
            size: cornerSize,
            width: cornerWidth,
          ),
        ),
        Positioned(
          bottom: 0,
          left: 0,
          child: _Corner(
            top: false,
            left: true,
            size: cornerSize,
            width: cornerWidth,
          ),
        ),
        Positioned(
          bottom: 0,
          right: 0,
          child: _Corner(
            top: false,
            left: false,
            size: cornerSize,
            width: cornerWidth,
          ),
        ),
      ],
    );
  }
}

class _Corner extends StatelessWidget {
  const _Corner({
    required this.top,
    required this.left,
    required this.size,
    required this.width,
  });

  final bool top;
  final bool left;
  final double size;
  final double width;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: DecoratedBox(
        decoration: BoxDecoration(
          border: Border(
            top:
                top
                    ? BorderSide(color: Colors.white, width: width)
                    : BorderSide.none,
            bottom:
                top
                    ? BorderSide.none
                    : BorderSide(color: Colors.white, width: width),
            left:
                left
                    ? BorderSide(color: Colors.white, width: width)
                    : BorderSide.none,
            right:
                left
                    ? BorderSide.none
                    : BorderSide(color: Colors.white, width: width),
          ),
        ),
      ),
    );
  }
}
