import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:camera/camera.dart';

import 'bluetooth.dart';

class VideoPage extends StatefulWidget {
  const VideoPage({super.key});

  @override
  State<VideoPage> createState() => _VideoPageState();
}

class _VideoPageState extends State<VideoPage> {
  bool _isRecording = false;
  bool _isChangingRecording = false;
  bool _isInitializing = true;
  String? _errorMessage;
  CameraController? _controller;
  List<CameraDescription> _cameras = [];
  int _cameraIndex = 0;
  final Stopwatch _recordingClock = Stopwatch();
  Timer? _recordingTimer;

  @override
  void initState() {
    super.initState();
    _initializeCamera();
  }

  @override
  void dispose() {
    _recordingTimer?.cancel();
    _controller?.dispose();
    super.dispose();
  }

  Future<void> _initializeCamera({int cameraIndex = 0}) async {
    setState(() {
      _isInitializing = true;
      _errorMessage = null;
    });

    await _controller?.dispose();
    _controller = null;

    try {
      if (!kIsWeb &&
          (defaultTargetPlatform == TargetPlatform.windows ||
              defaultTargetPlatform == TargetPlatform.linux ||
              defaultTargetPlatform == TargetPlatform.macOS)) {
        throw CameraException(
          'unsupportedPlatform',
          'Camera preview is not supported on this desktop platform.',
        );
      }

      if (_cameras.isEmpty) {
        _cameras = await availableCameras();
      }
      if (_cameras.isEmpty) {
        throw CameraException('noCamera', 'No cameras are available.');
      }

      final safeIndex = cameraIndex.clamp(0, _cameras.length - 1).toInt();
      _cameraIndex = safeIndex;
      final controller = CameraController(
        _cameras[_cameraIndex],
        ResolutionPreset.high,
        enableAudio: true,
      );

      await controller.initialize();
      if (!mounted) {
        await controller.dispose();
        return;
      }

      // The minimum zoom level is the widest field of view available.
      final minZoom = await controller.getMinZoomLevel();
      await controller.setZoomLevel(minZoom);

      setState(() {
        _controller = controller;
        _isInitializing = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _isInitializing = false;
        _errorMessage = 'Could not start the camera: $error';
      });
    }
  }

  Future<void> _switchCamera() async {
    if (_cameras.length < 2) return;
    await _initializeCamera(cameraIndex: (_cameraIndex + 1) % _cameras.length);
  }

  Future<void> _toggleRecording() async {
    final controller = _controller;
    if (controller == null ||
        !controller.value.isInitialized ||
        _isChangingRecording) {
      return;
    }

    final wasRecording = _isRecording;
    setState(() => _isChangingRecording = true);

    try {
      if (wasRecording) {
        await controller.stopVideoRecording();
        if (!mounted) return;
        _recordingTimer?.cancel();
        _recordingTimer = null;
        _recordingClock
          ..stop()
          ..reset();
      } else {
        await controller.startVideoRecording();
        if (!mounted) return;
        _recordingClock
          ..reset()
          ..start();
        _recordingTimer = Timer.periodic(const Duration(seconds: 1), (_) {
          if (mounted) setState(() {});
        });
      }
      if (!mounted) return;
      setState(() {
        _isRecording = !wasRecording;
        _errorMessage = null;
      });
    } catch (error) {
      if (!mounted) return;
      _showRecordingError('Could not change recording: $error');
    } finally {
      if (mounted) setState(() => _isChangingRecording = false);
    }

    try {
      if (BluetoothPeripheral.isConnected()) {
        await BluetoothPeripheral.sendData(wasRecording ? 'stop' : 'start');
      }
    } catch (error) {
      if (!mounted) return;
      _showRecordingError(
        'Recording changed, but Bluetooth notification failed: $error',
      );
    }
  }

