
import 'dart:async';
import 'dart:convert';
import 'dart:io' show Platform;

import 'package:cross_file/cross_file.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:record/record.dart';
import 'package:path_provider/path_provider.dart';

class VoiceAnalysisPage extends StatefulWidget {
  final bool returnResult;

  const VoiceAnalysisPage({
    super.key,
    this.returnResult = false,
  });

  @override
  State<VoiceAnalysisPage> createState() => _VoiceAnalysisPageState();
}

class _VoiceAnalysisPageState extends State<VoiceAnalysisPage> {
  final AudioRecorder _recorder = AudioRecorder();

  bool isRecording = false;
  bool isLoading = false;

  String status = 'Tap Start Recording and speak for 10–15 seconds.';
  String? predictedEmotion;
  double? stressScore;
  String? stressLevel;

  // Online Render Backend URL
  String get apiUrl {
    return 'https://stress-detection-backend-1.onrender.com/api/voice-analysis/';
  }

  Future<void> startRecording() async {
    try {
      final hasPermission = await _recorder.hasPermission();

      if (!hasPermission) {
        if (!mounted) return;

        setState(() {
          status =
              'Microphone permission denied. Allow microphone access.';
        });
        return;
      }

      String? recordingPath;

      if (!kIsWeb && Platform.isAndroid) {
        final directory = await getTemporaryDirectory();
        recordingPath = '${directory.path}/voice_recording.wav';
      } else if (!kIsWeb) {
        final directory = await getTemporaryDirectory();
        recordingPath = '${directory.path}/voice_recording.wav';
      }

      await _recorder.start(
        const RecordConfig(
          encoder: AudioEncoder.wav,
          sampleRate: 44100,
          numChannels: 1,
        ),
        path: recordingPath ?? 'voice_recording.wav',
      );

      if (!mounted) return;

      setState(() {
        isRecording = true;
        predictedEmotion = null;
        stressScore = null;
        stressLevel = null;
        status = 'Recording... Speak clearly.';
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        status =
            'Could not start recording. Please allow microphone access and try again.';
      });
    }
  }

  Future<void> stopAndAnalyze() async {
    try {
      final path = await _recorder.stop();

      if (!mounted) return;

      setState(() {
        isRecording = false;
        isLoading = true;
        status = 'Sending voice for analysis...';
      });

      if (path == null) {
        throw Exception('No recording was created.');
      }

      final audioBytes = await XFile(path).readAsBytes();

      final request = http.MultipartRequest(
        'POST',
        Uri.parse(apiUrl),
      );

      request.files.add(
        http.MultipartFile.fromBytes(
          'audio',
          audioBytes,
          filename: 'voice_recording.wav',
        ),
      );

      final streamedResponse = await request
          .send()
          .timeout(const Duration(seconds: 60));
      final response = await http.Response.fromStream(streamedResponse);

      if (response.statusCode == 502 || response.statusCode == 503) {
        throw Exception(
          'Service is starting up. Please wait a moment and try again.',
        );
      }

      if (response.statusCode >= 500) {
        throw Exception(
          'Could not analyze your voice right now. Please try again.',
        );
      }

      dynamic decoded;
      try {
        decoded = jsonDecode(response.body);
      } catch (_) {
        throw Exception(
          'Could not analyze your voice right now. Please try again.',
        );
      }

      if (decoded is! Map) {
        throw Exception(
          'Could not analyze your voice right now. Please try again.',
        );
      }

      final data = Map<String, dynamic>.from(decoded);

      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw Exception(
          data['error']?.toString() ??
              'Could not analyze your voice right now. Please try again.',
        );
      }
      final score =
          (data['voice_stress_score'] as num?)?.toDouble();
      final level = data['stress_level']?.toString();

      if (!mounted) return;

      setState(() {
        predictedEmotion = data['predicted_emotion']?.toString();
        stressScore = score;
        stressLevel = level;
        status = 'Voice analysis completed.';
      });

      // Combined Analysis-এর জন্য voice score ফেরত পাঠাবে।
      if (widget.returnResult && score != null && mounted) {
        Navigator.pop<Map<String, dynamic>>(
          context,
          {
            'score': score,
            'level': level ?? 'Unknown',
          },
        );
      }
    } on TimeoutException {
      if (!mounted) return;

      setState(() {
        status = 'Connection timed out. Please try again.';
      });
    } on http.ClientException {
      if (!mounted) return;

      setState(() {
        status =
            'No internet connection. Please check your network and try again.';
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        status = e.toString().replaceFirst('Exception: ', '');
      });
    } finally {
      if (mounted) {
        setState(() {
          isLoading = false;
        });
      }
    }
  }

  @override
  void dispose() {
    _recorder.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Voice Analysis'),
        centerTitle: true,
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 500),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(
                  Icons.mic,
                  size: 75,
                  color: Colors.deepPurple,
                ),
                const SizedBox(height: 16),
                const Text(
                  'Voice Stress Analysis',
                  style: TextStyle(
                    fontSize: 23,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 10),
                const Text(
                  'Speak naturally for 10–15 seconds.',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: isLoading
                        ? null
                        : (isRecording
                            ? stopAndAnalyze
                            : startRecording),
                    icon: Icon(
                      isRecording ? Icons.stop : Icons.mic,
                    ),
                    label: Text(
                      isRecording ? 'Stop & Analyze' : 'Start Recording',
                    ),
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                if (isLoading) const CircularProgressIndicator(),
                Text(
                  status,
                  textAlign: TextAlign.center,
                ),
                if (predictedEmotion != null) ...[
                  const SizedBox(height: 24),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Analysis Result',
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 14),
                          Text('Predicted emotion: $predictedEmotion'),
                          const SizedBox(height: 8),
                          Text(
                            'Voice stress score: '
                            '${stressScore?.toStringAsFixed(2) ?? "N/A"}',
                          ),
                          const SizedBox(height: 8),
                          Text('Stress level: ${stressLevel ?? "N/A"}'),
                          const SizedBox(height: 12),
                          const Text(
                            'This is an experimental estimate, not a medical diagnosis.',
                            style: TextStyle(fontSize: 12),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
