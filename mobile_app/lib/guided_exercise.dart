
import 'package:flutter/material.dart';

class GuidedExercisePage extends StatefulWidget {
  final String type;

  const GuidedExercisePage({
    super.key,
    required this.type,
  });

  @override
  State<GuidedExercisePage> createState() =>
      _GuidedExercisePageState();
}

class _GuidedExercisePageState
    extends State<GuidedExercisePage> {
  int currentStep = 0;

  static const Color purple = Color(0xFF7663E9);

  final List<String> breathingSteps = [
    'Find a quiet and comfortable place. Sit down and relax your shoulders.',
    'Breathe in gently through your nose. Do not force a deep breath.',
    'Breathe out slowly and comfortably. Let your body relax.',
    'Continue breathing gently at a comfortable pace.',
    'Notice how your body feels. Return to your normal breathing.',
  ];

  final List<String> groundingSteps = [
    'Pause for a moment and take a comfortable position.',
    'Look around and notice 5 things you can see.',
    'Notice 4 things you can physically feel.',
    'Listen carefully and identify 3 things you can hear.',
    'Notice 2 things you can smell and 1 thing you can taste.',
    'Take a moment to notice your surroundings and how you feel.',
  ];

  bool get isBreathing => widget.type == 'breathing';

  List<String> get steps {
    return isBreathing ? breathingSteps : groundingSteps;
  }

  String get exerciseTitle {
    return isBreathing ? 'Slow Breathing' : 'Grounding Exercise';
  }

  @override
  Widget build(BuildContext context) {
    final bool isLastStep = currentStep == steps.length - 1;

    return Scaffold(
      backgroundColor: const Color(0xFFF7F5FF),
      appBar: AppBar(
        title: const Text('Guided Exercise'),
        backgroundColor: const Color(0xFFF7F5FF),
        elevation: 0,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(22),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 20),

              Center(
                child: Icon(
                  isBreathing
                      ? Icons.air_rounded
                      : Icons.spa_rounded,
                  size: 75,
                  color: purple,
                ),
              ),

              const SizedBox(height: 24),

              Center(
                child: Text(
                  exerciseTitle,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 25,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF252238),
                  ),
                ),
              ),

              const SizedBox(height: 12),

              Center(
                child: Text(
                  isBreathing
                      ? 'Take a few minutes to relax.'
                      : 'Bring your attention to the present moment.',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 14,
                    color: Color(0xFF777383),
                  ),
                ),
              ),

              const SizedBox(height: 35),

              Text(
                'Step ${currentStep + 1} of ${steps.length}',
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: purple,
                ),
              ),

              const SizedBox(height: 12),

              LinearProgressIndicator(
                value: (currentStep + 1) / steps.length,
                backgroundColor: const Color(0xFFE6E0FA),
                color: purple,
                minHeight: 8,
                borderRadius: BorderRadius.circular(10),
              ),

              const SizedBox(height: 30),

              Container(
                width: double.infinity,
                constraints: const BoxConstraints(
                  minHeight: 180,
                ),
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: const Color(0xFFECE8FA),
                  ),
                ),
                child: Center(
                  child: Text(
                    steps[currentStep],
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 19,
                      height: 1.6,
                      fontWeight: FontWeight.w500,
                      color: Color(0xFF252238),
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 25),

              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: currentStep == 0
                          ? null
                          : () {
                              setState(() {
                                currentStep--;
                              });
                            },
                      child: const Text('Previous'),
                    ),
                  ),

                  const SizedBox(width: 12),

                  Expanded(
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: purple,
                        foregroundColor: Colors.white,
                      ),
                      onPressed: () {
                        if (isLastStep) {
                          Navigator.pop(context);
                        } else {
                          setState(() {
                            currentStep++;
                          });
                        }
                      },
                      child: Text(
                        isLastStep ? 'Finish' : 'Next',
                      ),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 12),

              const Center(
                child: Text(
                  'If you feel uncomfortable or dizzy, stop and breathe normally.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 11,
                    color: Color(0xFF777383),
                  ),
                ),
              ),

              const SizedBox(height: 12),
            ],
          ),
        ),
      ),
    );
  }
}

