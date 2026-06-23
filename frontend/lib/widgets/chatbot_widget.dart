import 'package:flutter/material.dart';
import 'package:flutter_chat_ui/flutter_chat_ui.dart';
import 'package:flutter_chat_types/flutter_chat_types.dart' as types;
import 'package:http/http.dart' as http;
import 'dart:convert';

class ChatbotWidget extends StatefulWidget {
  final String userId;

  const ChatbotWidget({Key? key, required this.userId}) : super(key: key);

  @override
  ChatbotWidgetState createState() => ChatbotWidgetState();
}

class ChatbotWidgetState extends State<ChatbotWidget>
    with TickerProviderStateMixin {
  final List<types.Message> _messages = [];
  bool _isSending = false;
  bool _isTyping = false;
  late AnimationController _animationController;
  late AnimationController _bounceController;
  late Animation<double> _fadeAnimation;
  late Animation<double> _bounceAnimation;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 400),
      vsync: this,
    );
    _bounceController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );

    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.elasticOut),
    );
    _bounceAnimation = Tween<double>(begin: 0.8, end: 1.0).animate(
      CurvedAnimation(parent: _bounceController, curve: Curves.elasticOut),
    );

    _animationController.forward();
    _bounceController.repeat(reverse: true);
  }

  @override
  void dispose() {
    _animationController.dispose();
    _bounceController.dispose();
    super.dispose();
  }

  Future<void> _sendMessage(types.PartialText message) async {
    if (message.text.isEmpty) return;

    setState(() {
      _isSending = true;
      _isTyping = true;
    });

    try {
      final now = DateTime.now();

      final userMessage = types.TextMessage(
        id: now.millisecondsSinceEpoch.toString(),
        text: message.text,
        author: types.User(
          id: widget.userId,
          firstName: '😊 Vous',
          imageUrl: 'https://cdn-icons-png.flaticon.com/512/1077/1077012.png',
        ),
        createdAt: now.millisecondsSinceEpoch,
      );
      setState(() => _messages.insert(0, userMessage));

      final typingMessage = types.TextMessage(
        id: 'typing_${now.millisecondsSinceEpoch}',
        text: '🤖 Assistant est en train d\'écrire...',
        author: types.User(
          id: 'bot',
          firstName: '🤖 Assistant',
          imageUrl: 'https://cdn-icons-png.flaticon.com/512/4712/4712027.png',
        ),
        createdAt: now.millisecondsSinceEpoch - 1,
      );
      setState(() => _messages.insert(0, typingMessage));

      await Future.delayed(const Duration(milliseconds: 1500));

      setState(() {
        _messages.removeWhere((msg) => msg.id.startsWith('typing_'));
      });

      final response = await http.post(
        Uri.parse('http://192.168.43.67:3000/chat/messages'),
        headers: {
          'Content-Type': 'application/json; charset=utf-8',
          'Accept': 'application/json',
        },
        body: utf8.encode(
          jsonEncode({
            'userId': widget.userId,
            'content': message.text,
            'isBot': false,
            'timestamp': now.toIso8601String(),
          }),
        ),
      );

      if (response.statusCode == 200) {
        final decodedResponse = utf8.decode(response.bodyBytes);
        final botMessageData = jsonDecode(decodedResponse);

        final botMessage = types.TextMessage(
          id: botMessageData['id'],
          text: botMessageData['content'],
          author: types.User(
            id: 'bot',
            firstName: '🤖 Assistant',
            imageUrl: 'https://cdn-icons-png.flaticon.com/512/4712/4712027.png',
          ),
          createdAt:
              DateTime.parse(
                botMessageData['timestamp'],
              ).millisecondsSinceEpoch,
        );
        setState(() => _messages.insert(0, botMessage));
      }
    } catch (e) {
      setState(() {
        _messages.removeWhere((msg) => msg.id.startsWith('typing_'));
      });
      _showError('Erreur: $e');
    } finally {
      setState(() {
        _isSending = false;
        _isTyping = false;
      });
    }
  }

  void _showError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Text('😱 ', style: TextStyle(fontSize: 18)),
            Expanded(child: Text(message)),
          ],
        ),
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.only(bottom: 100, left: 20, right: 20),
        backgroundColor: const Color(0xFFFF6B6B),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),
    );
  }

  Widget _buildCartoonHeader() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF4ECDC4), Color(0xFF44A08D), Color(0xFF093637)],
        ),
        borderRadius: BorderRadius.vertical(top: Radius.circular(25)),
      ),
      child: Row(
        children: [
          ScaleTransition(
            scale: _bounceAnimation,
            child: Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.3),
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: Colors.white.withOpacity(0.5),
                    blurRadius: 15,
                    spreadRadius: 2,
                  ),
                ],
              ),
              child: const Text('🤖', style: TextStyle(fontSize: 24)),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  '💬 Assistant',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                    shadows: [
                      Shadow(
                        color: Colors.black26,
                        offset: Offset(1, 1),
                        blurRadius: 3,
                      ),
                    ],
                  ),
                ),
                Row(
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: const BoxDecoration(
                        color: Color(0xFF95E1D3),
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      _isTyping ? '✍️ En train d\'écrire...' : '🟢 En ligne',
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.9),
                        fontSize: 12,
                        fontStyle:
                            _isTyping ? FontStyle.italic : FontStyle.normal,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _fadeAnimation,
      child: Container(
        height: MediaQuery.of(context).size.height * 0.6,
        margin: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(25),
          border: Border.all(color: const Color(0xFF4ECDC4), width: 3),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF4ECDC4).withOpacity(0.3),
              blurRadius: 20,
              spreadRadius: 5,
              offset: const Offset(0, 8),
            ),
            BoxShadow(
              color: Colors.black.withOpacity(0.1),
              blurRadius: 30,
              spreadRadius: 2,
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(25),
          child: Column(
            children: [
              _buildCartoonHeader(),
              Expanded(
                child: Container(
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Color(0xFFFCF8F8), Color(0xFFF8EFEF)],
                    ),
                  ),
                  child: Chat(
                    messages: _messages,
                    onSendPressed: _sendMessage,
                    user: types.User(
                      id: widget.userId,
                      firstName: '😊 Vous',
                      imageUrl:
                          'https://cdn-icons-png.flaticon.com/512/1077/1077012.png',
                    ),
                    showUserNames: true,
                    showUserAvatars: true,
                    theme: DefaultChatTheme(
                      backgroundColor: Colors.transparent,
                      primaryColor: const Color(0xFF4ECDC4),
                      secondaryColor: const Color(0xFFFFE5E5),
                      sentMessageBodyTextStyle: const TextStyle(
                        color: Colors.white,
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        height: 1.3,
                      ),
                      receivedMessageBodyTextStyle: const TextStyle(
                        color: Color(0xFF2D3748),
                        fontSize: 15,
                        fontWeight: FontWeight.w500,
                        height: 1.3,
                      ),
                      inputBackgroundColor: Colors.white,
                      inputTextColor: const Color(0xFF2D3748),
                      inputTextStyle: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w500,
                      ),
                      inputBorderRadius: const BorderRadius.all(
                        Radius.circular(25),
                      ),
                      inputPadding: const EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 12,
                      ),
                      inputMargin: const EdgeInsets.all(12),
                      messageBorderRadius: 18,
                      messageInsetsHorizontal: 14,
                      messageInsetsVertical: 10,
                      sendButtonIcon: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: const BoxDecoration(
                          color: Color(0xFF9E9E9E),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.arrow_forward,
                          color: Colors.white,
                          size: 20,
                        ),
                      ),
                      sendButtonMargin: const EdgeInsets.only(
                        left: 6,
                        right: 12,
                      ),
                      userAvatarNameColors: const [
                        Color(0xFF4ECDC4),
                        Color(0xFF44A08D),
                        Color(0xFF96CEB4),
                      ],
                    ),
                    isAttachmentUploading: _isSending,
                    emptyState: SingleChildScrollView(
                      child: Container(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            ScaleTransition(
                              scale: _bounceAnimation,
                              child: Container(
                                padding: const EdgeInsets.all(20),
                                decoration: BoxDecoration(
                                  color: const Color(
                                    0xFF4ECDC4,
                                  ).withOpacity(0.2),
                                  shape: BoxShape.circle,
                                ),
                                child: const Text(
                                  '💬',
                                  style: TextStyle(fontSize: 40),
                                ),
                              ),
                            ),
                            const SizedBox(height: 16),
                            const Text(
                              '🎉 Commencez la conversation !',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF2D3748),
                              ),
                            ),
                            const SizedBox(height: 8),
                            const Text(
                              '🤖 Posez-moi vos questions sur le picking ou scanning !',
                              style: TextStyle(
                                fontSize: 13,
                                color: Color(0xFF718096),
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void fetchMessages() {}
}
