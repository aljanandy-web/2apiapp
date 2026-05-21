import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

void main() {
  runApp(const BrainByteApp());
}

class BrainByteApp extends StatelessWidget {
  const BrainByteApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark().copyWith(
        scaffoldBackgroundColor: const Color(0xFF09090E), // Ultra Dark Background
        primaryColor: const Color(0xFF6C5CE7), // Premium Deep Purple
      ),
      home: const QuizScreen(),
    );
  }
}

class QuizScreen extends StatefulWidget {
  const QuizScreen({super.key});

  @override
  State<QuizScreen> createState() => _QuizScreenState();
}

class _QuizScreenState extends State<QuizScreen> {
  // MGA API KEYS (Inilagay na ang bago mong QuizAPI key)
  static const String _quizApiKey = "qa_sk_1015db4630eb4cd2cdce66018a6b3ff88d92c340";
  static const String _geminiApiKey = "AIzaSyCicG8Ql7WfTRfcL5ZXuazSCGwQN45rp6g";

  String _question = "Press 'START CYBER QUIZ' to Begin!";
  Map<String, dynamic> _choices = {};
  String _correctAnswerKey = "";
  String _selectedAnswerKey = "";
  String _aiExplanation = "";
  String _feedbackMessage = "";
  
  bool _isLoadingQuestion = false;
  bool _isLoadingExplanation = false;
  bool _hasAnswered = false;
  int _score = 0;

  // 📡 API 1: Fetch Question via QuizAPI
  Future<void> _fetchQuestion() async {
    setState(() {
      _isLoadingQuestion = true;
      _hasAnswered = false;
      _selectedAnswerKey = "";
      _feedbackMessage = "";
      _aiExplanation = "";
      _choices = {};
    });

    // Gamit ang bago mong key sa URL string parameters
    final url = Uri.parse("https://quizapi.io/api/v1/questions?apiKey=$_quizApiKey&limit=1");
    
    try {
      final response = await http.get(
        url,
        headers: {
          "Accept": "application/json",
        },
      );

      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(response.body);
        if (data.isNotEmpty) {
          final quizData = data[0];
          setState(() {
            _question = quizData['question'] ?? "No text found.";
            
            _choices = Map<String, dynamic>.from(quizData['answers'] ?? {});
            _choices.removeWhere((key, value) => value == null);

            Map<String, dynamic> correctAnswers = quizData['correct_answers'] ?? {};
            _correctAnswerKey = correctAnswers.keys.firstWhere(
              (k) => correctAnswers[k] == "true" || correctAnswers[k] == true,
              orElse: () => "",
            ).replaceAll("_correct", "");
          });
        }
      } else {
        setState(() {
          _question = "Error: QuizAPI returned ${response.statusCode}. Please ensure email is verified on QuizAPI site.";
        });
      }
    } catch (e) {
      setState(() {
        _question = "Connection failed: $e";
      });
    }