  void _showRecordingError(String message) {
    setState(() => _errorMessage = message);
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  String _formatRecordingDuration() {
    final elapsed = _recordingClock.elapsed;
    final hours = elapsed.inHours;
    final minutes = elapsed.inMinutes.remainder(60);
    final seconds = elapsed.inSeconds.remainder(60);
    if (hours > 0) {
      return '${hours.toString().padLeft(2, '0')}:'
          '${minutes.toString().padLeft(2, '0')}:'
          '${seconds.toString().padLeft(2, '0')}';
    }
    return '${elapsed.inMinutes.toString().padLeft(2, '0')}:'
        '${seconds.toString().padLeft(2, '0')}';
  }

  Widget _buildCameraCard() {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: const Color(0xFF18201E),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: SizedBox.expand(child: _buildCameraPreview()),
          ),
          Positioned(
            top: 16,
            left: 16,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: _isRecording
                    ? Colors.red
                    : Colors.black.withValues(alpha: 0.45),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                child: Text(
                  _isRecording ? 'REC  ${_formatRecordingDuration()}' : 'READY',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRecordingButton(
    ColorScheme colorScheme, {
    required bool isLandscape,
  }) {
    final label = _isRecording ? 'Stop Recording' : 'Start Recording';
    final onPressed =
        _controller?.value.isInitialized == true &&
            !_isInitializing &&
            !_isChangingRecording
        ? _toggleRecording
        : null;
    final backgroundColor = _isRecording
        ? colorScheme.error
        : colorScheme.primary;
    final icon = Icon(
      _isRecording ? Icons.stop : Icons.fiber_manual_record,
      semanticLabel: label,
    );

    if (isLandscape) {
      return FractionallySizedBox(
        heightFactor: 0.9,
        child: SizedBox(
          width: 65,
          child: Tooltip(
            message: label,
            child: FilledButton(
              onPressed: onPressed,
              style: FilledButton.styleFrom(
                backgroundColor: backgroundColor,
                foregroundColor: Colors.white,
                padding: EdgeInsets.zero,
                minimumSize: const Size(65, 65),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(32),
                ),
              ),
              child: icon,
            ),
          ),
        ),
      );
    }

    return FractionallySizedBox(
      widthFactor: 0.9,
      child: SizedBox(
        height: 65,
        child: Tooltip(
          message: label,
          child: FilledButton.icon(
            onPressed: onPressed,
            style: FilledButton.styleFrom(
              backgroundColor: backgroundColor,
              foregroundColor: Colors.white,
              minimumSize: const Size.fromHeight(65),
            ),
            icon: icon,
            label: Text(label),
          ),
        ),
      ),
    );
  }

  Widget _buildCameraPreview() {
    if (_isInitializing) {
      return const ColoredBox(
        color: Color(0xFF18201E),
        child: Center(child: CircularProgressIndicator(color: Colors.white)),
      );
    }

    final controller = _controller;
    if (controller == null || !controller.value.isInitialized) {
      return ColoredBox(
        color: const Color(0xFF18201E),
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text(
              _errorMessage ?? 'Camera unavailable',
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white),
            ),
          ),
        ),
      );
    }

    return ValueListenableBuilder<CameraValue>(
      valueListenable: controller,
      builder: (context, value, child) {
        if (!value.isInitialized) {
          return const ColoredBox(
            color: Color(0xFF18201E),
            child: Center(
              child: CircularProgressIndicator(color: Colors.white),
            ),
          );
        }

        final orientation = value.isRecordingVideo
            ? value.recordingOrientation!
            : value.previewPauseOrientation ??
                  value.lockedCaptureOrientation ??
                  value.deviceOrientation;
        final isLandscape =
            orientation == DeviceOrientation.landscapeLeft ||
            orientation == DeviceOrientation.landscapeRight;
        final aspectRatio = isLandscape
            ? value.aspectRatio
            : 1 / value.aspectRatio;

        return FittedBox(
          fit: BoxFit.cover,
          child: SizedBox(
            width: aspectRatio,
            height: 1,
            child: CameraPreview(controller),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final isLandscape =
        MediaQuery.orientationOf(context) == Orientation.landscape;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Record video'),
        actions: [
          IconButton(
            onPressed:
                _cameras.length > 1 &&
                    !_isInitializing &&
                    !_isRecording &&
                    !_isChangingRecording
                ? _switchCamera
                : null,
            icon: const Icon(Icons.flip_camera_ios_outlined),
            tooltip: 'Switch camera',
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: isLandscape
            ? Row(
                children: [
                  Expanded(child: _buildCameraCard()),
                  const SizedBox(width: 16),
                  SizedBox(
                    width: 65,
                    child: Align(
                      alignment: Alignment.centerRight,
                      child: _buildRecordingButton(
                        colorScheme,
                        isLandscape: true,
                      ),
                    ),
                  ),
                ],
              )
            : Column(
                children: [
                  Expanded(child: _buildCameraCard()),
                  const SizedBox(height: 16),
                  _buildRecordingButton(colorScheme, isLandscape: false),
                ],
              ),
      ),
    );
  }
}
