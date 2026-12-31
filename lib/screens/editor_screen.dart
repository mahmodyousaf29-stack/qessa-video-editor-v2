import 'package:flutter/material.dart';
import '../state/editor_controller.dart';
import '../theme/app_theme.dart';
import '../widgets/ai_agent_panel.dart';
import '../widgets/export_dialog.dart';
import '../widgets/preview_canvas.dart';
import '../widgets/timeline_panel.dart';
import '../widgets/tools_drawer.dart';

class EditorScreen extends StatefulWidget {
  const EditorScreen({super.key, required this.controller});

  final EditorController controller;

  @override
  State<EditorScreen> createState() => _EditorScreenState();
}

class _EditorScreenState extends State<EditorScreen> {
  int _mobileBottomTab = 0; // 0 = AI Agent, 1 = Tools

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.controller,
      builder: (context, _) {
        final project = widget.controller.activeProject;
        if (project == null) {
          return const Scaffold(
            body: Center(child: Text('لم يتم تحديد مشروع')),
          );
        }

        return Scaffold(
          appBar: AppBar(
            titleSpacing: 8,
            title: Text(
              project.title,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
            ),
            actions: [
              IconButton(
                onPressed: widget.controller.isAnalyzingVideo
                    ? null
                    : () => widget.controller.importVideoFromDevice(),
                icon: const Icon(Icons.video_library_rounded),
                tooltip: 'استيراد فيديو من الجهاز',
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 10),
                child: FilledButton.icon(
                  onPressed: () {
                    widget.controller.pause();
                    showDialog(
                      context: context,
                      builder: (_) => ExportDialog(controller: widget.controller),
                    );
                  },
                  style: FilledButton.styleFrom(
                    backgroundColor: AppTheme.accentCyan,
                    foregroundColor: Colors.black,
                  ),
                  icon: const Icon(Icons.download_rounded, size: 18),
                  label: const Text('تصدير', style: TextStyle(fontWeight: FontWeight.bold)),
                ),
              ),
            ],
          ),
          body: LayoutBuilder(
            builder: (context, constraints) {
              if (constraints.maxWidth >= 900) {
                return _buildDesktopLayout();
              }
              return _buildMobileLayout();
            },
          ),
        );
      },
    );
  }

  Widget _buildDesktopLayout() {
    return Padding(
      padding: const EdgeInsets.all(10),
      child: Row(
        children: [
          // مكتبة الأدوات والمؤثرات
          SizedBox(
            width: 280,
            child: ToolsDrawer(controller: widget.controller),
          ),
          const SizedBox(width: 10),

          // المعاينة + التايم لاين
          Expanded(
            child: Column(
              children: [
                Expanded(
                  flex: 5,
                  child: PreviewCanvas(controller: widget.controller),
                ),
                const SizedBox(height: 10),
                Expanded(
                  flex: 4,
                  child: TimelinePanel(controller: widget.controller),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),

          // مساعد الذكاء الاصطناعي
          SizedBox(
            width: 310,
            child: AiAgentPanel(controller: widget.controller),
          ),
        ],
      ),
    );
  }

  Widget _buildMobileLayout() {
    return Padding(
      padding: const EdgeInsets.all(8),
      child: Column(
        children: [
          Expanded(
            flex: 4,
            child: PreviewCanvas(controller: widget.controller),
          ),
          const SizedBox(height: 8),
          Expanded(
            flex: 3,
            child: TimelinePanel(controller: widget.controller),
          ),
          const SizedBox(height: 8),
          // التبديل بين مساعد الذكاء الاصطناعي والأدوات
          Row(
            children: [
              Expanded(
                child: FilledButton.tonalIcon(
                  onPressed: () => setState(() => _mobileBottomTab = 0),
                  icon: const Icon(Icons.auto_awesome, size: 16),
                  label: const Text('مساعد AI'),
                  style: FilledButton.styleFrom(
                    backgroundColor: _mobileBottomTab == 0
                        ? AppTheme.primary.withValues(alpha: 0.35)
                        : AppTheme.card,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: FilledButton.tonalIcon(
                  onPressed: () => setState(() => _mobileBottomTab = 1),
                  icon: const Icon(Icons.tune_rounded, size: 16),
                  label: const Text('الأدوات والمؤثرات'),
                  style: FilledButton.styleFrom(
                    backgroundColor: _mobileBottomTab == 1
                        ? AppTheme.primary.withValues(alpha: 0.35)
                        : AppTheme.card,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Expanded(
            flex: 4,
            child: _mobileBottomTab == 0
                ? AiAgentPanel(controller: widget.controller)
                : ToolsDrawer(controller: widget.controller),
          ),
        ],
      ),
    );
  }
}
