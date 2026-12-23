import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

class EmojiAvatar extends StatelessWidget {
  const EmojiAvatar({super.key, required this.emoji, required this.color});

  final String emoji;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 48,
      height: 48,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(15),
      ),
      // A11y : emoji décoratif.
      child: ExcludeSemantics(
        child: Text(
          emoji,
          style: TextStyle(
            fontSize: 24,
            // Force color emoji on iOS for dingbats like ✈️ (U+2708).
            fontFamily: defaultTargetPlatform == TargetPlatform.iOS ? 'Apple Color Emoji' : null,
          ),
        ),
      ),
    );
  }
}
