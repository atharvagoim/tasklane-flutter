import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../api.dart';
import '../art.dart';
import '../models.dart';
import '../theme.dart';

const _ideas = [
  (icon: 'bulb', label: 'Explain this task', question: 'Explain what this task involves'),
  (icon: 'globe', label: 'Find useful resources', question: 'Find useful resources for this task'),
  (icon: 'flag', label: 'How should I start?', question: 'How should I start?'),
];

Future<void> _openLink(String url) async {
  final uri = Uri.tryParse(url);
  if (uri != null && (uri.scheme == 'https' || uri.scheme == 'http')) {
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }
}

/// A chat about one task, saved with it on the server.
class AskAi extends StatefulWidget {
  const AskAi({super.key, required this.api, required this.task});
  final Api api;
  final Task task;

  @override
  State<AskAi> createState() => _AskAiState();
}

class _AskAiState extends State<AskAi> {
  final _question = TextEditingController();
  final _links = <TapGestureRecognizer>[];
  List<dynamic>? _turns;
  String? _asking;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _question.dispose();
    for (final link in _links) {
      link.dispose();
    }
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final turns = (await widget.api.get('/ai/chat/${widget.task.id}'))['turns'] as List;
      if (mounted) setState(() => _turns = turns);
    } on ApiException catch (e) {
      if (mounted) {
        setState(() => _turns = []);
        showMessage(context, e);
      }
    }
  }

  Future<void> _ask(String text) async {
    if (text.isEmpty || _turns == null || _asking != null) return;
    setState(() => _asking = text);
    _question.clear();
    try {
      final reply = await widget.api.post('/ai/ask', {
        'taskId': widget.task.id,
        'question': text,
        // Minutes behind UTC, as the server expects.
        'tzOffset': -DateTime.now().timeZoneOffset.inMinutes,
      });
      if (mounted) setState(() => _turns = [..._turns!, {'question': text, ...reply}]);
    } on ApiException catch (e) {
      if (mounted) {
        _question.text = text;
        showMessage(context, e);
      }
    } finally {
      if (mounted) setState(() => _asking = null);
    }
  }

  Future<void> _newChat() async {
    if (!await confirm(context, 'Start a new chat?', 'The earlier messages for this task will be deleted.', 'New chat')) return;
    try {
      await widget.api.delete('/ai/chat/${widget.task.id}');
      if (mounted) setState(() => _turns = []);
    } on ApiException catch (e) {
      if (mounted) showMessage(context, e);
    }
  }

  /// **bold** and [title](url) links, which is all the server asks the model to use.
  TextSpan _rich(String text) {
    final spans = <InlineSpan>[];
    var last = 0;
    for (final m in RegExp(r'\*\*(.+?)\*\*|\[([^\]]+)\]\((https?://[^\s)]+)\)').allMatches(text)) {
      spans.add(TextSpan(text: text.substring(last, m.start)));
      if (m.group(1) != null) {
        spans.add(TextSpan(text: m.group(1), style: const TextStyle(fontWeight: FontWeight.w700)));
      } else {
        final tap = TapGestureRecognizer()..onTap = () => _openLink(m.group(3)!);
        _links.add(tap);
        spans.add(TextSpan(text: m.group(2), recognizer: tap, style: TextStyle(color: Palette.of(context).link)));
      }
      last = m.end;
    }
    spans.add(TextSpan(text: text.substring(last)));
    return TextSpan(children: spans);
  }

  Widget _bubble(Widget child, {required bool mine}) => Align(
        alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
        child: Container(
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
          decoration: BoxDecoration(color: mine ? blue : Palette.of(context).mist, borderRadius: BorderRadius.circular(20)),
          child: child,
        ),
      );

  @override
  Widget build(BuildContext context) {
    for (final link in _links) {
      link.dispose();
    }
    _links.clear();
    final c = Palette.of(context);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
      PanelTitle(widget.task.title, small: 'Ask AI about'),
      if (_turns == null) const Center(child: CircularProgressIndicator()),
      if (_turns?.isEmpty == true && _asking == null)
        for (final idea in _ideas)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Glass(
              radius: 20,
              color: c.mist,
              padding: const EdgeInsets.all(16),
              onTap: () => _ask(idea.question),
              child: Row(children: [
                AppIcon(idea.icon, color: idea.icon == 'globe' ? c.link : idea.icon == 'flag' ? c.danger : priorityInk('medium', c)),
                const SizedBox(width: 14),
                Expanded(child: Text(idea.label, style: const TextStyle(fontWeight: FontWeight.w600))),
                AppIcon('right', size: 18, color: c.muted),
              ]),
            ),
          ),
      for (final turn in _turns ?? []) ...[
        _bubble(Text(turn['question'] as String, style: const TextStyle(color: Colors.white)), mine: true),
        _bubble(SelectableText.rich(_rich(turn['answer'] as String)), mine: false),
        for (final s in (turn['sources'] as List? ?? []))
          InkWell(
            onTap: () => _openLink(s['url'] as String),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
              child: Text(s['title'] as String, style: TextStyle(color: c.link)),
            ),
          ),
      ],
      if (_asking != null) ...[
        _bubble(Text(_asking!, style: const TextStyle(color: Colors.white)), mine: true),
        _bubble(Text('Finding the best answer…', style: TextStyle(color: c.muted)), mine: false),
      ],
      const SizedBox(height: 6),
      TextField(
        controller: _question,
        maxLength: 500,
        onSubmitted: (v) => _ask(v.trim()),
        decoration: InputDecoration(
          counterText: '',
          hintText: 'Ask anything…',
          suffixIcon: Padding(
            padding: const EdgeInsets.all(4),
            child: RoundButton('send', label: 'Send', color: blue, size: 40, onTap: () => _ask(_question.text.trim())),
          ),
        ),
      ),
      const SizedBox(height: 8),
      Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        Flexible(child: Text('AI can be wrong, so check important facts.', style: TextStyle(fontSize: 12, color: c.muted))),
        if (_turns?.isNotEmpty == true) TextButton(onPressed: _newChat, child: const Text('New chat')),
      ]),
    ]);
  }
}
