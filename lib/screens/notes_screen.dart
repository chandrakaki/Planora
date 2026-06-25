import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:syncfusion_flutter_pdfviewer/pdfviewer.dart';

import '../theme/app_theme.dart';

class NotesScreen extends StatelessWidget {
  const NotesScreen({super.key});

  static const List<_NoteSubject> _subjects = [
    _NoteSubject(
      id: 'os',
      title: 'OS',
      subtitle: 'Operating System',
      icon: Icons.memory_rounded,
      color: AppTheme.primary,
    ),
    _NoteSubject(
      id: 'ada',
      title: 'ADA',
      subtitle: 'Algorithms',
      icon: Icons.account_tree_rounded,
      color: AppTheme.accent,
    ),
    _NoteSubject(
      id: 'se',
      title: 'SE',
      subtitle: 'Software Engineering',
      icon: Icons.design_services_rounded,
      color: AppTheme.success,
    ),
    _NoteSubject(
      id: 'tfc',
      title: 'TFC',
      subtitle: 'Theory of Computation',
      icon: Icons.functions_rounded,
      color: AppTheme.subjectEng,
    ),
  ];

  Future<Map<String, List<_NotePdf>>> _loadNotes(BuildContext context) async {
    final manifest = await AssetManifest.loadFromAssetBundle(
      DefaultAssetBundle.of(context),
    );
    final assets = manifest.listAssets();
    final notesBySubject = {
      for (final subject in _subjects) subject.id: <_NotePdf>[],
    };

    for (final asset in assets) {
      if (!asset.toLowerCase().endsWith('.pdf')) continue;

      for (final subject in _subjects) {
        final prefix = 'assets/notes/${subject.id}/';
        if (!asset.startsWith(prefix)) continue;

        notesBySubject[subject.id]!.add(_NotePdf.fromAsset(asset));
        break;
      }
    }

    for (final notes in notesBySubject.values) {
      notes.sort((a, b) {
        final rankCompare = a.sortRank.compareTo(b.sortRank);
        if (rankCompare != 0) return rankCompare;
        return a.title.compareTo(b.title);
      });
    }

    return notesBySubject;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.bgPage,
      body: SafeArea(
        child: FutureBuilder<Map<String, List<_NotePdf>>>(
          future: _loadNotes(context),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }

            if (snapshot.hasError) {
              return _NotesError(
                message: 'Could not load notes. Please rebuild the app.',
                onRetry: () {
                  Navigator.pushReplacement(
                    context,
                    MaterialPageRoute(builder: (_) => const NotesScreen()),
                  );
                },
              );
            }

            final notesBySubject = snapshot.data ?? const {};

            return SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Notes',
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.textDark,
                    ),
                  ),
                  const SizedBox(height: 2),
                  const Text(
                    'Browse offline PDF notes by subject',
                    style: TextStyle(fontSize: 13, color: AppTheme.textMuted),
                  ),
                  const SizedBox(height: 24),
                  ListView.separated(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: _subjects.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 12),
                    itemBuilder: (context, index) {
                      final subject = _subjects[index];
                      final notes = notesBySubject[subject.id] ?? const [];

                      return _SubjectCard(
                        subject: subject,
                        noteCount: notes.length,
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => SubjectNotesScreen(
                                subject: subject,
                                notes: notes,
                              ),
                            ),
                          );
                        },
                      );
                    },
                  ),
                  const SizedBox(height: 100),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class SubjectNotesScreen extends StatelessWidget {
  final _NoteSubject subject;
  final List<_NotePdf> notes;

  const SubjectNotesScreen({required this.subject, required this.notes});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.bgPage,
      appBar: AppBar(title: Text(subject.title)),
      body: SafeArea(
        child: notes.isEmpty
            ? const _EmptyNotesState(
                title: 'No PDFs found',
                message: 'Add PDF files to this subject folder and rebuild.',
              )
            : ListView.separated(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
                itemCount: notes.length,
                separatorBuilder: (_, _) => const SizedBox(height: 10),
                itemBuilder: (context, index) {
                  final note = notes[index];

                  return _PdfTile(
                    note: note,
                    color: subject.color,
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => PdfViewerScreen(note: note),
                        ),
                      );
                    },
                  );
                },
              ),
      ),
    );
  }
}

class PdfViewerScreen extends StatefulWidget {
  final _NotePdf note;

  const PdfViewerScreen({required this.note});

  @override
  State<PdfViewerScreen> createState() => _PdfViewerScreenState();
}

class _PdfViewerScreenState extends State<PdfViewerScreen> {
  late Future<void> _assetCheck;
  String? _loadError;

  @override
  void initState() {
    super.initState();
    _assetCheck = _verifyAsset();
  }

  Future<void> _verifyAsset() async {
    await rootBundle.load(widget.note.assetPath);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.bgPage,
      appBar: AppBar(title: Text(widget.note.title)),
      body: FutureBuilder<void>(
        future: _assetCheck,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError || _loadError != null) {
            return _NotesError(
              message: _loadError ?? 'This PDF could not be found in assets.',
              onRetry: () {
                setState(() {
                  _loadError = null;
                  _assetCheck = _verifyAsset();
                });
              },
            );
          }

          return SfPdfViewer.asset(
            widget.note.assetPath,
            onDocumentLoadFailed: (details) {
              setState(() {
                _loadError = details.description.isEmpty
                    ? 'This PDF could not be opened.'
                    : details.description;
              });
            },
          );
        },
      ),
    );
  }
}

