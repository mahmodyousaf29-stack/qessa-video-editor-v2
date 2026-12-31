import 'package:flutter/material.dart';
import '../state/editor_controller.dart';
import '../theme/app_theme.dart';

class AiAgentPanel extends StatefulWidget {
  const AiAgentPanel({super.key, required this.controller});

  final EditorController controller;

  @override
  State<AiAgentPanel> createState() => _AiAgentPanelState();
}

class _AiAgentPanelState extends State<AiAgentPanel> {
  final TextEditingController _inputCtrl = TextEditingController();
  final ScrollController _scrollCtrl = ScrollController();

  static const List<String> _quickPrompts = [
    'شيل السكتات',
    'ضيف كابشن تلقائي',
    'نضف الصوت',
    'حول لريلز 9:16',
    'فلتر سينمائي',
    'ضيف موشن اشتراك',
    'حط موسيقى خلفية',
    'ظبط الفيديو تلقائي',
  ];

  @override
  void dispose() {
    _inputCtrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  void _showApiKeyDialog() {
    final keyCtrl = TextEditingController(text: widget.controller.geminiApiKey);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.surface,
        title: const Text('مفتاح Gemini API (اختياري)', style: TextStyle(fontSize: 15)),
        content: TextField(
          controller: keyCtrl,
          obscureText: true,
          decoration: const InputDecoration(
            hintText: 'AIza...',
            helperText: 'لتحليل الأوامر المعقدة بالذكاء الاصطناعي الحقيقي (يُحفظ في الذاكرة فقط).',
            helperMaxLines: 2,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('إلغاء'),
          ),
          FilledButton(
            onPressed: () {
              widget.controller.setGeminiApiKey(keyCtrl.text);
              Navigator.of(ctx).pop();
            },
            child: const Text('حفظ'),
          ),
        ],
      ),
    );
  }

  void _send([String? preset]) {
    final text = (preset ?? _inputCtrl.text).trim();
    if (text.isEmpty) return;
    widget.controller.sendAiCommand(text);
    if (preset == null) _inputCtrl.clear();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollCtrl.hasClients) {
        _scrollCtrl.animateTo(
          _scrollCtrl.position.maxScrollExtent,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final messages = widget.controller.chatMessages;

    return Container(
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.border),
      ),
      child: Column(
        children: [
          // الهيدر
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: const BoxDecoration(
              border: Border(bottom: BorderSide(color: AppTheme.border)),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [AppTheme.primary, AppTheme.accentCyan],
                    ),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(Icons.auto_awesome, size: 16, color: Colors.white),
                ),
                const SizedBox(width: 10),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'مساعد قصة الذكي',
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                      ),
                      Text(
                        'اكتب طلبك بالعربي وينفذه فوراً على التايم لاين',
                        style: TextStyle(fontSize: 11, color: AppTheme.textSecondary),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: Icon(
                    Icons.key_rounded,
                    size: 18,
                    color: widget.controller.geminiApiKey.isNotEmpty
                        ? AppTheme.accentGreen
                        : AppTheme.textSecondary,
                  ),
                  tooltip: 'إعداد مفتاح Gemini API',
                  onPressed: _showApiKeyDialog,
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: AppTheme.accentGreen.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    widget.controller.geminiApiKey.isNotEmpty ? 'Gemini AI' : 'وضع محلي',
                    style: const TextStyle(
                      fontSize: 10,
                      color: AppTheme.accentGreen,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
          ),

          if (widget.controller.isAiThinking)
            const LinearProgressIndicator(minHeight: 2),

          // قائمة الرسائل
          Expanded(
            child: ListView.builder(
              controller: _scrollCtrl,
              padding: const EdgeInsets.all(12),
              itemCount: messages.length,
              itemBuilder: (context, index) {
                final msg = messages[index];
                return Align(
                  alignment: msg.isUser ? Alignment.centerLeft : Alignment.centerRight,
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.all(10),
                    constraints: const BoxConstraints(maxWidth: 320),
                    decoration: BoxDecoration(
                      color: msg.isUser
                          ? AppTheme.primary.withValues(alpha: 0.25)
                          : AppTheme.card,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: msg.isUser ? AppTheme.primary : AppTheme.border,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          msg.text,
                          style: const TextStyle(fontSize: 12.5, height: 1.4),
                        ),
                        if (msg.appliedActions.isNotEmpty) ...[
                          const SizedBox(height: 8),
                          ...msg.appliedActions.map(
                            (act) => Padding(
                              padding: const EdgeInsets.only(top: 4),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Icon(
                                    Icons.check_circle_rounded,
                                    size: 14,
                                    color: AppTheme.accentGreen,
                                  ),
                                  const SizedBox(width: 6),
                                  Expanded(
                                    child: Text(
                                      act,
                                      style: const TextStyle(
                                        fontSize: 11,
                                        color: AppTheme.accentGreen,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                );
              },
            ),
          ),

          // أزرار سريعة
          SizedBox(
            height: 32,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 10),
              itemCount: _quickPrompts.length,
              separatorBuilder: (_, _) => const SizedBox(width: 6),
              itemBuilder: (context, index) {
                return ActionChip(
                  label: Text(_quickPrompts[index], style: const TextStyle(fontSize: 11)),
                  backgroundColor: AppTheme.card,
                  side: const BorderSide(color: AppTheme.border),
                  visualDensity: VisualDensity.compact,
                  onPressed: () => _send(_quickPrompts[index]),
                );
              },
            ),
          ),
          const SizedBox(height: 4),

          // حقل الإدخال
          Padding(
            padding: const EdgeInsets.fromLTRB(10, 0, 10, 6),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _inputCtrl,
                    textInputAction: TextInputAction.send,
                    onSubmitted: (_) => _send(),
                    style: const TextStyle(fontSize: 13),
                    decoration: const InputDecoration(
                      hintText: 'اكتب أمر المونتاج هنا... (مثال: شيل السكتات)',
                      contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filled(
                  onPressed: () => _send(),
                  style: IconButton.styleFrom(backgroundColor: AppTheme.primary),
                  icon: const Icon(Icons.send_rounded, color: Colors.white, size: 18),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
