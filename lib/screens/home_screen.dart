import 'package:flutter/material.dart';
import '../models/editor_models.dart';
import '../state/editor_controller.dart';
import '../theme/app_theme.dart';
import 'editor_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key, required this.controller});

  final EditorController controller;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        final isDesktop = MediaQuery.of(context).size.width >= 800;

        return Scaffold(
          appBar: AppBar(
            title: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(7),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [AppTheme.primary, AppTheme.accentCyan],
                    ),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.movie_creation_rounded, size: 20, color: Colors.white),
                ),
                const SizedBox(width: 10),
                const Text(
                  'قصة',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
                ),
                const SizedBox(width: 10),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: AppTheme.accentGreen.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Text(
                    'مجاني 100%',
                    style: TextStyle(
                      fontSize: 11,
                      color: AppTheme.accentGreen,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            actions: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: FilledButton.icon(
                  onPressed: () => _showNewProjectDialog(context),
                  icon: const Icon(Icons.add_rounded, size: 18),
                  label: const Text('مشروع جديد'),
                ),
              ),
            ],
          ),
          body: ListView(
            padding: EdgeInsets.symmetric(
              horizontal: isDesktop ? 32 : 16,
              vertical: 20,
            ),
            children: [
              // بانر الترحيب
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      AppTheme.primary.withValues(alpha: 0.28),
                      AppTheme.accentCyan.withValues(alpha: 0.14),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: AppTheme.primary.withValues(alpha: 0.45)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'مونتاج بالذكاء الاصطناعي في جيبك وعلى سطح المكتب',
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'اختر الفيديو، اكتب التعديل اللي في بالك بكلمات بسيطة، واستلم التايم لاين جاهز — بدون علامة مائية، بدون كريديت، وبدون اتصال بمواقع.',
                      style: TextStyle(fontSize: 13, color: AppTheme.textSecondary, height: 1.5),
                    ),
                    const SizedBox(height: 14),
                    Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      children: [
                        FilledButton.icon(
                          onPressed: controller.isAnalyzingVideo
                              ? null
                              : () async {
                                  final proj = await controller.importVideoFromDevice();
                                  if (proj != null && context.mounted) {
                                    Navigator.of(context).push(
                                      MaterialPageRoute(
                                        builder: (_) => EditorScreen(controller: controller),
                                      ),
                                    );
                                  }
                                },
                          icon: controller.isAnalyzingVideo
                              ? const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(strokeWidth: 2),
                                )
                              : const Icon(Icons.video_library_rounded),
                          label: Text(
                            controller.isAnalyzingVideo
                                ? 'جاري تحليل الفيديو بـ FFmpeg...'
                                : 'استيراد فيديو من جهازك',
                          ),
                        ),
                        OutlinedButton.icon(
                          onPressed: () {
                            if (controller.projects.isNotEmpty) {
                              _openEditor(context, controller.projects.first);
                            }
                          },
                          icon: const Icon(Icons.play_circle_outline_rounded),
                          label: const Text('جرّب المشروع التجريبي'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              // قوالب سريعة
              const Text(
                'ابدأ بقالب سريع',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  _QuickTemplateCard(
                    title: 'ريلز / تيك توك (9:16)',
                    subtitle: 'كابشن تلقائي + إزالة سكتات',
                    icon: Icons.smartphone_rounded,
                    color: AppTheme.accentPink,
                    onTap: () => _createAndOpen(
                      context,
                      'مشروع ريلز جديد',
                      AspectRatioPreset.vertical9x16,
                    ),
                  ),
                  _QuickTemplateCard(
                    title: 'فيديو يوتيوب (16:9)',
                    subtitle: 'ألوان سينمائية + صوت ستوديو',
                    icon: Icons.desktop_windows_rounded,
                    color: AppTheme.accentCyan,
                    onTap: () => _createAndOpen(
                      context,
                      'فيديو يوتيوب جديد',
                      AspectRatioPreset.horizontal16x9,
                    ),
                  ),
                  _QuickTemplateCard(
                    title: 'بوست إنستجرام (1:1)',
                    subtitle: 'موشن جرافيك + موسيقى',
                    icon: Icons.crop_square_rounded,
                    color: AppTheme.accentAmber,
                    onTap: () => _createAndOpen(
                      context,
                      'بوست مربع جديد',
                      AspectRatioPreset.square1x1,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 28),

              // المشاريع الأخيرة
              const Text(
                'مشاريعك الأخيرة',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 10),
              if (controller.projects.isEmpty)
                const Card(
                  child: Padding(
                    padding: EdgeInsets.all(24),
                    child: Center(
                      child: Text(
                        'لا توجد مشاريع بعد — اضغط "مشروع جديد" للبدء!',
                        style: TextStyle(color: AppTheme.textSecondary),
                      ),
                    ),
                  ),
                )
              else
                ...controller.projects.map(
                  (proj) => Card(
                    margin: const EdgeInsets.only(bottom: 10),
                    child: ListTile(
                      leading: Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: AppTheme.primary.withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(Icons.movie_rounded, color: AppTheme.primaryLight),
                      ),
                      title: Text(
                        proj.title,
                        style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                      ),
                      subtitle: Text(
                        '${proj.aspectRatio.label} • ${proj.clips.length} عناصر • ${proj.totalDurationSec.toStringAsFixed(1)} ثانية',
                        style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary),
                      ),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            icon: const Icon(Icons.delete_outline, color: AppTheme.textMuted),
                            onPressed: () => controller.deleteProject(proj.id),
                            tooltip: 'حذف المشروع',
                          ),
                          const Icon(Icons.arrow_forward_ios_rounded, size: 16),
                        ],
                      ),
                      onTap: () => _openEditor(context, proj),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  void _createAndOpen(
    BuildContext context,
    String title,
    AspectRatioPreset ratio,
  ) {
    final proj = controller.createNewProject(title: title, aspectRatio: ratio);
    _openEditor(context, proj);
  }

  void _openEditor(BuildContext context, VideoProject project) {
    controller.openProject(project);
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => EditorScreen(controller: controller),
      ),
    );
  }

  void _showNewProjectDialog(BuildContext context) {
    final titleCtrl = TextEditingController(text: 'مشروعي الجديد');
    AspectRatioPreset selectedRatio = AspectRatioPreset.vertical9x16;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          backgroundColor: AppTheme.surface,
          title: const Text('إنشاء مشروع جديد'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: titleCtrl,
                decoration: const InputDecoration(labelText: 'اسم المشروع'),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<AspectRatioPreset>(
                initialValue: selectedRatio,
                decoration: const InputDecoration(labelText: 'مقاس الفيديو'),
                items: AspectRatioPreset.values
                    .map((r) => DropdownMenuItem(
                          value: r,
                          child: Text('${r.label} - ${r.description}'),
                        ))
                    .toList(),
                onChanged: (v) {
                  if (v != null) setState(() => selectedRatio = v);
                },
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('إلغاء'),
            ),
            FilledButton(
              onPressed: () {
                final name = titleCtrl.text.trim().isEmpty
                    ? 'مشروع جديد'
                    : titleCtrl.text.trim();
                Navigator.of(ctx).pop();
                _createAndOpen(context, name, selectedRatio);
              },
              child: const Text('إنشاء وفتح المحرر'),
            ),
          ],
        ),
      ),
    );
  }
}

class _QuickTemplateCard extends StatelessWidget {
  const _QuickTemplateCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        width: 220,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppTheme.card,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppTheme.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: color, size: 26),
            const SizedBox(height: 10),
            Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
            const SizedBox(height: 4),
            Text(subtitle, style: const TextStyle(fontSize: 11.5, color: AppTheme.textSecondary)),
          ],
        ),
      ),
    );
  }
}