class _SubjectCard extends StatelessWidget {
  final _NoteSubject subject;
  final int noteCount;
  final VoidCallback onTap;

  const _SubjectCard({
    required this.subject,
    required this.noteCount,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Ink(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppTheme.cardBg,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppTheme.borderColor, width: 0.5),
        ),
        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: subject.color.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(subject.icon, color: subject.color, size: 24),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    subject.title,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.textDark,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    subject.subtitle,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppTheme.textMuted,
                    ),
                  ),
                ],
              ),
            ),
            Text(
              '$noteCount PDF${noteCount == 1 ? '' : 's'}',
              style: const TextStyle(fontSize: 12, color: AppTheme.textMuted),
            ),
            const SizedBox(width: 8),
            const Icon(Icons.chevron_right_rounded, color: AppTheme.textMuted),
          ],
        ),
      ),
    );
  }
}

class _PdfTile extends StatelessWidget {
  final _NotePdf note;
  final Color color;
  final VoidCallback onTap;

  const _PdfTile({
    required this.note,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Ink(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppTheme.cardBg,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppTheme.borderColor, width: 0.5),
        ),
        child: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(Icons.picture_as_pdf_rounded, color: color, size: 22),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                note.title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.textDark,
                ),
              ),
            ),
            const SizedBox(width: 10),
            const Icon(Icons.open_in_new_rounded, color: AppTheme.textMuted),
          ],
        ),
      ),
    );
  }
}

class _EmptyNotesState extends StatelessWidget {
  final String title;
  final String message;

  const _EmptyNotesState({required this.title, required this.message});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.folder_off_rounded,
              size: 42,
              color: AppTheme.textMuted,
            ),
            const SizedBox(height: 12),
            Text(
              title,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: AppTheme.textDark,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 13, color: AppTheme.textMuted),
            ),
          ],
        ),
      ),
    );
  }
}

class _NotesError extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const _NotesError({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.error_outline_rounded,
              size: 42,
              color: AppTheme.accent,
            ),
            const SizedBox(height: 12),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 13, color: AppTheme.textMuted),
            ),
            const SizedBox(height: 16),
            FilledButton(onPressed: onRetry, child: const Text('Try again')),
          ],
        ),
      ),
    );
  }
}

class _NoteSubject {
  final String id;
  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;

  const _NoteSubject({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.color,
  });
}

class _NotePdf {
  final String assetPath;
  final String title;
  final int sortRank;

  const _NotePdf({
    required this.assetPath,
    required this.title,
    required this.sortRank,
  });

  factory _NotePdf.fromAsset(String assetPath) {
    final fileName = assetPath.split('/').last;
    final title = _readableTitle(fileName);

    return _NotePdf(
      assetPath: assetPath,
      title: title,
      sortRank: _sortRank(fileName),
    );
  }

  static String _readableTitle(String fileName) {
    final name = fileName.replaceFirst(
      RegExp(r'\.pdf$', caseSensitive: false),
      '',
    );
    final lowerName = name.toLowerCase();

    if (lowerName.contains('pyq')) return 'PYQs';
    if (lowerName.contains('semester')) return 'Semester Paper';
    if (lowerName.contains('mid')) return 'Mid Papers';

    final unitMatch = RegExp(
      r'\bunit[\s_-]*(\d+)(?:\s*[-_]\s*(\d+))?',
      caseSensitive: false,
    ).firstMatch(name);
    if (unitMatch != null) {
      final start = unitMatch.group(1)!;
      final end = unitMatch.group(2);
      return end == null ? 'Unit $start' : 'Unit $start-$end';
    }

    final moduleMatch = RegExp(
      r'\bmodule[\s_-]*(\d+)',
      caseSensitive: false,
    ).firstMatch(name);
    if (moduleMatch != null) return 'Module ${moduleMatch.group(1)!}';

    final cleaned = name
        .replaceAll(RegExp(r'[_-]+'), ' ')
        .replaceAll(RegExp(r'\bmerged\b', caseSensitive: false), '')
        .replaceAll(RegExp(r'\(\d+\)'), '')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();

    if (cleaned.isEmpty) return 'PDF Note';

    return cleaned
        .split(' ')
        .map((word) {
          final lower = word.toLowerCase();
          if (const {
            'os',
            'ada',
            'cn',
            'se',
            'tfc',
            'pyqs',
            'see',
          }.contains(lower)) {
            return lower.toUpperCase();
          }
          if (word.length == 1) return word.toUpperCase();
          return '${word[0].toUpperCase()}${word.substring(1).toLowerCase()}';
        })
        .join(' ');
  }

  static int _sortRank(String fileName) {
    final lower = fileName.toLowerCase();
    final unitMatch = RegExp(r'unit[\s_-]*(\d+)').firstMatch(lower);
    if (unitMatch != null) {
      return int.tryParse(unitMatch.group(1)!) ?? 0;
    }
    if (lower.contains('mid')) return 60;
    if (lower.contains('pyq')) return 70;
    if (lower.contains('semester')) return 80;
    return 100;
  }
}
