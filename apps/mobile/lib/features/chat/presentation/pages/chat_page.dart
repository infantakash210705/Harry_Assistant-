import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../bloc/chat_bloc.dart';
import '../bloc/chat_event.dart';
import '../bloc/chat_state.dart';
import '../widgets/message_bubble.dart';
import '../widgets/thinking_indicator.dart';

class ChatPage extends StatefulWidget {
  final String? conversationId;
  const ChatPage({this.conversationId, super.key});
  @override
  State<ChatPage> createState() => _ChatPageState();
}

class _ChatPageState extends State<ChatPage> {
  final _scrollController = ScrollController();
  final _inputController = TextEditingController();

  @override
  void initState() {
    super.initState();
    if (widget.conversationId != null) {
      context.read<ChatBloc>().add(LoadConversationEvent(widget.conversationId!));
    }
  }

  void _sendMessage() {
    final text = _inputController.text.trim();
    if (text.isEmpty) return;
    _inputController.clear();
    context.read<ChatBloc>().add(SendMessageEvent(content: text));
    _scrollToBottom();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0A0A0F),
      appBar: _buildAppBar(),
      body: Column(children: [
        Expanded(
          child: BlocConsumer<ChatBloc, ChatState>(
            listener: (_, state) { if (state.messages.isNotEmpty) _scrollToBottom(); },
            builder: (_, state) {
              if (state.isLoading) return const Center(child: CircularProgressIndicator());
              return ListView.builder(
                controller: _scrollController,
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                itemCount: state.messages.length + (state.isTyping ? 1 : 0),
                itemBuilder: (_, i) {
                  if (i == state.messages.length && state.isTyping) {
                    return ThinkingIndicator(streamingContent: state.streamingToken);
                  }
                  return MessageBubble(message: state.messages[i]);
                },
              );
            },
          ),
        ),
        _buildSuggestions(),
        _buildInputBar(),
      ]),
    );
  }

  AppBar _buildAppBar() => AppBar(
    backgroundColor: const Color(0xFF111118),
    elevation: 0,
    title: Row(children: [
      Container(
        width: 32, height: 32,
        decoration: BoxDecoration(
          gradient: const LinearGradient(colors: [Color(0xFF7C3AED), Color(0xFF2DD4BF)]),
          borderRadius: BorderRadius.circular(8),
        ),
        child: const Center(child: Text('H', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16))),
      ),
      const SizedBox(width: 10),
      const Text('Harry', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w600)),
      const SizedBox(width: 6),
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        decoration: BoxDecoration(color: const Color(0xFF22C55E).withValues(alpha: 0.15), borderRadius: BorderRadius.circular(10)),
        child: const Text('online', style: TextStyle(color: Color(0xFF22C55E), fontSize: 10)),
      ),
    ]),
    actions: [
      IconButton(icon: const Icon(Icons.memory_outlined, color: Color(0xFFAAAAFF)), onPressed: () => Navigator.pushNamed(context, '/memory')),
      IconButton(icon: const Icon(Icons.calendar_today_outlined, color: Color(0xFFAAAAFF)), onPressed: () => Navigator.pushNamed(context, '/planner')),
    ],
  );

  Widget _buildSuggestions() {
    const chips = ['📋 Plan my day', '💧 Log water', '🎯 Check goals', '📚 Study plan'];
    return SizedBox(height: 40, child: ListView.separated(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      itemCount: chips.length,
      separatorBuilder: (_, __) => const SizedBox(width: 8),
      itemBuilder: (_, i) => GestureDetector(
        onTap: () { _inputController.text = chips[i].substring(2); _sendMessage(); },
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: const Color(0xFF1A1A25),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: const Color(0xFF2A2A40)),
          ),
          child: Text(chips[i], style: const TextStyle(color: Color(0xFFAAAAFF), fontSize: 12)),
        ),
      ),
    ));
  }

  Widget _buildInputBar() => Container(
    padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
    color: const Color(0xFF111118),
    child: Row(children: [
      Expanded(
        child: Container(
          decoration: BoxDecoration(
            color: const Color(0xFF1A1A25),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: const Color(0xFF2A2A40)),
          ),
          child: TextField(
            controller: _inputController,
            style: const TextStyle(color: Colors.white, fontSize: 15),
            maxLines: null,
            onSubmitted: (_) => _sendMessage(),
            decoration: const InputDecoration(
              hintText: 'Message Harry...',
              hintStyle: TextStyle(color: Color(0xFF444460)),
              border: InputBorder.none,
              contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            ),
          ),
        ),
      ),
      const SizedBox(width: 8),
      GestureDetector(
        onTap: _sendMessage,
        child: Container(
          width: 42, height: 42,
          decoration: BoxDecoration(
            gradient: const LinearGradient(colors: [Color(0xFF7C3AED), Color(0xFF5B21B6)]),
            borderRadius: BorderRadius.circular(21),
          ),
          child: const Icon(Icons.arrow_upward, color: Colors.white, size: 20),
        ),
      ),
    ]),
  );
}