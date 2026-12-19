
import 'dart:async';
import 'dart:convert';

import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

class FaceAnalysisPage extends StatefulWidget {
  final bool returnResult;

  const FaceAnalysisPage({
    super.key,
    this.returnResult = false,
  });

  @override
  State<FaceAnalysisPage> createState() => _FaceAnalysisPageState();
}

class _FaceAnalysisPageState extends State<FaceAnalysisPage> {
  static const String webApiUrl =
      'https://stress-detection-backend-1.onrender.com/api/face-analysis/';

  static const String androidApiUrl =
       'https://stress-detection-backend-1.onrender.com/api/face-analysis/';

  String get apiUrl => kIsWeb ? webApiUrl : androidApiUrl;

  static const Color primaryColor = Color(0xFF7663E9);
  static const Color backgroundColor = Color(0xFFF7F5FF);

  CameraController? _controller;

  String message = 'Click Start Camera to begin.';
  bool cameraReady = false;
  bool loading = false;
  bool takingPicture = false;

  String? dominantEmotion;
  double? faceStressScore;
  String? faceStressLevel;
  Map<String, dynamic>? emotionScores;

  Future<void> startCamera() async {
    if (loading) return;

    setState(() {
      loading = true;
      message = 'Connecting to camera...';
    });

    try {
      await stopCamera();

      final cameras = await availableCameras();

      if (cameras.isEmpty) {
        throw Exception('No camera found on this device.');
      }

      final selectedCamera = cameras.firstWhere(
        (camera) =>
            camera.lensDirection == CameraLensDirection.front,
        orElse: () => cameras.first,
      );

      final newController = CameraController(
        selectedCamera,
        ResolutionPreset.medium,
        enableAudio: false,
      );

      _controller = newController;

      await newController.initialize();

      if (!mounted) {
        await newController.dispose();
        return;
      }

      setState(() {
        cameraReady = true;
        message = 'Camera ready. Position your face.';
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        cameraReady = false;
        message =
            'Could not open the camera. Please allow camera permission and try again.';
      });
    } finally {
      if (mounted) {
        setState(() {
          loading = false;
        });
      }
    }
  }

  Future<void> stopCamera() async {
    final oldController = _controller;

    _controller = null;
    cameraReady = false;

    if (oldController != null) {
      await oldController.dispose();
    }
  }

  Future<void> takePicture() async {
    final controller = _controller;

    if (controller == null ||
        !cameraReady ||
        loading ||
        !controller.value.isInitialized ||
        controller.value.isTakingPicture) {
      return;
    }

    setState(() {
      loading = true;
      takingPicture = true;
      message = 'Capturing image and analyzing...';

      dominantEmotion = null;
      faceStressScore = null;
      faceStressLevel = null;
      emotionScores = null;
    });

    try {
      final XFile imageFile = await controller.takePicture();

      final imageBytes = await imageFile.readAsBytes();

      final request = http.MultipartRequest(
        'POST',
        Uri.parse(apiUrl),
      );

      request.headers['Accept'] = 'application/json';

      request.files.add(
        http.MultipartFile.fromBytes(
          'image',
          imageBytes,
          filename: 'face.jpg',
        ),
      );

      final streamedResponse = await request
          .send()
          .timeout(const Duration(seconds: 60));

      final responseText =
          await streamedResponse.stream.bytesToString();

      if (streamedResponse.statusCode == 502 ||
          streamedResponse.statusCode == 503) {
        throw Exception(
          'Service is starting up. Please wait a moment and try again.',
        );
      }

      if (streamedResponse.statusCode >= 500) {
        throw Exception(
          'Could not analyze your photo right now. Please try again.',
        );
      }

      if (responseText.isEmpty) {
        throw Exception(
          'Could not analyze your photo right now. Please try again.',
        );
      }

      dynamic decoded;
      try {
        decoded = jsonDecode(responseText);
      } catch (_) {
        throw Exception(
          'Could not analyze your photo right now. Please try again.',
        );
      }

      if (decoded is! Map) {
        throw Exception(
          'Could not analyze your photo right now. Please try again.',
        );
      }

      final data = Map<String, dynamic>.from(decoded);

      if (streamedResponse.statusCode < 200 ||
          streamedResponse.statusCode >= 300) {
        throw Exception(
          data['error']?.toString() ??
              'Could not analyze your photo right now. Please try again.',
        );
      }

      if (!mounted) return;

      final score =
          (data['face_stress_score'] as num?)?.toDouble();

      final level = data['face_stress_level']?.toString();

      setState(() {
        dominantEmotion =
            data['dominant_emotion']?.toString();

        faceStressScore = score;
        faceStressLevel = level;

        if (data['emotion_scores'] is Map) {
          emotionScores = Map<String, dynamic>.from(
            data['emotion_scores'],
          );
        }

        message = 'Image analyzed successfully.';
      });

      if (widget.returnResult && score != null && mounted) {
        await stopCamera();

        if (mounted) {
          Navigator.pop<Map<String, dynamic>>(
            context,
            {
              'score': score,
              'level': level ?? 'Unknown',
            },
          );
        }
      }
    } on TimeoutException {
      if (!mounted) return;

      setState(() {
        message = 'Connection timed out. Please try again.';
      });
    } on http.ClientException {
      if (!mounted) return;

      setState(() {
        message =
            'No internet connection. Please check your network and try again.';
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        message = e.toString().replaceFirst('Exception: ', '');
      });
    } finally {
      if (mounted) {
        setState(() {
          loading = false;
          takingPicture = false;
        });
      }
    }
  }

