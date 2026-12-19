
import 'package:flutter/material.dart';
import 'api_service.dart';

class TypingAnalysisPage extends StatefulWidget {
  final bool returnResult;

  const TypingAnalysisPage({
    super.key,
    this.returnResult = false,
  });

  @override
  State<TypingAnalysisPage> createState() => _TypingAnalysisPageState();
}

class _TypingAnalysisPageState extends State<TypingAnalysisPage> {
  final TextEditingController _controller = TextEditingController();
  final TextEditingController _sleepController =
      TextEditingController(text: '7');

  final Stopwatch _stopwatch = Stopwatch();

  final String sampleText =
      'Stress can affect our daily life and concentration.';

  static const Color purple = Color(0xFF8875D9);
  static const Color lightPurple = Color(0xFFF0ECFF);
  static const Color background = Color(0xFFFCFBFF);

  String? _resultLabel;
  int? _stressScore;
  String? _stressLevel;
  String? _errorMessage;

  bool _isLoading = false;
  bool _hasStartedTyping = false;
  int _backspaceCount = 0;
  int _lastTextLength = 0;

  @override
  void initState() {
    super.initState();
    _controller.addListener(_onTextChanged);
  }

  void _onTextChanged() {
    if (!_hasStartedTyping) return;
    final currentLength = _controller.text.length;
    if (currentLength < _lastTextLength) {
      _backspaceCount += (_lastTextLength - currentLength);
    }
    _lastTextLength = currentLength;
  }

  @override
  void dispose() {
    _controller.removeListener(_onTextChanged);
    _controller.dispose();
    _sleepController.dispose();
    _stopwatch.stop();
    super.dispose();
  }

  void _startTyping() {
    _controller.clear();
    _backspaceCount = 0;
    _lastTextLength = 0;

    _stopwatch
      ..reset()
      ..start();

    setState(() {
      _hasStartedTyping = true;
      _errorMessage = null;
      _resultLabel = null;
      _stressScore = null;
      _stressLevel = null;
    });
  }

