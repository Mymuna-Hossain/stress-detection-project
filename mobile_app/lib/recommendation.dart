
import 'package:flutter/material.dart';
import 'guided_exercise.dart';

class RecommendationWidget extends StatelessWidget {
  final String stressLevel;

  const RecommendationWidget({
    super.key,
    required this.stressLevel,
  });

  @override
  Widget build(BuildContext context) {
    final level = stressLevel.trim().toLowerCase();

    String title;
    List<String> tips;
    String? exercise;

    if (level == 'low') {
      title = 'Maintain Your Well-being';

      tips = [
        'Maintain a regular sleep schedule.',
        'Take a short walk or do light exercise.',
        'Drink enough water and eat balanced meals.',
        'Spend time on hobbies and with people you trust.',
      ];
    } else if (level == 'moderate') {
      title = 'Manage Your Stress';
      exercise = 'breathing';

      tips = [
        'Take short breaks during stressful activities.',
        'Try slow and comfortable breathing.',
        'Practice mindfulness or meditation.',
        'Take a 10–15 minute walk.',
        'Talk to someone you trust.',
      ];
    } else if (level == 'high') {
      title = 'Take Time to Calm Yourself';
      exercise = 'grounding';

      tips = [
        'Move to a quiet and comfortable place.',
        'Pause the stressful activity for a while.',
        'Try a grounding exercise.',
        'Reach out to someone you trust.',
        'Consider professional support if stress continues or affects daily life.',
      ];
    } else {
      title = 'Recommendations Unavailable';

      tips = [
        'Complete the stress analysis to get recommendations.',
      ];
    }

    return Card(
      color: Colors.white,
      elevation: 0,
      margin: const EdgeInsets.symmetric(vertical: 12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(
          color: Color(0xFFECE8FA),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Recommendation Title
            Text(
              title,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Color(0xFF252238),
              ),
            ),

            const SizedBox(height: 14),

            // Recommendation Tips
            ...tips.map(
              (tip) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      Icons.check_circle_outline,
                      size: 19,
                      color: Color(0xFF7663E9),
                    ),
                    const SizedBox(width: 9),
                    Expanded(
                      child: Text(
                        tip,
                        style: const TextStyle(
                          fontSize: 14,
                          height: 1.4,
                          color: Color(0xFF252238),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Guided Exercise Button
            if (exercise != null) ...[
              const SizedBox(height: 10),

              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton.icon(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) {
                          return GuidedExercisePage(
                            type: exercise!,
                          );
                        },
                      ),
                    );
                  },
                  icon: const Icon(Icons.spa_rounded),
                  label: const Text(
                    'Start Exercise',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF7663E9),
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
            ],

            const SizedBox(height: 12),

            // Disclaimer
            const Text(
              'These are general self-care suggestions, '
              'not a medical diagnosis or treatment.',
              style: TextStyle(
                fontSize: 12,
                height: 1.4,
                color: Color(0xFF777383),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