  Color get levelColor {
    switch (faceStressLevel?.toLowerCase()) {
      case 'low':
        return Colors.green;
      case 'moderate':
        return Colors.orange;
      case 'high':
        return Colors.red;
      default:
        return primaryColor;
    }
  }

  Widget resultRow(
    String title,
    String value, {
    Color? valueColor,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Text(
              title,
              style: const TextStyle(fontSize: 14),
            ),
          ),
          const SizedBox(width: 12),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: valueColor ?? Colors.black87,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget buildResultCard() {
    if (faceStressLevel == null) {
      return const SizedBox.shrink();
    }

    return Card(
      color: Colors.white,
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Your Analysis Result',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            Center(
              child: Container(
                width: 112,
                height: 112,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: levelColor.withValues(alpha: 0.10),
                  border: Border.all(
                    color: levelColor,
                    width: 3,
                  ),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      faceStressScore?.toStringAsFixed(2) ?? 'N/A',
                      style: TextStyle(
                        fontSize: 27,
                        fontWeight: FontWeight.bold,
                        color: levelColor,
                      ),
                    ),
                    const Text(
                      'Stress Score',
                      style: TextStyle(fontSize: 12),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            resultRow(
              'Dominant Emotion',
              dominantEmotion ?? 'N/A',
            ),
            const Divider(),
            resultRow(
              'Stress Level',
              faceStressLevel!,
              valueColor: levelColor,
            ),
            if (emotionScores != null) ...[
              const Divider(height: 24),
              const Text(
                'Emotion Scores',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 6),
              ...emotionScores!.entries.map((entry) {
                final value = entry.value;

                final formatted = value is num
                    ? value.toStringAsFixed(2)
                    : value.toString();

                return resultRow(
                  entry.key,
                  '$formatted%',
                );
              }),
            ],
            const SizedBox(height: 10),
            const Text(
              'Experimental estimate from facial emotion. '
              'This is not a medical diagnosis.',
              style: TextStyle(
                fontSize: 12,
                color: Colors.black54,
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: backgroundColor,
      appBar: AppBar(
        title: const Text(
          'Face Analysis',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: backgroundColor,
        foregroundColor: const Color(0xFF292344),
        elevation: 0,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Position your face inside the camera',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF292344),
                ),
              ),
              const SizedBox(height: 16),
              Center(
                child: Container(
                  width: double.infinity,
                  constraints: const BoxConstraints(
                    maxWidth: 340,
                  ),
                  height: 240,
                  clipBehavior: Clip.antiAlias,
                  decoration: BoxDecoration(
                    color: Colors.black12,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: primaryColor.withValues(alpha: 0.25),
                      width: 1.5,
                    ),
                  ),
                  child: cameraReady && _controller != null
                      ? Center(
                          child: CameraPreview(_controller!),
                        )
                      : Center(
                          child: loading
                              ? const CircularProgressIndicator(
                                  color: primaryColor,
                                )
                              : const Icon(
                                  Icons.camera_alt_outlined,
                                  size: 55,
                                  color: primaryColor,
                                ),
                        ),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                message,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 13,
                  color: Colors.black54,
                ),
              ),
              const SizedBox(height: 14),
              SizedBox(
                height: 44,
                child: OutlinedButton.icon(
                  onPressed: loading ? null : startCamera,
                  icon: const Icon(Icons.videocam_outlined),
                  label: Text(
                    loading ? 'Please wait...' : 'Start Camera',
                  ),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: primaryColor,
                    side: const BorderSide(color: primaryColor),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 9),
              SizedBox(
                height: 46,
                child: ElevatedButton.icon(
                  onPressed: cameraReady && !loading
                      ? takePicture
                      : null,
                  icon: takingPicture
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.camera_alt),
                  label: Text(
                    takingPicture
                        ? 'Analyzing...'
                        : 'Capture & Analyze',
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: primaryColor,
                    foregroundColor: Colors.white,
                    disabledBackgroundColor: Colors.grey.shade300,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              buildResultCard(),
            ],
          ),
        ),
      ),
    );
  }
}