  Future<void> _analyzeTyping() async {
    final typed = _controller.text.trim();
    final sleepHours = double.tryParse(_sleepController.text);

    if (!_hasStartedTyping) {
      setState(() {
        _errorMessage = 'Please tap Start Typing first.';
      });
      return;
    }

    if (typed.isEmpty) {
      setState(() {
        _errorMessage = 'Please type the sample text first.';
      });
      return;
    }

    if (sleepHours == null || sleepHours < 0 || sleepHours > 24) {
      setState(() {
        _errorMessage = 'Enter valid sleep hours (0–24).';
      });
      return;
    }

    _stopwatch.stop();

    final elapsedSeconds =
        _stopwatch.elapsedMilliseconds / 1000.0;

    if (elapsedSeconds <= 0) {
      setState(() {
        _errorMessage = 'Typing time is too short. Try again.';
      });
      return;
    }

    final target = sampleText.trim();
    final typedChars = typed.length;

    int correctPositions = 0;

    final minLength =
        typed.length < target.length ? typed.length : target.length;

    for (int i = 0; i < minLength; i++) {
      if (typed[i] == target[i]) {
        correctPositions++;
      }
    }

    final mistakes =
        (typed.length - correctPositions).clamp(0, typed.length);

    final accuracy = target.isEmpty
        ? 0.0
        : (correctPositions / target.length * 100)
            .clamp(0.0, 100.0)
            .toDouble();

    final charsPerSec = typedChars / elapsedSeconds;

    final mistakesPerChar =
        target.isEmpty ? 0.0 : mistakes / target.length;

    final typedWords = typed
        .split(RegExp(r'\s+'))
        .where((word) => word.isNotEmpty)
        .toList();

    final targetWords = target
        .split(RegExp(r'\s+'))
        .where((word) => word.isNotEmpty)
        .toList();

    int wordMistakes = 0;

    final wordCount = typedWords.length < targetWords.length
        ? typedWords.length
        : targetWords.length;

    for (int i = 0; i < wordCount; i++) {
      if (typedWords[i] != targetWords[i]) {
        wordMistakes++;
      }
    }

    wordMistakes +=
        (typedWords.length - targetWords.length).abs();

    final wordMistakeRate = target.isEmpty
        ? 0.0
        : wordMistakes / target.length;

    final difficultyScore =
        (_backspaceCount > 0 ? _backspaceCount : mistakes).toDouble();

    setState(() {
      _isLoading = true;
      _errorMessage = null;
      _resultLabel = null;
      _stressScore = null;
      _stressLevel = null;
    });

    try {
      final result = await ApiService.analyzeTyping(
        charsPerSec: charsPerSec,
        mistakesPerChar: mistakesPerChar,
        difficultyScore: difficultyScore,
        wordMistakeRate: wordMistakeRate,
        accuracyPercent: accuracy,
        sleepHours: sleepHours,
      );

      if (!mounted) return;

      final score =
          (result['typing_stress_score'] as num?)?.toInt();
      final level = result['stress_level']?.toString();

      setState(() {
        _resultLabel = result['predicted_label']?.toString();
        _stressScore = score;
        _stressLevel = level;
      });

      // Combined Analysis-এর জন্য typing score ফেরত পাঠাবে।
      // সাধারণ Typing Analysis আগের মতোই result দেখাবে।
      if (widget.returnResult && score != null && mounted) {
        Navigator.pop<Map<String, dynamic>>(
          context,
          {
            'score': score.toDouble(),
            'level': level ?? 'Unknown',
          },
        );
      }
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _errorMessage = e.toString().replaceFirst('Exception: ', '');
      });
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  Color _levelColor() {
    switch (_stressLevel?.toLowerCase()) {
      case 'low':
        return Colors.green;
      case 'moderate':
        return Colors.orange;
      case 'high':
        return Colors.red;
      default:
        return purple;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: background,
      appBar: AppBar(
        title: const Text(
          'Typing Analysis',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: purple,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [
                    Color(0xFFA596EA),
                    Color(0xFF8875D9),
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(22),
                boxShadow: [
                  BoxShadow(
                    color: purple.withValues(alpha: 0.15),
                    blurRadius: 14,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.keyboard_alt_rounded,
                    color: Colors.white,
                    size: 38,
                  ),
                  SizedBox(height: 14),
                  Text(
                    'Typing Stress Test',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  SizedBox(height: 8),
                  Text(
                    'Analyze typing speed, mistakes and accuracy '
                    'to estimate your stress level.',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 14,
                      height: 1.5,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            _sectionTitle(
              Icons.description_outlined,
              'Read the sample text',
            ),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(17),
              decoration: BoxDecoration(
                color: lightPurple,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: const Color(0xFFDDD4FA),
                ),
              ),
              child: Text(
                sampleText,
                style: const TextStyle(
                  fontSize: 16,
                  height: 1.6,
                  color: Color(0xFF514775),
                ),
              ),
            ),
            const SizedBox(height: 20),
            _sectionTitle(
              Icons.edit_note_rounded,
              'Type the text below',
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _controller,
              maxLines: 4,
              onChanged: (_) {
                if (!_hasStartedTyping) return;

                setState(() {
                  _errorMessage = null;
                });
              },
              decoration: InputDecoration(
                hintText: 'Tap Start Typing, then type here...',
                filled: true,
                fillColor: Colors.white,
                alignLabelWithHint: true,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide.none,
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: const BorderSide(
                    color: Color(0xFFE3DDF7),
                  ),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: const BorderSide(
                    color: purple,
                    width: 1.5,
                  ),
                ),
                contentPadding: const EdgeInsets.all(16),
              ),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: _isLoading ? null : _startTyping,
              icon: const Icon(Icons.play_arrow_rounded),
              label: const Text('Start / Reset Typing'),
              style: OutlinedButton.styleFrom(
                foregroundColor: const Color(0xFF8875D9),
                side: const BorderSide(
                  color: Color(0xFFAA9BE8),
                ),
                padding: const EdgeInsets.symmetric(vertical: 15),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
            const SizedBox(height: 22),
            _sectionTitle(
              Icons.nightlight_round,
              'Sleep information',
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _sleepController,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: InputDecoration(
                labelText: 'Sleep hours last night',
                hintText: 'Example: 7',
                prefixIcon: const Icon(
                  Icons.bedtime_outlined,
                  color: Color(0xFF8875D9),
                ),
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(
                    color: Color(0xFFE3DDF7),
                  ),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(
                    color: Color(0xFFE3DDF7),
                  ),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(
                    color: purple,
                    width: 1.5,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 22),
            ElevatedButton.icon(
              onPressed: _isLoading ? null : _analyzeTyping,
              icon: _isLoading
                  ? const SizedBox(
                      height: 19,
                      width: 19,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.analytics_rounded),
              label: Text(
                _isLoading
                    ? 'Analyzing...'
                    : 'Analyze Typing Stress',
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF8875D9),
                foregroundColor: Colors.white,
                disabledBackgroundColor: Colors.grey,
                padding: const EdgeInsets.symmetric(vertical: 17),
                textStyle: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(15),
                ),
              ),
            ),
            if (_errorMessage != null) ...[
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(13),
                decoration: BoxDecoration(
                  color: Colors.red.shade50,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  _errorMessage!,
                  style: TextStyle(color: Colors.red.shade700),
                ),
              ),
            ],
            if (_stressLevel != null) ...[
              const SizedBox(height: 24),
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: const Color(0xFFE3DDF7),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: purple.withValues(alpha: 0.08),
                      blurRadius: 14,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    const Icon(
                      Icons.insights_rounded,
                      size: 38,
                      color: Color(0xFF8875D9),
                    ),
                    const SizedBox(height: 10),
                    const Text(
                      'Typing Analysis Result',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 18),
                    Text(
                      '${_stressScore ?? 0}',
                      style: TextStyle(
                        fontSize: 42,
                        fontWeight: FontWeight.bold,
                        color: _levelColor(),
                      ),
                    ),
                    const Text(
                      'Stress Score / 100',
                      style: TextStyle(color: Colors.black54),
                    ),
                    const SizedBox(height: 18),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: _levelColor().withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(30),
                      ),
                      child: Text(
                        'Stress Level: $_stressLevel',
                        style: TextStyle(
                          color: _levelColor(),
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      'Prediction: ${_resultLabel ?? "Unknown"}',
                      style: const TextStyle(fontSize: 15),
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'This is an experimental estimate, not a '
                      'validated medical assessment.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Colors.black54,
                        fontSize: 12,
                        height: 1.5,
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  Widget _sectionTitle(IconData icon, String title) {
    return Row(
      children: [
        Icon(
          icon,
          color: const Color(0xFF8875D9),
          size: 23,
        ),
        const SizedBox(width: 9),
        Expanded(
          child: Text(
            title,
            style: const TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.bold,
              color: Color(0xFF40385D),
            ),
          ),
        ),
      ],
    );
  }
}
