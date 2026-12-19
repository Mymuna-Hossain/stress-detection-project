
import 'package:flutter/material.dart';
import 'api_service.dart';
import 'face_analysis.dart';
import 'voice_analysis.dart';
import 'typing_analysis.dart';
import 'recommendation.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  ApiService.warmUpServer();
  runApp(const StressDetectionApp());
}

// ==================================================
// MAIN APP
// ==================================================

class StressDetectionApp extends StatelessWidget {
  const StressDetectionApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Stress Detection',
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: const Color(0xFFF7F5FF),
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF7663E9),
        ),
      ),
      home: const AuthGate(),
    );
  }
}

// ==================================================
// AUTH GATE
// Checks whether user is logged in
// ==================================================

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<String?>(
      future: ApiService.getAccessToken(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            backgroundColor: Color(0xFFF7F5FF),
            body: Center(
              child: CircularProgressIndicator(
                color: Color(0xFF7663E9),
              ),
            ),
          );
        }

        if (snapshot.hasData && snapshot.data != null) {
          return const HomePage();
        }

        return const LoginPage();
      },
    );
  }
}

// ==================================================
// LOGIN PAGE
// ==================================================

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final usernameController = TextEditingController();
  final passwordController = TextEditingController();

  bool loading = false;
  bool obscurePassword = true;

  static const Color purple = Color(0xFF7663E9);

  Future<void> handleLogin() async {
    final username = usernameController.text.trim();
    final password = passwordController.text;

    if (username.isEmpty || password.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter username and password.'),
        ),
      );
      return;
    }

    setState(() => loading = true);

    try {
      await ApiService.login(
           username: username,
           password: password,
);
      if (!mounted) return;

      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(
          builder: (_) => const HomePage(),
        ),
        (route) => false,
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString().replaceFirst('Exception: ', '')),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => loading = false);
      }
    }
  }

  @override
  void dispose() {
    usernameController.dispose();
    passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              children: [
                const Icon(
                  Icons.spa_rounded,
                  size: 65,
                  color: purple,
                ),
                const SizedBox(height: 15),
                const Text(
                  'Welcome Back 💜',
                  style: TextStyle(
                    fontSize: 27,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF252238),
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Login to continue your stress analysis.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Color(0xFF777383)),
                ),
                const SizedBox(height: 35),

                TextField(
                  controller: usernameController,
                  decoration: InputDecoration(
                    labelText: 'Username',
                    prefixIcon: const Icon(Icons.person_outline),
                    filled: true,
                    fillColor: Colors.white,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                TextField(
                  controller: passwordController,
                  obscureText: obscurePassword,
                  decoration: InputDecoration(
                    labelText: 'Password',
                    prefixIcon: const Icon(Icons.lock_outline),
                    suffixIcon: IconButton(
                      icon: Icon(
                        obscurePassword
                            ? Icons.visibility_off
                            : Icons.visibility,
                      ),
                      onPressed: () {
                        setState(() {
                          obscurePassword = !obscurePassword;
                        });
                      },
                    ),
                    filled: true,
                    fillColor: Colors.white,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
                const SizedBox(height: 24),

                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: ElevatedButton(
                    onPressed: loading ? null : handleLogin,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: purple,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: loading
                        ? const CircularProgressIndicator(
                            color: Colors.white,
                          )
                        : const Text(
                            'Login',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                  ),
                ),

                const SizedBox(height: 18),

                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Text("Don't have an account? "),
                    TextButton(
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const RegisterPage(),
                          ),
                        );
                      },
                      child: const Text(
                        'Register',
                        style: TextStyle(
                          color: purple,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ==================================================
// REGISTER PAGE
// ==================================================

class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key});

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  final usernameController = TextEditingController();
  final emailController = TextEditingController();
  final passwordController = TextEditingController();

  bool loading = false;
  bool obscurePassword = true;

  static const Color purple = Color(0xFF7663E9);

  Future<void> handleRegister() async {
    final username = usernameController.text.trim();
    final email = emailController.text.trim();
    final password = passwordController.text;

    if (username.isEmpty || email.isEmpty || password.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please fill in all fields.'),
        ),
      );
      return;
    }

    if (password.length < 8) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Password must be at least 8 characters.'),
        ),
      );
      return;
    }

    setState(() => loading = true);

    try {
      await ApiService.register(
              username: username,
              email: email,
              password: password,
            );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Registration successful! Please login.'),
        ),
      );

      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString().replaceFirst('Exception: ', '')),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => loading = false);
      }
    }
  }

  @override
  void dispose() {
    usernameController.dispose();
    emailController.dispose();
    passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Create Account'),
        backgroundColor: const Color(0xFFF7F5FF),
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              children: [
                const Icon(
                  Icons.person_add_alt_1_rounded,
                  size: 60,
                  color: purple,
                ),
                const SizedBox(height: 15),
                const Text(
                  'Create Your Account',
                  style: TextStyle(
                    fontSize: 25,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF252238),
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Register to get started.',
                  style: TextStyle(color: Color(0xFF777383)),
                ),
                const SizedBox(height: 30),

                TextField(
                  controller: usernameController,
                  decoration: InputDecoration(
                    labelText: 'Username',
                    prefixIcon: const Icon(Icons.person_outline),
                    filled: true,
                    fillColor: Colors.white,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
                const SizedBox(height: 15),

                TextField(
                  controller: emailController,
                  keyboardType: TextInputType.emailAddress,
                  decoration: InputDecoration(
                    labelText: 'Email',
                    prefixIcon: const Icon(Icons.email_outlined),
                    filled: true,
                    fillColor: Colors.white,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
                const SizedBox(height: 15),

                TextField(
                  controller: passwordController,
                  obscureText: obscurePassword,
                  decoration: InputDecoration(
                    labelText: 'Password',
                    prefixIcon: const Icon(Icons.lock_outline),
                    suffixIcon: IconButton(
                      icon: Icon(
                        obscurePassword
                            ? Icons.visibility_off
                            : Icons.visibility,
                      ),
                      onPressed: () {
                        setState(() {
                          obscurePassword = !obscurePassword;
                        });
                      },
                    ),
                    filled: true,
                    fillColor: Colors.white,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
                const SizedBox(height: 24),

                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: ElevatedButton(
                    onPressed: loading ? null : handleRegister,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: purple,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: loading
                        ? const CircularProgressIndicator(
                            color: Colors.white,
                          )
                        : const Text(
                            'Create Account',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ==================================================
// HOME PAGE
// ==================================================

class HomePage extends StatelessWidget {
  const HomePage({super.key});

  static const Color purple = Color(0xFF7663E9);
  static const Color darkText = Color(0xFF252238);
  static const Color mutedText = Color(0xFF777383);
  static const Color background = Color(0xFFF7F5FF);

  Widget featureCard(
    BuildContext context,
    IconData icon,
    String title,
    String subtitle,
  ) {
    return Card(
      elevation: 0,
      color: Colors.white,
      margin: const EdgeInsets.only(bottom: 10),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(
          color: Color(0xFFECE8FA),
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 3,
        ),
        leading: Container(
          width: 45,
          height: 45,
          decoration: BoxDecoration(
            color: const Color(0xFFECE8FF),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Icon(icon, color: purple, size: 25),
        ),
        title: Text(
          title,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: darkText,
          ),
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 3),
          child: Text(
            subtitle,
            style: const TextStyle(
              fontSize: 13,
              color: mutedText,
            ),
          ),
        ),
        trailing: const Icon(
          Icons.chevron_right_rounded,
          color: Color(0xFF938CA8),
        ),
        onTap: () {
          if (title == 'Face Analysis') {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => const FaceAnalysisPage(),
              ),
            );
          } else if (title == 'Voice Analysis') {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => const VoiceAnalysisPage(),
              ),
            );
          } else if (title == 'Typing Analysis') {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => const TypingAnalysisPage(),
              ),
            );
          }
        },
      ),
    );
  }

  Future<void> handleLogout(BuildContext context) async {
    await ApiService.logout();

    if (!context.mounted) return;

    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(
        builder: (_) => const LoginPage(),
      ),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 54,
        titleSpacing: 18,
        backgroundColor: background,
        scrolledUnderElevation: 0,
        title: const Row(
          children: [
            Icon(
              Icons.spa_rounded,
              color: purple,
              size: 24,
            ),
            SizedBox(width: 8),
            Text(
              'Stress Detection',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: darkText,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Logout',
            icon: const Icon(
              Icons.logout_rounded,
              color: purple,
            ),
            onPressed: () => handleLogout(context),
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Take a moment for\nyourself 💜',
                style: TextStyle(
                  fontSize: 28,
                  height: 1.15,
                  fontWeight: FontWeight.w800,
                  color: darkText,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Check your stress level and discover\n'
                'ways to feel better.',
                style: TextStyle(
                  fontSize: 14,
                  height: 1.4,
                  color: mutedText,
                ),
              ),
              const SizedBox(height: 20),
              const Text(
                'Choose your analysis',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: darkText,
                ),
              ),
              const SizedBox(height: 10),

              featureCard(
                context,
                Icons.face_retouching_natural_rounded,
                'Face Analysis',
                'Analyze facial expressions',
              ),
              featureCard(
                context,
                Icons.mic_none_rounded,
                'Voice Analysis',
                'Analyze voice features',
              ),
              featureCard(
                context,
                Icons.keyboard_alt_outlined,
                'Typing Analysis',
                'Analyze typing patterns',
              ),

              const SizedBox(height: 4),

              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton.icon(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const CombinedAnalysisPage(),
                      ),
                    );
                  },
                  icon: const Icon(Icons.favorite_border_rounded),
                  label: const Text(
                    'Start Stress Analysis',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: purple,
                    foregroundColor: Colors.white,
                    elevation: 1,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(15),
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 12),

              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton.icon(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const StressHistoryPage(),
                      ),
                    );
                  },
                  icon: const Icon(Icons.history_rounded),
                  label: const Text(
                    'Stress History & Reports',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFECE8FF),
                    foregroundColor: purple,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(15),
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 16),

              SizedBox(
                width: double.infinity,
                height: 46,
                child: OutlinedButton.icon(
                  onPressed: () async {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Checking connection...'),
                      ),
                    );

                    try {
                      final reports = await ApiService.getReports();

                      if (!context.mounted) return;

                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            'Connected successfully! '
                            'Reports: ${reports.length}',
                          ),
                        ),
                      );
                    } catch (e) {
                      if (!context.mounted) return;

                      debugPrint('Connection check error: $e');

                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                            'Unable to connect right now. Please try again.',
                          ),
                        ),
                      );
                    }
                  },
                  icon: const Icon(Icons.cloud_done_outlined),
                  label: const Text('Check Connection'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: purple,
                    side: const BorderSide(color: purple),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 18),

              const Center(
                child: Text(
                  'Your well-being matters 💜',
                  style: TextStyle(
                    fontSize: 12,
                    color: mutedText,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ==================================================
// COMBINED STRESS ANALYSIS
// ==================================================

class CombinedAnalysisPage extends StatefulWidget {
  const CombinedAnalysisPage({super.key});

  @override
  State<CombinedAnalysisPage> createState() =>
      _CombinedAnalysisPageState();
}

class _CombinedAnalysisPageState extends State<CombinedAnalysisPage> {
  bool loading = false;
  Map<String, dynamic>? result;
  String? errorMessage;

  double? faceScore;
  double? voiceScore;
  double? typingScore;

  Future<void> analyzeStress() async {
    setState(() {
      loading = true;
      errorMessage = null;
      result = null;
      faceScore = null;
      voiceScore = null;
      typingScore = null;
    });

    try {
      final face = await Navigator.push<Map<String, dynamic>>(
        context,
        MaterialPageRoute(
          builder: (_) => const FaceAnalysisPage(returnResult: true),
        ),
      );

      if (!mounted) return;

      if (face == null || face['score'] == null) {
        setState(() {
          loading = false;
          errorMessage = 'Face analysis was cancelled. Please try again.';
        });
        return;
      }

      faceScore = (face['score'] as num).toDouble();

      final voice = await Navigator.push<Map<String, dynamic>>(
        context,
        MaterialPageRoute(
          builder: (_) => const VoiceAnalysisPage(returnResult: true),
        ),
      );

      if (!mounted) return;

      if (voice == null || voice['score'] == null) {
        setState(() {
          loading = false;
          errorMessage = 'Voice analysis was cancelled. Please try again.';
        });
        return;
      }

      voiceScore = (voice['score'] as num).toDouble();

      final typing = await Navigator.push<Map<String, dynamic>>(
        context,
        MaterialPageRoute(
          builder: (_) => const TypingAnalysisPage(returnResult: true),
        ),
      );

      if (!mounted) return;

      if (typing == null || typing['score'] == null) {
        setState(() {
          loading = false;
          errorMessage = 'Typing analysis was cancelled. Please try again.';
        });
        return;
      }

      typingScore = (typing['score'] as num).toDouble();

      final response = await ApiService.analyzeCombinedStress(
        faceScore: faceScore!,
        voiceScore: voiceScore!,
        typingScore: typingScore!,
      );

      if (!mounted) return;

      setState(() {
        result = response;
        loading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        loading = false;
        errorMessage = e is ApiException
            ? e.message
            : 'Could not complete stress analysis. Please try again.';
      });

      debugPrint('Combined analysis error: $e');
    }
  }

  Widget scoreCard(String title, double? score, IconData icon) {
    return Card(
      color: Colors.white,
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 10),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: Color(0xFFECE8FA)),
      ),
      child: ListTile(
        leading: Icon(icon, color: const Color(0xFF7663E9)),
        title: Text(title),
        trailing: Text(
          score == null ? '--' : '${score.toStringAsFixed(1)} / 100',
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            color: Color(0xFF7663E9),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    const purple = Color(0xFF7663E9);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Combined Stress Analysis'),
        backgroundColor: const Color(0xFFF7F5FF),
      ),
      backgroundColor: const Color(0xFFF7F5FF),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Your stress overview 💜',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF252238),
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Complete face, voice and typing analysis '
                'to calculate your combined stress score.',
                style: TextStyle(color: Color(0xFF777383)),
              ),
              const SizedBox(height: 22),

              scoreCard('Face Stress Score', faceScore, Icons.face),
              scoreCard('Voice Stress Score', voiceScore, Icons.mic),
              scoreCard('Typing Stress Score', typingScore, Icons.keyboard),

              const SizedBox(height: 10),

              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton.icon(
                  onPressed: loading ? null : analyzeStress,
                  icon: loading
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 2,
                          ),
                        )
                      : const Icon(Icons.favorite_border_rounded),
                  label: Text(
                    loading ? 'Analysis in progress...' : 'Start Combined Analysis',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: purple,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
              ),

              if (errorMessage != null) ...[
                const SizedBox(height: 16),
                Text(
                  errorMessage!,
                  style: const TextStyle(color: Colors.red),
                ),
              ],

              if (result != null) ...[
                const SizedBox(height: 24),
                Card(
                  color: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(18),
                    side: const BorderSide(color: Color(0xFFECE8FA)),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: SizedBox(
                      width: double.infinity,
                      child: Column(
                        children: [
                          const Text(
                            'Combined Stress Score',
                            style: TextStyle(fontSize: 16),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            '${result!['combined_stress_score']} / 100',
                            style: const TextStyle(
                              fontSize: 34,
                              fontWeight: FontWeight.bold,
                              color: purple,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            'Stress Level: ${result!['stress_level']}',
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 12),
                          const Text(
                            'Experimental result, not a medical diagnosis.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 12,
                              color: Color(0xFF777383),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                RecommendationWidget(
                  stressLevel: result!['stress_level']?.toString() ?? '',
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

// ==================================================
// STRESS HISTORY
// ==================================================

class StressHistoryPage extends StatefulWidget {
  const StressHistoryPage({super.key});

  @override
  State<StressHistoryPage> createState() => _StressHistoryPageState();
}

class _StressHistoryPageState extends State<StressHistoryPage> {
  bool loading = true;
  String? errorMessage;
  List<dynamic> reports = [];

  static const Color purple = Color(0xFF7663E9);
  static const Color darkText = Color(0xFF252238);
  static const Color mutedText = Color(0xFF777383);

  @override
  void initState() {
    super.initState();
    loadReports();
  }

  Future<void> loadReports() async {
    setState(() {
      loading = true;
      errorMessage = null;
    });

    try {
      final data = await ApiService.getReports();

      if (!mounted) return;

      setState(() {
        reports = data;
        loading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        loading = false;
        errorMessage = e is ApiException
            ? e.message
            : 'Could not load your history right now. Please try again.';
      });

      debugPrint('History loading error: $e');
    }
  }

  double getNumber(dynamic value) {
    if (value is num) return value.toDouble();
    return double.tryParse(value?.toString() ?? '') ?? 0.0;
  }

  String formatDate(dynamic value) {
    if (value == null) return 'Date unavailable';

    final date = DateTime.tryParse(value.toString());
    if (date == null) return value.toString();

    final localDate = date.toLocal();

    final day = localDate.day.toString().padLeft(2, '0');
    final month = localDate.month.toString().padLeft(2, '0');
    final year = localDate.year;
    final hour = localDate.hour.toString().padLeft(2, '0');
    final minute = localDate.minute.toString().padLeft(2, '0');

    return '$day/$month/$year  •  $hour:$minute';
  }

  Color getLevelColor(String level) {
    switch (level.toLowerCase()) {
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

  Widget scoreItem(String title, dynamic score, IconData icon) {
    final value = getNumber(score);

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFF7F5FF),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: purple, size: 21),
          const SizedBox(height: 8),
          Text(
            title,
            style: const TextStyle(
              fontSize: 12,
              color: mutedText,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value.toStringAsFixed(1),
            style: const TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.bold,
              color: darkText,
            ),
          ),
        ],
      ),
    );
  }

  Widget reportCard(Map<String, dynamic> report, int index) {
    final level = report['stress_level']?.toString() ?? 'Unknown';
    final levelColor = getLevelColor(level);
    final finalScore = getNumber(report['final_score']);

    return Card(
      color: Colors.white,
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 15),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: Color(0xFFECE8FA)),
      ),
      child: ExpansionTile(
        tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        leading: Container(
          width: 43,
          height: 43,
          decoration: BoxDecoration(
            color: const Color(0xFFECE8FF),
            borderRadius: BorderRadius.circular(13),
          ),
          child: const Icon(
            Icons.assessment_outlined,
            color: purple,
          ),
        ),
        title: Text(
          'Report ${index + 1}',
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            color: darkText,
            fontSize: 16,
          ),
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 5),
          child: Text(
            formatDate(report['created_at']),
            style: const TextStyle(
              fontSize: 11,
              color: mutedText,
            ),
          ),
        ),
        trailing: const Icon(
          Icons.keyboard_arrow_down_rounded,
          color: purple,
        ),
        children: [
          const Divider(color: Color(0xFFECE8FA)),
          const SizedBox(height: 10),

          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(17),
            decoration: BoxDecoration(
              color: levelColor.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(15),
            ),
            child: Column(
              children: [
                const Text(
                  'Combined Stress Score',
                  style: TextStyle(color: mutedText, fontSize: 13),
                ),
                const SizedBox(height: 6),
                Text(
                  '${finalScore.toStringAsFixed(1)} / 100',
                  style: TextStyle(
                    fontSize: 30,
                    fontWeight: FontWeight.bold,
                    color: levelColor,
                  ),
                ),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: levelColor.withValues(alpha: 0.13),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    level,
                    style: TextStyle(
                      color: levelColor,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 16),
          const Align(
            alignment: Alignment.centerLeft,
            child: Text(
              'Individual Scores',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.bold,
                color: darkText,
              ),
            ),
          ),
          const SizedBox(height: 10),

          Row(
            children: [
              Expanded(
                child: scoreItem(
                  'Face',
                  report['face_score'],
                  Icons.face_rounded,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: scoreItem(
                  'Voice',
                  report['voice_score'],
                  Icons.mic_rounded,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: scoreItem(
                  'Typing',
                  report['typing_score'],
                  Icons.keyboard_rounded,
                ),
              ),
            ],
          ),

          const SizedBox(height: 18),
          const Align(
            alignment: Alignment.centerLeft,
            child: Text(
              'Recommendation',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.bold,
                color: darkText,
              ),
            ),
          ),
          const SizedBox(height: 8),

          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFFF7F5FF),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              report['recommendation']?.toString() ??
                  'No recommendation available.',
              style: const TextStyle(
                fontSize: 13,
                height: 1.5,
                color: mutedText,
              ),
            ),
          ),

          const SizedBox(height: 10),
          Align(
            alignment: Alignment.centerLeft,
            child: Text(
              'Report ID: ${report['id'] ?? 'N/A'}',
              style: const TextStyle(
                fontSize: 11,
                color: mutedText,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget buildBody() {
    if (loading) {
      return const Center(
        child: CircularProgressIndicator(color: purple),
      );
    }

    if (errorMessage != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                Icons.cloud_off_rounded,
                size: 55,
                color: Colors.grey,
              ),
              const SizedBox(height: 15),
              const Text(
                'Unable to load reports',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: darkText,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                errorMessage!,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: mutedText,
                  fontSize: 12,
                ),
              ),
              const SizedBox(height: 18),
              ElevatedButton.icon(
                onPressed: loadReports,
                icon: const Icon(Icons.refresh),
                label: const Text('Try Again'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: purple,
                  foregroundColor: Colors.white,
                ),
              ),
            ],
          ),
        ),
      );
    }

    if (reports.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                Icons.history_rounded,
                size: 65,
                color: Color(0xFFB7ACEC),
              ),
              const SizedBox(height: 15),
              const Text(
                'No Reports Yet',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: darkText,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Complete your stress analysis to see '
                'your previous reports here.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: mutedText,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 18),
              OutlinedButton.icon(
                onPressed: loadReports,
                icon: const Icon(Icons.refresh),
                label: const Text('Refresh'),
              ),
            ],
          ),
        ),
      );
    }

    return RefreshIndicator(
      color: purple,
      onRefresh: loadReports,
      child: ListView.builder(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(18, 12, 18, 20),
        itemCount: reports.length,
        itemBuilder: (context, index) {
          final report = Map<String, dynamic>.from(
            reports[index] as Map,
          );

          return reportCard(report, index);
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7F5FF),
      appBar: AppBar(
        title: const Text(
          'Stress History',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: const Color(0xFFF7F5FF),
        scrolledUnderElevation: 0,
        actions: [
          IconButton(
            onPressed: loadReports,
            icon: const Icon(
              Icons.refresh_rounded,
              color: purple,
            ),
            tooltip: 'Refresh reports',
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(20, 8, 20, 4),
              child: Text(
                'Your previous reports 💜',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: darkText,
                ),
              ),
            ),
            const Padding(
              padding: EdgeInsets.fromLTRB(20, 0, 20, 12),
              child: Text(
                'Track your stress analysis results over time.',
                style: TextStyle(
                  fontSize: 13,
                  color: mutedText,
                ),
              ),
            ),
            Expanded(child: buildBody()),
          ],
        ),
      ),
    );
  }
}
