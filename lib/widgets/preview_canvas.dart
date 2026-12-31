import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';
import '../models/editor_models.dart';
import '../state/editor_controller.dart';
import '../theme/app_theme.dart';

class PreviewCanvas extends StatelessWidget {
  const PreviewCanvas({super.key, required this.controller});

  final EditorController controller;

  @override
  Widget build(BuildContext context) {
    final project = controller.activeProject;
    if (project == null) return const SizedBox.shrink();

    final t = controller.currentTimeSec;
    TimelineClip? activeVideo;
    TimelineClip? activeCaption;
    TimelineClip? activeMotion;

    for (final clip in project.clips) {
      if (t >= clip.startSec && t <= clip.endSec) {
        if (clip.trackType == TrackType.video) activeVideo ??= clip;
        if (clip.trackType == TrackType.caption) activeCaption ??= clip;
        if (clip.trackType == TrackType.motionGraphic) activeMotion ??= clip;
      }
    }

    final videoCtrl = controller.videoController;
    final hasRealVideo = videoCtrl != null && videoCtrl.value.isInitialized;

    return Column(
      children: [
        Expanded(
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppTheme.bgDark,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Center(
              child: AspectRatio(
                aspectRatio: project.aspectRatio.ratio,
                child: Container(
                  decoration: BoxDecoration(
                    gradient: _backgroundForFilter(activeVideo?.filterName),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppTheme.border, width: 1.5),
                    boxShadow: [
                      BoxShadow(
                        color: AppTheme.primary.withValues(alpha: 0.15),
                        blurRadius: 24,
                        spreadRadius: 2,
                      ),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(11),
                    child: Stack(
                      children: [
                        // الفيديو الحقيقي أو المعاينة التجريبية
                        if (hasRealVideo)
                          Positioned.fill(
                            child: FittedBox(
                              fit: BoxFit.cover,
                              child: SizedBox(
                                width: videoCtrl.value.size.width,
                                height: videoCtrl.value.size.height,
                                child: VideoPlayer(videoCtrl),
                              ),
                            ),
                          )
                        else
                          Center(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Padding(
                              padding: const EdgeInsets.all(8.0),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    activeVideo?.isSilence == true
                                        ? Icons.volume_off_rounded
                                        : Icons.videocam_rounded,
                                    size: 44,
                                    color: Colors.white.withValues(alpha: 0.85),
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    activeVideo?.title ?? 'لا يوجد مقطع عند هذا التوقيت',
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w600,
                                      fontSize: 13,
                                    ),
                                  ),
                                  if (activeVideo?.filterName != null) ...[
                                    const SizedBox(height: 6),
                                    _BadgeChip(
                                      label: 'فلتر: ${activeVideo!.filterName}',
                                      color: AppTheme.accentCyan,
                                    ),
                                  ],
                                  if (activeVideo?.voiceCleaned == true) ...[
                                    const SizedBox(height: 4),
                                    const _BadgeChip(
                                      label: 'صوت ستوديو ✨',
                                      color: AppTheme.accentGreen,
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ),
                        ),

                        // شارة المقاس
                        Positioned(
                          top: 8,
                          right: 8,
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: Colors.black.withValues(alpha: 0.55),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              project.aspectRatio.label,
                              style: const TextStyle(fontSize: 11, color: Colors.white70),
                            ),
                          ),
                        ),

                        // الموشن جرافيك النشط
                        if (activeMotion != null)
                          Positioned(
                            top: 38,
                            left: 12,
                            right: 12,
                            child: Center(
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                decoration: BoxDecoration(
                                  gradient: const LinearGradient(
                                    colors: [AppTheme.primary, AppTheme.accentPink],
                                  ),
                                  borderRadius: BorderRadius.circular(20),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withValues(alpha: 0.4),
                                      blurRadius: 8,
                                    ),
                                  ],
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(Icons.notifications_active, size: 14, color: Colors.white),
                                    const SizedBox(width: 6),
                                    Flexible(
                                      child: Text(
                                        activeMotion.motionTemplate ?? activeMotion.title,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 11,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),

                        // الكابشن النشط
                        if (activeCaption != null)
                          Positioned(
                            bottom: 18,
                            left: 10,
                            right: 10,
                            child: Center(
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                decoration: BoxDecoration(
                                  color: Colors.black.withValues(alpha: 0.78),
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(
                                    color: AppTheme.accentAmber.withValues(alpha: 0.8),
                                    width: 1.2,
                                  ),
                                ),
                                child: Text(
                                  activeCaption.captionText ?? activeCaption.title,
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 13,
                                  ),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        // شريط التحكم بالتشغيل
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: AppTheme.surface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppTheme.border),
          ),
          child: Row(
            children: [
              IconButton(
                onPressed: () => controller.seek(0),
                icon: const Icon(Icons.skip_next_rounded, size: 20),
                tooltip: 'البداية',
                visualDensity: VisualDensity.compact,
              ),
              IconButton.filled(
                onPressed: controller.togglePlay,
                style: IconButton.styleFrom(backgroundColor: AppTheme.primary),
                icon: Icon(
                  controller.isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
                  color: Colors.white,
                ),
                tooltip: controller.isPlaying ? 'إيقاف مؤقت' : 'تشغيل',
              ),
              const SizedBox(width: 10),
              Text(
                '${_formatSec(t)} / ${_formatSec(project.totalDurationSec)}',
                style: const TextStyle(
                  fontFeatures: [FontFeature.tabularFigures()],
                  fontSize: 12,
                  color: AppTheme.textSecondary,
                ),
              ),
              const Spacer(),
              // اختيار المقاس السريع
              DropdownButtonHideUnderline(
                child: DropdownButton<AspectRatioPreset>(
                  value: project.aspectRatio,
                  dropdownColor: AppTheme.card,
                  isDense: true,
                  style: const TextStyle(fontSize: 12, color: AppTheme.textPrimary),
                  items: AspectRatioPreset.values
                      .map((r) => DropdownMenuItem(
                            value: r,
                            child: Text('${r.label} (${r.description})'),
                          ))
                      .toList(),
                  onChanged: (val) {
                    if (val != null) controller.setAspectRatio(val);
                  },
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  LinearGradient _backgroundForFilter(String? filterName) {
    if (filterName == 'سينمائي دافئ') {
      return const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFF451A03), Color(0xFF1E293B)],
      );
    }
    if (filterName == 'نيون سايبر') {
      return const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFF311042), Color(0xFF0E4A67)],
      );
    }
    if (filterName == 'أبيض وأسود كلاسيك') {
      return const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFF374151), Color(0xFF111827)],
      );
    }
    return const LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [Color(0xFF1E1B4B), Color(0xFF0F172A)],
    );
  }

  String _formatSec(double sec) {
    final total = sec.floor();
    final mins = (total ~/ 60).toString().padLeft(2, '0');
    final secs = (total % 60).toString().padLeft(2, '0');
    final tenths = ((sec - total) * 10).floor();
    return '$mins:$secs.$tenths';
  }
}

class _BadgeChip extends StatelessWidget {
  const _BadgeChip({required this.label, required this.color});
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.6)),
      ),
      child: Text(
        label,
        style: TextStyle(fontSize: 10, color: color, fontWeight: FontWeight.w600),
      ),
    );
  }
}
