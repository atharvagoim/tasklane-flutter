import 'package:flutter/material.dart';
import 'package:speech_to_text/speech_to_text.dart';

import '../api.dart';
import '../models.dart';
import '../theme.dart';

/// A task described in one line. Returns a filled-in draft for the form, so it is always checked before saving.
class QuickAdd extends StatefulWidget {
  const QuickAdd({super.key, required this.api, required this.aiEnabled, required this.onDraft});
  final Api api;
  final bool aiEnabled;

  /// Null means "open the empty form". Resolves to true once the task was saved.
  final Future<bool> Function(Map<String, dynamic>? draft) onDraft;

  @override
  State<QuickAdd> createState() => _QuickAddState();
}

class _QuickAddState extends State<QuickAdd> {
  final _text = TextEditingController();
  final _speech = SpeechToText();
  bool _listening = false;
  bool _busy = false;

  @override
  void dispose() {
    _speech.cancel();
    _text.dispose();
    super.dispose();
  }

  Future<void> _mic() async {
    if (_listening) {
      await _speech.stop();
      if (mounted) setState(() => _listening = false);
      return;
    }
    final before = _text.text.trim();
    var ready = false;
    try {
      ready = await _speech.initialize(
        onStatus: (status) {
          if (mounted && status != 'listening') setState(() => _listening = false);
        },
        onError: (_) {
          if (mounted) setState(() => _listening = false);
        },
      );
      if (ready) {
        await _speech.listen(onResult: (result) {
          if (!mounted) return;
          final all = [before, result.recognizedWords].where((s) => s.isNotEmpty).join(' ');
          _text.text = all.length > 500 ? all.substring(0, 500) : all;
        });
      }
    } catch (_) {
      ready = false;
    }
    if (!mounted) return;
    setState(() => _listening = ready);
    if (!ready) showMessage(context, 'Voice input is not available. Check the microphone permission.');
  }

  Future<void> _add() async {
    if (_listening) await _mic();
    final text = _text.text.trim();
    Map<String, dynamic>? draft;
    if (text.isNotEmpty) {
      if (widget.aiEnabled && text.length >= 3) {
        setState(() => _busy = true);
        try {
          final now = DateTime.now();
          const days = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];
          final result = (await widget.api.post('/ai/quick-add', {
            'text': text,
            'localNow': '${now.toIso8601String().substring(0, 16)} (${days[now.weekday - 1]})',
          }))['result'] as Map<String, dynamic>;
          draft = {
            'title': result['title'],
            'description': result['description'] ?? '',
            'priority': result['priority'],
            'dueAt': DateTime.parse(result['dueLocal'] as String),
          };
        } on ApiException {
          // The offline reader takes over.
        } finally {
          if (mounted) setState(() => _busy = false);
        }
      }
      if (draft == null) {
        final parsed = parseQuickAdd(text);
        draft = {
          'title': parsed.title.length > 150 ? parsed.title.substring(0, 150) : parsed.title,
          'priority': parsed.priority,
          'dueAt': parsed.dueAt,
        };
      }
    }
    if (mounted && await widget.onDraft(draft) && mounted) _text.clear();
  }

  @override
  Widget build(BuildContext context) {
    final c = Palette.of(context);
    final border = OutlineInputBorder(borderRadius: BorderRadius.circular(99), borderSide: BorderSide.none);
    return Row(children: [
      Expanded(
        child: TextField(
          controller: _text,
          maxLength: 500,
          readOnly: _listening || _busy,
          onSubmitted: (_) => _add(),
          style: const TextStyle(color: Colors.white),
          decoration: InputDecoration(
            counterText: '',
            fillColor: c.field,
            hintText: _listening ? 'Listening…' : 'Describe a task to add',
            hintStyle: const TextStyle(color: Color(0xFFC3C9D6)),
            enabledBorder: border,
            focusedBorder: border,
          ),
        ),
      ),
      const SizedBox(width: 8),
      RoundButton(
        'mic',
        label: _listening ? 'Stop dictation' : 'Dictate a task',
        color: _listening ? const Color(0xFFB4321C) : lime,
        iconColor: _listening ? Colors.white : night,
        onTap: _busy ? null : _mic,
      ),
      const SizedBox(width: 8),
      Pill(_busy ? '…' : 'Add', color: blue, onTap: _busy ? null : _add),
    ]);
  }
}