    setState(() {
      _isLoadingQuestion = false;
    });
  }

  // 🤖 API 2: Fetch Explanation via Google Gemini Pro
  Future<void> _fetchAiExplanation() async {
    if (_correctAnswerKey.isEmpty) return;

    setState(() {
      _isLoadingExplanation = true;
      _aiExplanation = "";
    });

    final url = Uri.parse(
        "https://generativelanguage.googleapis.com/v1beta/models/gemini-pro:generateContent?key=$_geminiApiKey");

    final String correctAnswerText = _choices[_correctAnswerKey] ?? "";
    final String prompt = 
        "In the context of computer technology and IT, explain in 2 short and engaging sentences why '$correctAnswerText' is the correct answer to the question: '$_question'. Keep it extremely clear.";

    try {
      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: json.encode({
          "contents": [
            {
              "parts": [{"text": prompt}]
            }
          ]
        }),
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        setState(() {
          _aiExplanation = data['candidates'][0]['content']['parts'][0]['text'] ?? "No analysis available.";
        });
      } else {
        setState(() {
          _aiExplanation = "AI Tutor is asleep right now. Please try again.";
        });
      }
    } catch (e) {
      setState(() {
        _aiExplanation = "Failed to connect to AI server: $e";
      });
    }

    setState(() {
      _isLoadingExplanation = false;
    });
  }

  void _verifyAnswer(String key) {
    if (_hasAnswered) return;

    setState(() {
      _hasAnswered = true;
      _selectedAnswerKey = key;

      if (key == _correctAnswerKey) {
        _score += 10;
        _feedbackMessage = "🚀 EXCELLENT! +10 Core Points";
      } else {
        _feedbackMessage = "⚡ SYSTEM ERROR: Incorrect Choice";
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          "✨ BrainByte AI",
          style: TextStyle(fontWeight: FontWeight.bold, letterSpacing: 1.2, color: Colors.white),
        ),
        centerTitle: false,
        backgroundColor: const Color(0xFF09090E),
        elevation: 0,
        actions: [
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            decoration: BoxDecoration(
              color: const Color(0xFF1E1B4B),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: const Color(0xFF6C5CE7), width: 1.5),
            ),
            child: Row(
              children: [
                const Icon(Icons.bolt, color: Colors.amber, size: 18),
                const SizedBox(width: 4),
                Text(
                  "SCORE: $_score",
                  style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.white),
                ),
              ],
            ),
          )
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 10),
              
              // QUESTION DISPLAY CARD
              Container(
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  color: const Color(0xFF13131A),
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: Colors.white.withValues(alpha: 0.07)),
                ),
                child: _isLoadingQuestion
                    ? const Center(
                        child: Padding(
                          padding: EdgeInsets.all(20.0),
                          child: CircularProgressIndicator(color: Color(0xFF6C5CE7)),
                        ),
                      )
                    : Text(
                        _question,
                        style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w600, color: Colors.white, height: 1.4),
                        textAlign: TextAlign.center,
                      ),
              ),
              const SizedBox(height: 25),

              // CHOICES SECTION
              if (!_isLoadingQuestion && _choices.isNotEmpty)
                ..._choices.entries.map((entry) {
                  String key = entry.key;
                  String value = entry.value;

                  Color buttonBorderColor = Colors.white.withValues(alpha: 0.05);
                  Color buttonBgColor = const Color(0xFF13131A);
                  Widget? trailingIcon;

                  if (_hasAnswered) {
                    if (key == _correctAnswerKey) {
                      buttonBgColor = const Color(0xFF033323);
                      buttonBorderColor = const Color(0xFF00B894);
                      trailingIcon = const Icon(Icons.check_circle, color: Color(0xFF00B894));
                    } else if (key == _selectedAnswerKey) {
                      buttonBgColor = const Color(0xFF3A121A);
                      buttonBorderColor = Colors.redAccent;
                      trailingIcon = const Icon(Icons.cancel, color: Colors.redAccent);
                    }
                  }

                  return AnimatedContainer(
                    duration: const Duration(milliseconds: 250),
                    margin: const EdgeInsets.symmetric(vertical: 7),
                    decoration: BoxDecoration(
                      color: buttonBgColor,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: buttonBorderColor, width: 1.5),
                    ),
                    child: ListTile(
                      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
                      title: Text(
                        value,
                        style: const TextStyle(color: Colors.white70, fontSize: 16, fontWeight: FontWeight.w500),
                      ),
                      trailing: trailingIcon,
                      onTap: () => _verifyAnswer(key),
                    ),
                  );
                }),

              const SizedBox(height: 20),

              // AI FEEDBACK & TUTOR TRIGGER
              if (_hasAnswered) ...[
                Text(
                  _feedbackMessage,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: _selectedAnswerKey == _correctAnswerKey ? const Color(0xFF00B894) : Colors.redAccent,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                
                InkWell(
                  onTap: _isLoadingExplanation ? null : _fetchAiExplanation,
                  borderRadius: BorderRadius.circular(16),
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    decoration: BoxDecoration(
                      color: const Color(0xFF082032),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: const Color(0xFF00E5FF).withValues(alpha: 0.5)),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.psychology, color: Color(0xFF00E5FF)),
                        const SizedBox(width: 10),
                        Text(
                          _isLoadingExplanation ? "Analyzing with AI..." : "Consult AI Tutor",
                          style: const TextStyle(color: Color(0xFF00E5FF), fontWeight: FontWeight.bold, fontSize: 15),
                        ),
                      ],
                    ),
                  ),
                ),
              ],

              // AI EXPLANATION CARD
              if (_aiExplanation.isNotEmpty)
                AnimatedContainer(
                  duration: const Duration(milliseconds: 300),
                  margin: const EdgeInsets.symmetric(vertical: 20),
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: const Color(0xFF0A192F),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: const Color(0xFF00E5FF).withValues(alpha: 0.4)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Row(
                        children: [
                          Icon(Icons.auto_awesome, color: Color(0xFF00E5FF), size: 18),
                          SizedBox(width: 8),
                          Text(
                            "AI INSIGHT",
                            style: TextStyle(color: Color(0xFF00E5FF), fontWeight: FontWeight.w900, fontSize: 13, letterSpacing: 1.1),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Text(
                        _aiExplanation,
                        style: const TextStyle(color: Color(0xFFEEEEEE), fontSize: 15, height: 1.45),
                      ),
                    ],
                  ),
                ),

              const SizedBox(height: 25),

              // PRIMARY ACTION BUTTON (NEXT QUESTION)
              if (!_isLoadingQuestion)
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF6C5CE7),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    elevation: 5,
                  ),
                  onPressed: _fetchQuestion,
                  child: Text(
                    _question.startsWith("Press") ? "START CYBER QUIZ" : "NEXT QUESTION",
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, letterSpacing: 1.0),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}