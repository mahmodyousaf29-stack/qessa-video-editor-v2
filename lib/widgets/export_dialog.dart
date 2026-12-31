import 'package:flutter/material.dart';
import '../state/editor_controller.dart';
import '../theme/app_theme.dart';

class ExportDialog extends StatefulWidget {
  const ExportDialog({super.key, required this.controller});

  final EditorController controller;

  @override
  State<ExportDialog> createState() => _ExportDialogState();
}

class _ExportDialogState extends State<ExportDialog> {
  String _resolution = '1080p (Full HD)';
  int _fps = 30;
  bool _finished = false;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.controller,
      builder: (context, _) {
        final isExporting = widget.controller.isExporting;
        final progress = widget.controller.exportProgress;
        final outPath = widget.controller.lastExportPath;
        final err = widget.controller.lastExportError;

        return AlertDialog(
          backgroundColor: AppTheme.surface,
          title: const Row(
            children: [
              Icon(Icons.download_done_rounded, color: AppTheme.accentCyan),
              SizedBox(width: 8),
              Text('تصدير MP4 حقيقي بـ FFmpeg', style: TextStyle(fontSize: 15.5)),
            ],
          ),
          content: SizedBox(
            width: 360,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppTheme.accentGreen.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: AppTheme.accentGreen.withValues(alpha: 0.4)),
                  ),
                  child: const Row(
                    children: [
                      Icon(Icons.verified_rounded, color: AppTheme.accentGreen, size: 18),
                      SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'تصدير مجاني 100% بدون علامة مائية — المعالجة تتم فعلياً على جهازك عبر FFmpeg.',
                          style: TextStyle(fontSize: 11.5, color: AppTheme.accentGreen),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                DropdownButtonFormField<String>(
                  value: _resolution,
                  decoration: const InputDecoration(labelText: 'الدقة'),
                  items: const [
                    DropdownMenuItem(value: '720p (HD)', child: Text('720p (HD)')),
                    DropdownMenuItem(value: '1080p (Full HD)', child: Text('1080p (Full HD)')),
                    DropdownMenuItem(value: '4K (Ultra HD)', child: Text('4K (Ultra HD)')),
                  ],
                  onChanged: isExporting ? null : (v) => setState(() => _resolution = v!),
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<int>(
                  value: _fps,
                  decoration: const InputDecoration(labelText: 'معدل الإطارات'),
                  items: const [
                    DropdownMenuItem(value: 30, child: Text('30 FPS')),
                    DropdownMenuItem(value: 60, child: Text('60 FPS')),
                  ],
                  onChanged: isExporting ? null : (v) => setState(() => _fps = v!),
                ),
                if (isExporting || _finished) ...[
                  const SizedBox(height: 16),
                  LinearProgressIndicator(
                    value: progress,
                    borderRadius: BorderRadius.circular(8),
                    minHeight: 8,
                  ),
                  const SizedBox(height: 8),
                  if (isExporting)
                    Text(
                      'جاري المعالجة عبر FFmpeg... ${(progress * 100).round()}%',
                      style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary),
                    )
                  else if (outPath != null)
                    SelectableText(
                      'تم حفظ الفيديو بنجاح في:\n$outPath',
                      style: const TextStyle(fontSize: 12, color: AppTheme.accentGreen),
                    )
                  else if (err != null)
                    Text(
                      err,
                      style: const TextStyle(fontSize: 12, color: AppTheme.danger),
                    ),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: isExporting ? null : () => Navigator.of(context).pop(),
              child: Text(_finished ? 'إغلاق' : 'إلغاء'),
            ),
            if (!_finished || err != null)
              FilledButton.icon(
                onPressed: isExporting
                    ? null
                    : () async {
                        setState(() => _finished = false);
                        await widget.controller.startLocalExport(
                          resolution: _resolution,
                          fps: _fps,
                          format: 'MP4',
                        );
                        if (mounted) setState(() => _finished = true);
                      },
                icon: const Icon(Icons.rocket_launch_rounded, size: 16),
                label: const Text('بدء التصدير'),
              ),
          ],
        );
      },
    );
  }
}
