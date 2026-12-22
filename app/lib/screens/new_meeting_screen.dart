import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import '../api.dart';
import '../db.dart';
import '../models.dart';
import '../settings.dart';
import '../strings.dart';

/// Demo transcript (so you can test or present the app without a recording).
const String kSampleTranscript =
    'Sara: Welcome everyone. Today we decide the launch date.\n'
    'Karim: We agreed to launch on the 15th of March.\n'
    'Sara: Good. Karim will prepare the demo by Friday.\n'
    'Leila: I will write the user guide by next week.\n'
    'Sara: We decided to use Flutter for the mobile app.\n'
    'Karim: Someone needs to book the meeting room tomorrow.\n'
    'Sara: Thanks all, meeting closed.';

class NewMeetingScreen extends StatefulWidget {
  /// Data given by the previous screen (the extras of an Intent), or the text
  /// shared by another app (ACTION_SEND).
  final String? initialText;
  const NewMeetingScreen({super.key, this.initialText});

  @override
  State<NewMeetingScreen> createState() => _NewMeetingScreenState();
}

class _NewMeetingScreenState extends State<NewMeetingScreen>
    with WidgetsBindingObserver {
  final _title = TextEditingController();
  final _text = TextEditingController();
  bool _busy = false;
  String? _status;
  bool _saved = false; // true once the meeting is analysed: no draft to keep

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    debugPrint('MeetingAI: NewMeetingScreen initState'); // ~ onCreate
    _text.addListener(() => setState(() {})); // refresh the character counter
    _restore();
  }

  /// ~ restoring the state at launch (savedInstanceState, Chapter 3):
  /// shared text first, otherwise the draft saved the last time we paused.
  Future<void> _restore() async {
    if (widget.initialText != null && widget.initialText!.isNotEmpty) {
      _text.text = widget.initialText!;
      _snack(L.t('shared_received'));
      return;
    }
    final d = await Settings.loadDraft();
    if (!mounted) return;
    if (d[0].isNotEmpty || d[1].isNotEmpty) {
      _title.text = d[0];
      _text.text = d[1];
      _snack(L.t('draft_restored'));
    }
  }

  /// ~ onPause / onSaveInstanceState: keep the unfinished text.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    debugPrint('MeetingAI: NewMeetingScreen lifecycle = $state');
    if (state == AppLifecycleState.paused && !_saved) {
      Settings.saveDraft(_title.text, _text.text);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    debugPrint('MeetingAI: NewMeetingScreen dispose'); // ~ onDestroy
    _title.dispose();
    _text.dispose();
    super.dispose();
  }

  void _snack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  /// Opens the system file picker (an implicit intent under the hood)
  Future<void> _pickFile() async {
    final res = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['txt', 'mp3', 'wav', 'm4a', 'ogg'],
    );
    if (res.isEmpty) return; // user cancelled
    final path = res.first.path;
    if (path == null) return; // user cancelled = RESULT_CANCELED

    final name = res.first.name;
    if (_title.text.isEmpty) _title.text = name.split('.').first;

    try {
      if (name.toLowerCase().endsWith('.txt')) {
        _text.text = await File(path).readAsString();
      } else {
        setState(() {
          _busy = true;
          _status = L.t('transcribing');
        });
        final lang = await Settings.language();
        _text.text = await Api.transcribe(File(path), lang);
      }
    } catch (e) {
      _snack('${L.t('import_failed')}: $e');
    } finally {
      if (mounted) {
        setState(() {
          _busy = false;
          _status = null;
        });
      }
    }
  }

  Future<void> _analyze() async {
    if (_text.text.trim().isEmpty) {
      _snack(L.t('need_text'));
      return;
    }
    setState(() {
      _busy = true;
      _status = L.t('analysing');
    });
    try {
      final lang = await Settings.language();
      final data = await Api.analyze(_text.text, lang);
      final title = _title.text.trim().isEmpty
          ? 'Meeting ${DateTime.now().toString().substring(0, 16)}'
          : _title.text.trim();
      final meeting = Meeting.fromAnalysis(
        title: title,
        transcript: _text.text,
        data: data,
      );
      final id = await MeetingDb.instance.insert(meeting); // save in SQLite
      _saved = true;
      await Settings.clearDraft();
      if (!mounted) return;
      // setResult(RESULT_OK, intent) + finish()
      Navigator.pop(context, meeting.copyWith(id: id));
    } catch (e) {
      _snack('${L.t('failed')}: $e');
      if (mounted) {
        setState(() {
          _busy = false;
          _status = null;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: Text(L.t('new_meeting'))),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              TextField(
                controller: _title,
                enabled: !_busy,
                decoration: InputDecoration(
                  labelText: L.t('title'),
                  prefixIcon: const Icon(Icons.title),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(18),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Expanded(
                child: TextField(
                  controller: _text,
                  enabled: !_busy,
                  maxLines: null,
                  expands: true,
                  textAlignVertical: TextAlignVertical.top,
                  decoration: InputDecoration(
                    hintText: L.t('transcript_hint'),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(18),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  ActionChip(
                    avatar: const Icon(Icons.auto_fix_high, size: 18),
                    label: Text(L.t('use_sample')),
                    onPressed: _busy
                        ? null
                        : () {
                            _text.text = kSampleTranscript;
                            if (_title.text.isEmpty) _title.text = 'Launch meeting';
                          },
                  ),
                  const SizedBox(width: 8),
                  ActionChip(
                    avatar: const Icon(Icons.clear, size: 18),
                    label: Text(L.t('clear')),
                    onPressed: _busy
                        ? null
                        : () {
                            _text.clear();
                            _title.clear();
                          },
                  ),
                  const Spacer(),
                  Text('${_text.text.length}',
                      style: TextStyle(color: cs.onSurfaceVariant, fontSize: 12)),
                ],
              ),
              const SizedBox(height: 8),
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 250),
                child: _busy
                    ? Column(
                        key: const ValueKey('busy'),
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: const LinearProgressIndicator(minHeight: 8),
                          ),
                          const SizedBox(height: 6),
                          Text('✨ ${_status ?? ''}'),
                          const SizedBox(height: 8),
                        ],
                      )
                    : const SizedBox.shrink(key: ValueKey('idle')),
              ),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _busy ? null : _pickFile,
                      icon: const Icon(Icons.upload_file),
                      label: Text(L.t('import_file')),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: _busy ? null : _analyze,
                      icon: const Icon(Icons.auto_awesome),
                      label: Text(L.t('analyse')),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
