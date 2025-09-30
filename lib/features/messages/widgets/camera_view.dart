import 'package:flutter/material.dart';
import 'dart:io';
import '../../../core/services/camera_service.dart';

class CameraView extends StatefulWidget {
  final Function(File) onPhotoTaken;
  final Function(File) onVideoRecorded;

  const CameraView({
    super.key,
    required this.onPhotoTaken,
    required this.onVideoRecorded,
  });

  @override
  State<CameraView> createState() => _CameraViewState();
}

class _CameraViewState extends State<CameraView> with TickerProviderStateMixin {
  final CameraService _cameraService = CameraService.instance;
  late AnimationController _recordingAnimationController;
  CameraState _cameraState = CameraState.uninitialized;
  FlashMode _currentFlashMode = FlashMode.auto;
  bool _isBackCamera = true;

  @override
  void initState() {
    super.initState();
    _recordingAnimationController = AnimationController(
      duration: const Duration(milliseconds: 1000),
      vsync: this,
    );

    _initializeCamera();
    _listenToCameraState();
  }

  @override
  void dispose() {
    _recordingAnimationController.dispose();
    _cameraService.dispose();
    super.dispose();
  }

  void _initializeCamera() async {
    final success = await _cameraService.initialize();
    if (!success) {
      _showError('Failed to initialize camera');
    }
  }

  void _listenToCameraState() {
    _cameraService.stateStream.listen((state) {
      if (mounted) {
        setState(() {
          _cameraState = state;
        });

        if (state == CameraState.recordingVideo) {
          _recordingAnimationController.repeat(reverse: true);
        } else {
          _recordingAnimationController.stop();
        }
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final size = MediaQuery.of(context).size;

    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          // Camera preview
          _buildCameraPreview(size),

          // Top controls
          Positioned(
            top: MediaQuery.of(context).padding.top + 10,
            left: 0,
            right: 0,
            child: _buildTopControls(theme),
          ),

          // Bottom controls
          Positioned(
            bottom: MediaQuery.of(context).padding.bottom + 20,
            left: 0,
            right: 0,
            child: _buildBottomControls(theme),
          ),

          // State overlay
          if (_cameraState == CameraState.initializing ||
              _cameraState == CameraState.takingPhoto ||
              _cameraState == CameraState.switchingCamera)
            _buildStateOverlay(theme),
        ],
      ),
    );
  }

