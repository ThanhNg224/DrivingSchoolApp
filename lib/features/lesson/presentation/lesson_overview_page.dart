import 'dart:async';

import 'package:flutter/material.dart';

import '../domain/lesson_mode.dart';
import '../domain/lesson_progress_repository.dart';
import 'lesson_progress_controller.dart';

class LessonOverviewPage extends StatefulWidget {
  const LessonOverviewPage({
    super.key,
    required this.progress,
    required this.lessonBuilder,
  });

  final LessonProgressRepository progress;
  final Widget Function(BuildContext, LessonMode) lessonBuilder;

  @override
  State<LessonOverviewPage> createState() => _LessonOverviewPageState();
}

class _LessonOverviewPageState extends State<LessonOverviewPage> {
  late final LessonProgressController _progress;
  bool _recordMedia = false;
  bool _opening = false;

  @override
  void initState() {
    super.initState();
    _progress = LessonProgressController(widget.progress);
    unawaited(_progress.load());
  }

  @override
  void dispose() {
    _progress.dispose();
    super.dispose();
  }

  Future<void> _openLesson(LessonMode mode) async {
    if (_opening || _progress.busy || _progress.savePending) return;
    setState(() => _opening = true);
    final completed = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (context) => widget.lessonBuilder(context, mode)),
    );
    if (!mounted) return;
    setState(() {
      _opening = false;
      _recordMedia = false;
    });
    if (completed == true) await _progress.recordPractice();
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Driving School Demo')),
      body: SafeArea(
        child: ListenableBuilder(
          listenable: _progress,
          builder: (context, _) {
            final progress = _progress.value;
            final last = progress?.lastPracticed?.toLocal();
            final disabled = _opening || _progress.busy || _progress.savePending;
            return Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 560),
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                  children: [
                    Card(
                      color: colors.primaryContainer,
                      margin: EdgeInsets.zero,
                      child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Image.asset(
                              'assets/images/car.png',
                              width: 64,
                              height: 64,
                              excludeFromSemantics: true,
                            ),
                            const SizedBox(height: 12),
                            Text('Practice lesson', style: text.headlineSmall),
                            const SizedBox(height: 8),
                            const Text(
                              'Watch one bundled demo video with or without a camera. '
                              'This is practice, not a driving test or identity check.',
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
                    Text('On this device', style: text.titleLarge),
                    const SizedBox(height: 8),
                    if (_progress.busy)
                      const LinearProgressIndicator(semanticsLabel: 'Loading practice progress')
                    else if (_progress.failed) ...[
                      Text(_progress.savePending
                          ? 'Could not save this practice.'
                          : 'Could not load practice progress.'),
                      TextButton(
                        onPressed: _progress.savePending
                            ? _progress.recordPractice
                            : _progress.load,
                        child: const Text('Try again'),
                      ),
                      if (_progress.savePending)
                        TextButton(
                          onPressed: _progress.dismissUnsavedPractice,
                          child: const Text('Continue without saving'),
                        ),
                    ] else if (progress == null || progress.practiceCount == 0)
                      const Text('No practice completed yet.')
                    else ...[
                      Text('${progress.practiceCount} completed practice '
                          '${progress.practiceCount == 1 ? 'session' : 'sessions'}'),
                      if (last != null)
                        Text('Last practiced: ${MaterialLocalizations.of(context).formatMediumDate(last)}'),
                    ],
                    const SizedBox(height: 24),
                    Text('Choose how to practice', style: text.titleLarge),
                    const SizedBox(height: 8),
                    const Text(
                      'Camera-guided practice checks face presence on this device. '
                      'It starts paused and resumes when a face is visible. '
                      'It does not measure attention.',
                    ),
                    const SizedBox(height: 8),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      value: _recordMedia,
                      onChanged: disabled ? null : (value) {
                        setState(() => _recordMedia = value);
                      },
                      title: const Text('Include experimental recording'),
                      subtitle: const Text(
                        'Also request microphone permission. Saves clips on this '
                        'device; recording may not be available on every device '
                        'and never restarts after a face is lost.',
                      ),
                    ),
                    const SizedBox(height: 16),
                    FilledButton(
                      onPressed: disabled ? null : () => _openLesson(
                        _recordMedia
                            ? LessonMode.experimentalRecording
                            : LessonMode.facePresence,
                      ),
                      child: const Text('Start camera-guided practice'),
                    ),
                    const SizedBox(height: 8),
                    OutlinedButton(
                      onPressed: disabled ? null : () => _openLesson(LessonMode.preview),
                      child: const Text('Preview without camera'),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
