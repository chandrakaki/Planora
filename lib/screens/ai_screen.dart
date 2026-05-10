import 'package:flutter/material.dart';

class AiScreen extends StatefulWidget {
  const AiScreen({super.key});

  @override
  State<AiScreen> createState() => _AiScreenState();
}

class _AiScreenState extends State<AiScreen> {
  final TextEditingController _ctrl = TextEditingController();

  final List<Map<String, dynamic>> _msgs = [];

  bool _loading = false;

  Future<void> _send(String text) async {
    final msg = text.trim();

    if (msg.isEmpty) return;

    setState(() {
      _msgs.add({
        'text': msg,
        'isUser': true,
      });

      _loading = true;
    });

    _ctrl.clear();

    await Future.delayed(const Duration(milliseconds: 800));

    String reply;

    final lower = msg.toLowerCase();

    if (lower.contains('study')) {
      reply =
          '📚 Study 2 subjects today.\n\n• 1 hard subject\n• 1 easy revision\n\nUse 50-10 focus method.';
    } else if (lower.contains('revision')) {
      reply =
          '🔁 Revision Tip:\n\nUse Active Recall + Spaced Repetition.';
    } else if (lower.contains('physics')) {
      reply =
          '⚡ Physics:\n\nUnderstand concepts first, then solve numericals.';
    } else {
      reply =
          '🤖 Stay consistent and revise daily. Small progress every day matters.';
    }

    setState(() {
      _msgs.add({
        'text': reply,
        'isUser': false,
      });

      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('AI Assistant'),
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView.builder(
              itemCount: _msgs.length,
              itemBuilder: (context, index) {
                final msg = _msgs[index];

                return Align(
                  alignment: msg['isUser']
                      ? Alignment.centerRight
                      : Alignment.centerLeft,
                  child: Container(
                    margin: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: msg['isUser']
                          ? Colors.blue.shade100
                          : Colors.grey.shade300,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(msg['text']),
                  ),
                );
              },
            ),
          ),

          if (_loading)
            const Padding(
              padding: EdgeInsets.all(8),
              child: CircularProgressIndicator(),
            ),

          Padding(
            padding: const EdgeInsets.all(8),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _ctrl,
                    decoration: const InputDecoration(
                      hintText: 'Ask something...',
                      border: OutlineInputBorder(),
                    ),
                    onSubmitted: _send,
                  ),
                ),

                const SizedBox(width: 8),

                IconButton(
                  onPressed: () => _send(_ctrl.text),
                  icon: const Icon(Icons.send),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}