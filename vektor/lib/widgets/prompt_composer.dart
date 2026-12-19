library prompt_composer;

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../state/vektor_controller.dart';
import '../theme/vektor_theme.dart';

/// Bottom pinned bar: text input + Camera + Gallery + Send.
class PromptComposerBar extends StatefulWidget {
  final VektorController controller;

  const PromptComposerBar({super.key, required this.controller});

  @override
  State<PromptComposerBar> createState() => _PromptComposerBarState();
}

class _PromptComposerBarState extends State<PromptComposerBar> {
  final _text = TextEditingController();

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.of(context).viewPadding.bottom;
    return SafeArea(
      top: false,
      child: Container(
        color: VektorTheme.background,
        padding: EdgeInsets.fromLTRB(16, 10, 16, 8 + bottom),
        child: Row(
          children: [
            _iconButton(Icons.camera_alt, VektorTheme.accent1,
                () => widget.controller.submitImage(ImageSource.camera)),
            const SizedBox(width: 8),
            _iconButton(Icons.photo_library, VektorTheme.accent2,
                () => widget.controller.submitImage(ImageSource.gallery)),
            const SizedBox(width: 10),
            Expanded(
              child: TextField(
                controller: _text,
                style: VektorTheme.bodyText(),
                maxLines: null,
                textInputAction: TextInputAction.send,
                decoration: const InputDecoration(
                  hintText: 'Ask a physics or math problem…',
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  contentPadding: EdgeInsets.zero,
                ),
                onSubmitted: (_) => _send(),
              ),
            ),
            const SizedBox(width: 10),
            // NOTE: the global theme gives ElevatedButton minimumSize
            // Size(double.infinity, 44), which would make this bare button in
            // a Row demand w=Infinity and crash Scaffold.body layout. Override
            // it to Size.zero so the button shrink-wraps to its content.
            ElevatedButton(
              style: ElevatedButton.styleFrom(minimumSize: Size.zero),
              onPressed: _send,
              child: const Text('SEND'),
            ),
          ],
        ),
      ),
    );
  }

  IconButton _iconButton(IconData icon, Color color, VoidCallback onPressed) {
    return IconButton(
      icon: Icon(icon, color: color, size: 20),
      onPressed: onPressed,
      constraints: const BoxConstraints.tightFor(width: 40, height: 40),
      padding: EdgeInsets.zero,
      style: IconButton.styleFrom(
        backgroundColor: VektorTheme.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  void _send() {
    widget.controller.submitText(_text.text);
    _text.clear();
  }
}
