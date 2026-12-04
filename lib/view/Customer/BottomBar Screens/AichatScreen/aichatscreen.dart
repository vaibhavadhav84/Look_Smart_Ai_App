import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
// import 'package:firebase_core/firebase_core.dart'; // ensure firebase initialized in main.dart
import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;

class AIChatScreen extends StatefulWidget {
  const AIChatScreen({super.key});

  @override
  State<AIChatScreen> createState() => _AIChatScreenState();
}

class _AIChatScreenState extends State<AIChatScreen>
    with WidgetsBindingObserver {
  final TextEditingController _controller = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final ImagePicker _picker = ImagePicker();

  List<Map<String, dynamic>> messages = [];
  bool _isLoading = false;
  bool _isTyping = false;
  bool _isListening = false;
  bool _darkMode = true;
  Set<int> favorites = {};
  String lang = "en"; // en = english, hi = hindi, mr = marathi

  late stt.SpeechToText _speech;
  late FlutterTts _tts;

  // Replace with authenticated user id in real app
  String get currentUserId => "demo_user";


  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _speech = stt.SpeechToText();
    _tts = FlutterTts();
    _tts.setLanguage("en-IN");
    _tts.setPitch(1.0);
    _loadLocalState();
    _loadFirestoreHistory();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _controller.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  // ------------------------
  // Persistence
  // ------------------------
  Future<void> _loadLocalState() async {
    final prefs = await SharedPreferences.getInstance();
    final chatJson = prefs.getString('ai_chat_backup_$currentUserId');
    final favList = prefs.getStringList('ai_chat_favs_$currentUserId') ?? [];
    setState(() {
      if (chatJson != null) {
        final decoded = jsonDecode(chatJson) as List<dynamic>;
        messages = decoded.map((e) => Map<String, dynamic>.from(e)).toList();
      }
      favorites = favList
          .map((s) => int.tryParse(s) ?? -1)
          .where((i) => i >= 0)
          .toSet();
    });
    _scrollToBottom(delayMs: 400);
  }

  Future<void> _saveLocalState() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      'ai_chat_backup_$currentUserId',
      jsonEncode(messages),
    );
    await prefs.setStringList(
      'ai_chat_favs_$currentUserId',
      favorites.map((i) => i.toString()).toList(),
    );
  }

  // ------------------------
  // Firestore (save each message)
  // ------------------------
  final _firestore = FirebaseFirestore.instance;

  Future<void> _loadFirestoreHistory() async {
    try {
      // reads last 100 messages for demo; adjust paging as needed
      final snap = await _firestore
          .collection('users')
          .doc(currentUserId)
          .collection('ai_chats')
          .orderBy('timestamp', descending: false)
          .limitToLast(200)
          .get();

      final docs = snap.docs;
      if (docs.isNotEmpty) {
        final loaded = docs
            .map(
              (d) => {
                "role": d.data()['role'] ?? 'system',
                "text": d.data()['text'] ?? '',
                "ts":
                    d.data()['timestamp']?.toDate()?.toIso8601String() ??
                    DateTime.now().toIso8601String(),
                "imagePath": d.data()['imagePath'],
              },
            )
            .toList();

        setState(() {
          messages = loaded.cast<Map<String, dynamic>>().toList();
        });
        await _saveLocalState(); // also backup locally
        _scrollToBottom(delayMs: 200);
      }
    } catch (e) {
      // ignore: avoid_print
      print("Failed to load firestore history: $e");
    }
  }

  Future<void> _saveMessageToFirestore(Map<String, dynamic> msg) async {
    try {
      await _firestore
          .collection('users')
          .doc(currentUserId)
          .collection('ai_chats')
          .add({
            "role": msg['role'],
            "text": msg['text'],
            "imagePath": msg['imagePath'],
            "timestamp": FieldValue.serverTimestamp(),
          });
    } catch (e) {
      // ignore: avoid_print
      print("Failed to save msg to firestore: $e");
    }
  }

  // ------------------------
  // Utilities
  // ------------------------
  String _cleanResponseText(String text) {
    return text
        .replaceAll(RegExp(r'[*_#>`~]+'), '')
        .replaceAll(RegExp(r'\n{2,}'), '\n')
        .trim();
  }

  void _scrollToBottom({int delayMs = 150}) {
    Future.delayed(Duration(milliseconds: delayMs), () {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 350),
          curve: Curves.easeOut,
        );
      }
    });
  }

  // ------------------------
  // Voice Input
  // ------------------------
  Future<void> _toggleListening() async {
    if (!_isListening) {
      bool available = await _speech.initialize(
        onStatus: (s) {
          if (s == 'done' || s == 'notListening') {
            setState(() => _isListening = false);
          }
        },
      );
      if (available) {
        setState(() => _isListening = true);
        _speech.listen(
          onResult: (val) {
            setState(() {
              _controller.text = val.recognizedWords;
            });
          },
        );
      }
    } else {
      _speech.stop();
      setState(() => _isListening = false);
    }
  }

  // ------------------------
  // Text-to-Speech
  // ------------------------
  Future<void> _speak(String text) async {
    try {
      await _tts.speak(text);
    } catch (e) {
      // ignore
    }
  }

  // ------------------------
  // Image Picker (attach image)
  // ------------------------
  Future<void> _pickImage(ImageSource source) async {
    try {
      final XFile? picked = await _picker.pickImage(
        source: source,
        maxWidth: 1200,
        maxHeight: 1200,
        imageQuality: 80,
      );
      if (picked == null) return;

      final msg = {
        "role": "image",
        "text": "[Image attached]",
        "ts": DateTime.now().toIso8601String(),
        "imagePath": picked.path,
      };

      setState(() {
        messages.add(msg);
      });
      _saveMessageToFirestore(msg);
      await _saveLocalState();
      _scrollToBottom();
    } catch (e) {
      // ignore
    }
  }

  // ------------------------
  // Send message -> call Gemini
  // ------------------------
  Future<void> _sendMessage({
    String? overrideText,
    String? imageContext,
  }) async {
    String text = (overrideText ?? _controller.text).trim();
    if (text.isEmpty && imageContext == null) return;

    setState(() {
      if (text.isNotEmpty) {
        messages.add({
          "role": "user",
          "text": text,
          "ts": DateTime.now().toIso8601String(),
        });
      } else if (imageContext != null) {
        messages.add({
          "role": "user",
          "text": imageContext,
          "ts": DateTime.now().toIso8601String(),
        });
      }
      _isLoading = true;
    });

    _controller.clear();
    _saveLocalState();
    if (messages.isNotEmpty) _saveMessageToFirestore(messages.last);
    _scrollToBottom();

    String systemMessageForLang() {
      if (lang == "mr") {
        return "तू एक AI वैयक्तिक फॅशन स्टाईल सल्लागार आहेस. उत्तर फक्त मराठीत द्या. Format — पहिली ओळ meaning line, नंतर नेहमी ५ बुलेट्स •";
      } else if (lang == "hi") {
        return "आप एक AI पर्सनल स्टाइल एडवाइजर हैं। जवाब सिर्फ हिन्दी में दे. Format — first line meaning line, फिर हमेशा 5 bullets •";
      }
      return "You are an AI personal style advisor. Answer only in English. Format rules: first line must be short meaning line, then exactly 5 bullet points using •";
    }

    String systemPrompt = systemMessageForLang();
    if (imageContext != null) {
      systemPrompt +=
          "\nThe user has provided an image. Use the following context from the image to inform your advice: $imageContext";
    }
    // ───── END UPDATE ─────

    try {
      final apiKey = dotenv.env['GEMINI_API_KEY']?.trim() ?? '';
      if (apiKey.isEmpty) {
        setState(() {
          messages.add({
            "role": "ai",
            "text":
                "⚠️ Gemini API key is not configured. Add GEMINI_API_KEY to .env to enable AI chat.",
            "ts": DateTime.now().toIso8601String(),
          });
        });
        _saveMessageToFirestore(messages.last);
        await _saveLocalState();
        return;
      }

      final url = Uri.parse(
        "https://generativelanguage.googleapis.com/v1beta/models/gemini-2.5-flash:generateContent?key=$apiKey",
      );

      final bodyMap = {
        "contents": [
          {
            "parts": [
              {"text": systemPrompt},
              {"text": text},
            ],
          },
        ],
      };

      final response = await http.post(
        url,
        headers: {"Content-Type": "application/json"},
        body: jsonEncode(bodyMap),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final rawReply =
            (data["candidates"]?[0]?["content"]?["parts"]?[0]?["text"]) ??
            "⚠️ No reply";
        final cleanReply = _cleanResponseText(rawReply);

        await _showTypingAnimation(cleanReply);
        await _speak(cleanReply);
      } else {
        setState(() {
          messages.add({
            "role": "ai",
            "text": "⚠️ Error: ${response.body}",
            "ts": DateTime.now().toIso8601String(),
          });
        });
        _saveMessageToFirestore(messages.last);
        await _saveLocalState();
      }
    } catch (e) {
      setState(() {
        messages.add({
          "role": "ai",
          "text": "⚠️ Failed to connect: $e",
          "ts": DateTime.now().toIso8601String(),
        });
      });
      _saveMessageToFirestore(messages.last);
      await _saveLocalState();
    }

    setState(() {
      _isLoading = false;
    });
  }

  // ------------------------
  // Typing animation
  // ------------------------
  Future<void> _showTypingAnimation(String fullText) async {
    setState(() {
      _isTyping = true;
      messages.add({
        "role": "ai",
        "text": "",
        "ts": DateTime.now().toIso8601String(),
      });
    });

    for (int i = 0; i < fullText.length; i++) {
      // add tiny pauses on punctuation for more human feel
      final char = fullText[i];
      await Future.delayed(
        Duration(
          milliseconds: char == '.' || char == ',' || char == '?' ? 40 : 18,
        ),
      );
      setState(() {
        messages.last['text'] = fullText.substring(0, i + 1);
      });
      _scrollToBottom(delayMs: 10);
    }

    setState(() {
      _isTyping = false;
    });

    // persist the completed AI message
    _saveMessageToFirestore(messages.last);
    await _saveLocalState();
  }

  // ------------------------
  // Favorites
  // ------------------------
  void _toggleFavorite(int index) {
    setState(() {
      if (favorites.contains(index)) {
        favorites.remove(index);
      } else {
        favorites.add(index);
      }
    });
    _saveLocalState();
  }

  // ------------------------
  // UI Helpers
  // ------------------------
  Widget _buildMessageCard(Map<String, dynamic> message, int index) {
    final role = message['role'] as String? ?? 'system';
    final isUser = role == 'user';
    final isImage = role == 'image';
    final text = (message['text'] ?? '') as String;

    final bubbleGradient = isUser
        ? const LinearGradient(colors: [Color(0xFF6A11CB), Color(0xFF2575FC)])
        : const LinearGradient(colors: [Color(0xFFFFF6F0), Color(0xFFFCE4EC)]);

    final textColor = isUser ? Colors.white : Colors.black87;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 240),
      curve: Curves.easeOut,
      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.78,
        ),
        child: Card(
          elevation: 2,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          color: Colors.transparent,
          child: Container(
            decoration: BoxDecoration(
              gradient: bubbleGradient,
              borderRadius: BorderRadius.only(
                topLeft: const Radius.circular(20),
                topRight: const Radius.circular(20),
                bottomLeft: Radius.circular(isUser ? 20 : 6),
                bottomRight: Radius.circular(isUser ? 6 : 20),
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black12,
                  blurRadius: 6,
                  offset: Offset(0, 3),
                ),
              ],
            ),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (isImage && message['imagePath'] != null)
                  GestureDetector(
                    onTap: () {
                      // open full-screen image viewer - simple dialog for now
                      showDialog(
                        context: context,
                        builder: (_) => Dialog(
                          child: Image.file(
                            File(message['imagePath']),
                            fit: BoxFit.contain,
                          ),
                        ),
                      );
                    },
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: Image.file(
                        File(message['imagePath']),
                        width: 200,
                        height: 200,
                        fit: BoxFit.cover,
                      ),
                    ),
                  ),
                if (!isImage)
                  Text(
                    text,
                    style: TextStyle(
                      color: textColor,
                      fontSize: 15,
                      height: 1.4,
                    ),
                  ),
                const SizedBox(height: 6),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (!isUser)
                      GestureDetector(
                        onTap: () => _speak(text),
                        child: Padding(
                          padding: const EdgeInsets.only(right: 8.0),
                          child: Icon(
                            Icons.volume_up,
                            size: 18,
                            color: textColor,
                          ),
                        ),
                      ),
                    if (!isUser)
                      GestureDetector(
                        onTap: () => _toggleFavorite(index),
                        child: Icon(
                          favorites.contains(index)
                              ? Icons.favorite
                              : Icons.favorite_border,
                          size: 18,
                          color: favorites.contains(index)
                              ? Colors.redAccent
                              : textColor,
                        ),
                      ),
                    const SizedBox(width: 6),
                    Text(
                      _formatTimestamp(message['ts']),
                      style: TextStyle(
                        color: textColor.withValues(alpha: 0.7),
                        fontSize: 11,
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

  String _formatTimestamp(dynamic ts) {
    try {
      final dt = ts == null ? DateTime.now() : DateTime.parse(ts);
      final hh = dt.hour.toString().padLeft(2, '0');
      final mm = dt.minute.toString().padLeft(2, '0');
      return "$hh:$mm";
    } catch (e) {
      return "";
    }
  }

  // ------------------------
  // Quick suggestions
  // ------------------------
  final List<String> suggestions = [
    "Outfit ideas for casual weekend",
    "Hairstyle for round face",
    "Colors that suit warm skin tone",
    "Office wear for summer",
    "Date night outfit suggestions",
  ];

  // ------------------------
  // Clear / New chat
  // ------------------------
  Future<void> _clearChat({bool clearRemote = false}) async {
    setState(() {
      messages.clear();
      favorites.clear();
    });
    await _saveLocalState();

    if (clearRemote) {
      // delete Firestore collection items (use with care)
      final batch = _firestore.batch();
      final col = await _firestore
          .collection('users')
          .doc(currentUserId)
          .collection('ai_chats')
          .get();
      for (var d in col.docs) {
        batch.delete(d.reference);
      }
      await batch.commit();
    }
  }

  // ------------------------
  // Build UI
  // ------------------------
  @override
  Widget build(BuildContext context) {
    final themeBackground = _darkMode
        ? const LinearGradient(
            colors: [Color(0xff0F2027), Color(0xff203A43), Color(0xff2C5364)],
          )
        : const LinearGradient(colors: [Color(0xffE8F0F2), Color(0xffF7F9FB)]);

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        leading: Padding(
          padding: const EdgeInsets.only(left: 28.0),
          child: Row(
            children: [
              DropdownButton<String>(
                menuWidth: 100,
                value: lang,
                underline: const SizedBox(),
                icon: Icon(
                  Icons.language,
                  size: 24,
                  color: _darkMode ? Colors.white : Colors.black,
                ),
                dropdownColor: _darkMode ? Colors.black87 : Colors.white,

                // <-- this hides selected text from button
                selectedItemBuilder: (context) {
                  return [
                    "en",
                    "hi",
                    "mr",
                  ].map((e) => const SizedBox()).toList();
                },

                items: [
                  DropdownMenuItem(
                    value: "en",
                    child: Text(
                      "English",
                      style: TextStyle(
                        color: _darkMode ? Colors.white : Colors.black,
                      ),
                    ),
                  ),
                  DropdownMenuItem(
                    value: "hi",
                    child: Text(
                      "Hindi",
                      style: TextStyle(
                        color: _darkMode ? Colors.white : Colors.black,
                      ),
                    ),
                  ),
                  DropdownMenuItem(
                    value: "mr",
                    child: Text(
                      "Marathi",
                      style: TextStyle(
                        color: _darkMode ? Colors.white : Colors.black,
                      ),
                    ),
                  ),
                ],

                onChanged: (v) {
                  setState(() => lang = v!);
                },
              ),
            ],
          ),
        ),
        title: Text(
          "Style AI Advisor",
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: _darkMode ? Colors.white : Colors.black87,
          ),
        ),
        centerTitle: true,
        backgroundColor: Colors.transparent,
        elevation: 0,
        actions: [
          IconButton(
            tooltip: "Toggle Theme",
            onPressed: () => setState(() => _darkMode = !_darkMode),
            color: _darkMode ? Colors.white : Colors.black87,
            icon: Icon(
              _darkMode ? Icons.wb_sunny_outlined : Icons.nights_stay_outlined,
            ),
          ),
          PopupMenuButton<String>(
            style: ButtonStyle(
              backgroundColor: WidgetStateProperty.all(
                _darkMode ? Colors.white : Colors.black,
              ),
            ),
            color: _darkMode ? Colors.white : Colors.black,
            onSelected: (v) {
              if (v == 'clear_local') _clearChat(clearRemote: false);
              if (v == 'clear_remote') _clearChat(clearRemote: true);
            },
            itemBuilder: (_) => [
              const PopupMenuItem(
                value: 'clear_local',
                child: Text('Clear local chat'),
              ),
              const PopupMenuItem(
                value: 'clear_remote',
                child: Text('Clear chat (and remote)'),
              ),
            ],
          ),
        ],
      ),
      body: Container(
        decoration: BoxDecoration(gradient: themeBackground),
        child: SafeArea(
          child: Column(
            children: [
              // Suggestion chips
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: suggestions.map((s) {
                      return Padding(
                        padding: const EdgeInsets.only(right: 8.0),
                        child: ActionChip(
                          label: Text(
                            s,
                            style: TextStyle(
                              color: _darkMode ? Colors.black : Colors.black87,
                            ),
                          ),
                          backgroundColor: _darkMode
                              ? Colors.white24
                              : Colors.white,
                          onPressed: () {
                            _controller.text = s;
                            _sendMessage();
                          },
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ),

              // Chat list
              Expanded(
                child: ListView.builder(
                  controller: _scrollController,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  itemCount: messages.length + (_isTyping ? 1 : 0),
                  itemBuilder: (context, index) {
                    if (_isTyping && index == messages.length) {
                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        child: Row(
                          children: [
                            const Padding(
                              padding: EdgeInsets.only(right: 8),
                              child: Text("🎨", style: TextStyle(fontSize: 20)),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 10,
                              ),
                              decoration: BoxDecoration(
                                color: _darkMode
                                    ? Colors.white24
                                    : Colors.black12,
                                borderRadius: BorderRadius.circular(16),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: const [
                                  SizedBox(width: 6),
                                  SizedBox(
                                    width: 8,
                                    height: 8,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  ),
                                  SizedBox(width: 8),
                                  Text(
                                    "Style AI is typing...",
                                    style: TextStyle(fontSize: 13),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      );
                    }
                    final msg = messages[index];
                    return _buildMessageCard(msg, index);
                  },
                ),
              ),

              if (_isLoading && !_isTyping)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 8),
                  child: CircularProgressIndicator(color: Colors.pinkAccent),
                ),

              // Input area
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                color: Colors.transparent,
                child: Row(
                  children: [
                    // mic
                    Container(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: _darkMode ? Colors.white12 : Colors.black12,
                      ),
                      child: IconButton(
                        icon: Icon(
                          _isListening ? Icons.mic : Icons.mic_none,
                          color: _darkMode ? Colors.white : Colors.black87,
                        ),
                        onPressed: _toggleListening,
                      ),
                    ),
                    const SizedBox(width: 8),

                    // image picker
                    Container(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: _darkMode ? Colors.white12 : Colors.black12,
                      ),
                      child: PopupMenuButton<String>(
                        onSelected: (v) {
                          if (v == 'camera') _pickImage(ImageSource.camera);
                          if (v == 'gallery') _pickImage(ImageSource.gallery);
                        },
                        itemBuilder: (_) => const [
                          PopupMenuItem(value: 'camera', child: Text('Camera')),
                          PopupMenuItem(
                            value: 'gallery',
                            child: Text('Gallery'),
                          ),
                        ],
                        child: Padding(
                          padding: const EdgeInsets.all(8.0),
                          child: Icon(
                            Icons.photo_camera,
                            color: _darkMode ? Colors.white : Colors.black87,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),

                    // text field
                    Expanded(
                      child: TextField(
                        controller: _controller,
                        style: TextStyle(
                          color: _darkMode ? Colors.white : Colors.black87,
                        ),
                        decoration: InputDecoration(
                          hintText: "Ask about fashion, style, colors...",
                          hintStyle: TextStyle(
                            color: _darkMode ? Colors.white54 : Colors.black38,
                          ),
                          filled: true,
                          fillColor: _darkMode ? Colors.white10 : Colors.white,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 14,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(30),
                            borderSide: BorderSide.none,
                          ),
                        ),
                        onSubmitted: (_) => _sendMessage(),
                      ),
                    ),

                    const SizedBox(width: 10),
                    // send button
                    Container(
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: LinearGradient(
                          colors: [Color(0xFF6A11CB), Color(0xFF2575FC)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                      ),
                      child: IconButton(
                        icon: const Icon(Icons.send, color: Colors.white),
                        onPressed: _sendMessage,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
