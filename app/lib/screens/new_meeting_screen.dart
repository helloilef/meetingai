import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import '../api.dart';
import '../db.dart';
import '../models.dart';
import '../settings.dart';

class NewMeetingScreen extends StatefulWidget {
  const NewMeetingScreen({super.key});

  @override
  State<NewMeetingScreen> createState() => _NewMeetingScreenState();
}

class _NewMeetingScreenState extends State<NewMeetingScreen> {
  final _title = TextEditingController();
  final _text = TextEditingController();
  bool _busy = false;
  String? _status;

  @override
  void dispose() {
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
          _status = 'Transcribing audio...';
        });
        final lang = await Settings.language();
        _text.text = await Api.transcribe(File(path), lang);
      }
    } catch (e) {
      _snack('Could not read the file: $e');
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
      _snack('Paste or import a transcript first');
      return;
    }
    setState(() {
      _busy = true;
      _status = 'Analysing the meeting...';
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
      await MeetingDb.instance.insert(meeting); // save in SQLite
      if (!mounted) return;
      Navigator.pop(context, meeting); // setResult(RESULT_OK) + finish()
    } catch (e) {
      _snack('Analysis failed: $e');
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
    return Scaffold(
      appBar: AppBar(title: const Text('New meeting')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            TextField(
              controller: _title,
              decoration: const InputDecoration(
                labelText: 'Title',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: TextField(
                controller: _text,
                maxLines: null,
                expands: true,
                textAlignVertical: TextAlignVertical.top,
                decoration: const InputDecoration(
                  hintText: 'Paste the transcript here, or import a .txt / audio file',
                  border: OutlineInputBorder(),
                ),
              ),
            ),
            const SizedBox(height: 12),
            if (_busy) ...[
              const LinearProgressIndicator(),
              const SizedBox(height: 6),
              Text(_status ?? ''),
              const SizedBox(height: 6),
            ],
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _busy ? null : _pickFile,
                    icon: const Icon(Icons.upload_file),
                    label: const Text('Import file'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton.icon(
                    onPressed: _busy ? null : _analyze,
                    icon: const Icon(Icons.auto_awesome),
                    label: const Text('Analyse'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