  Widget _buildCameraPreview(Size size) {
    if (_cameraState == CameraState.uninitialized ||
        _cameraState == CameraState.initializing ||
        _cameraState == CameraState.error) {
      return Container(
        width: size.width,
        height: size.height,
        color: Colors.black,
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (_cameraState == CameraState.initializing)
                const CircularProgressIndicator(color: Colors.white)
              else if (_cameraState == CameraState.error)
                const Icon(Icons.error, color: Colors.red, size: 64),
              const SizedBox(height: 16),
              Text(
                _cameraState.displayName,
                style: const TextStyle(color: Colors.white, fontSize: 16),
              ),
            ],
          ),
        ),
      );
    }

    // TODO: Replace with actual camera preview widget
    return Container(
      width: size.width,
      height: size.height,
      color: Colors.grey[800],
      child: const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.camera_alt, color: Colors.white, size: 100),
            SizedBox(height: 16),
            Text(
              'Camera Preview\n(Simulated)',
              style: TextStyle(color: Colors.white, fontSize: 18),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTopControls(ThemeData theme) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            // Close button
            IconButton(
              onPressed: () => Navigator.of(context).pop(),
              icon: const Icon(Icons.close, color: Colors.white, size: 30),
            ),

            // Flash mode button
            IconButton(
              onPressed: _toggleFlashMode,
              icon: Icon(
                _getFlashIcon(_currentFlashMode),
                color: Colors.white,
                size: 30,
              ),
            ),

            // Switch camera button
            IconButton(
              onPressed: _switchCamera,
              icon: const Icon(Icons.flip_camera_ios, color: Colors.white, size: 30),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBottomControls(ThemeData theme) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 40),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          // Gallery button
          IconButton(
            onPressed: _openGallery,
            icon: Container(
              width: 50,
              height: 50,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.3),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(Icons.photo_library, color: Colors.white, size: 25),
            ),
          ),

          // Capture button
          GestureDetector(
            onTap: _cameraState.canTakePhoto ? _takePhoto : null,
            onLongPressStart: _cameraState.canStartRecording ? (_) => _startVideoRecording() : null,
            onLongPressEnd: _cameraState.canStopRecording ? (_) => _stopVideoRecording() : null,
            child: AnimatedBuilder(
              animation: _recordingAnimationController,
              builder: (context, child) {
                return Container(
                  width: 80,
                  height: 80,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: _cameraState == CameraState.recordingVideo
                        ? Colors.red.withValues(alpha: 0.3 + (0.7 * _recordingAnimationController.value))
                        : Colors.white.withValues(alpha: 0.3),
                    border: Border.all(color: Colors.white, width: 4),
                  ),
                  child: Center(
                    child: Container(
                      width: _cameraState == CameraState.recordingVideo ? 30 : 60,
                      height: _cameraState == CameraState.recordingVideo ? 30 : 60,
                      decoration: BoxDecoration(
                        shape: _cameraState == CameraState.recordingVideo
                            ? BoxShape.rectangle
                            : BoxShape.circle,
                        color: _cameraState == CameraState.recordingVideo
                            ? Colors.red
                            : Colors.white,
                        borderRadius: _cameraState == CameraState.recordingVideo
                            ? BorderRadius.circular(4)
                            : null,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),

          // Mode switch (Photo/Video)
          IconButton(
            onPressed: () {
              // TODO: Implement mode switching
            },
            icon: Container(
              width: 50,
              height: 50,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.3),
                borderRadius: BorderRadius.circular(25),
              ),
              child: const Icon(Icons.videocam, color: Colors.white, size: 25),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStateOverlay(ThemeData theme) {
    return Container(
      color: Colors.black.withValues(alpha: 0.5),
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const CircularProgressIndicator(color: Colors.white),
            const SizedBox(height: 16),
            Text(
              _cameraState.displayName,
              style: const TextStyle(color: Colors.white, fontSize: 18),
            ),
          ],
        ),
      ),
    );
  }

  void _takePhoto() async {
    try {
      final photoFile = await _cameraService.takePhoto();
      if (photoFile != null) {
        widget.onPhotoTaken(photoFile);
        Navigator.of(context).pop();
      }
    } catch (e) {
      _showError('Failed to take photo: $e');
    }
  }

  void _startVideoRecording() async {
    try {
      final success = await _cameraService.startVideoRecording();
      if (!success) {
        _showError('Failed to start video recording');
      }
    } catch (e) {
      _showError('Video recording error: $e');
    }
  }

  void _stopVideoRecording() async {
    try {
      final videoFile = await _cameraService.stopVideoRecording();
      if (videoFile != null) {
        widget.onVideoRecorded(videoFile);
        Navigator.of(context).pop();
      }
    } catch (e) {
      _showError('Failed to stop video recording: $e');
    }
  }

  void _switchCamera() async {
    try {
      await _cameraService.switchCamera();
      setState(() {
        _isBackCamera = !_isBackCamera;
      });
    } catch (e) {
      _showError('Failed to switch camera: $e');
    }
  }

  void _toggleFlashMode() {
    final modes = FlashMode.values;
    final currentIndex = modes.indexOf(_currentFlashMode);
    final nextIndex = (currentIndex + 1) % modes.length;
    final nextMode = modes[nextIndex];

    setState(() {
      _currentFlashMode = nextMode;
    });

    _cameraService.setFlashMode(nextMode);
  }

  void _openGallery() {
    // TODO: Open gallery picker
    Navigator.of(context).pop();
  }

  void _showError(String message) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  IconData _getFlashIcon(FlashMode mode) {
    switch (mode) {
      case FlashMode.off:
        return Icons.flash_off;
      case FlashMode.auto:
        return Icons.flash_auto;
      case FlashMode.always:
        return Icons.flash_on;
      case FlashMode.torch:
        return Icons.highlight;
    }
  }
}