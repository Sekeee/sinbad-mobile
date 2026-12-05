import 'package:flutter/material.dart';

import '../theme/sb.dart';

/// Chat (T6 / G4) isn't in the app yet: the API has no chat. The tab is here so the bar matches the
/// design, and says so plainly instead of showing a made-up conversation.
class ChatScreen extends StatelessWidget {
  const ChatScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          height: 60,
          padding: const EdgeInsets.symmetric(horizontal: Sb.gutter),
          alignment: Alignment.centerLeft,
          decoration: const BoxDecoration(
            border: Border(bottom: BorderSide(color: Sb.line)),
          ),
          child: const Text('Chat', style: Sb.title),
        ),
        Expanded(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(Sb.space6),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  const Icon(
                    Icons.chat_bubble_outline,
                    size: 32,
                    color: Sb.ink3,
                  ),
                  const SizedBox(height: Sb.space3),
                  Text("Chat isn't here yet", style: Sb.bold),
                  const SizedBox(height: Sb.space1),
                  Text(
                    "You'll be able to message your guide and the group here.",
                    textAlign: TextAlign.center,
                    style: Sb.smallMuted,
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}
