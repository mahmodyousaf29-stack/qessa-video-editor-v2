import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/editor_models.dart';

class AiExecutionResult {
  const AiExecutionResult({
    required this.updatedProject,
    required this.replyText,
    required this.appliedActions,
  });

  final VideoProject updatedProject;
  final String replyText;
  final List<String> appliedActions;
}

/// محرك أوامر المونتاج:
/// - إذا تم إدخال مفتاح Gemini API: يستخدم الذكاء الاصطناعي الحقيقي لفهم أي أمر طبيعي
///   وتحويله إلى إجراءات JSON تُنفذ على التايم لاين وFFmpeg.
/// - وإلا: يعمل بالوضع المحلي السريع للأوامر الشائعة.
class AiCommandEngine {
  static Future<AiExecutionResult> executeSmartCommand({
    required VideoProject project,
    required String rawPrompt,
    String? geminiApiKey,
  }) async {
    if (geminiApiKey != null && geminiApiKey.trim().isNotEmpty) {
      try {
        final actionsJson = await _callGemini(
          apiKey: geminiApiKey.trim(),
          prompt: rawPrompt,
          project: project,
        );
        if (actionsJson != null) {
          return _applyStructuredActions(project, actionsJson);
        }
      } catch (e) {
        final fallback = executeCommand(project, rawPrompt);
        return AiExecutionResult(
          updatedProject: fallback.updatedProject,
          replyText: '${fallback.replyText}\n(تعذر الاتصال بـ Gemini، تم التنفيذ محلياً: $e)',
          appliedActions: fallback.appliedActions,
        );
      }
    }
    return executeCommand(project, rawPrompt);
  }

  static Future<Map<String, dynamic>?> _callGemini({
    required String apiKey,
    required String prompt,
    required VideoProject project,
  }) async {
    final uri = Uri.parse(
      'https://generativelanguage.googleapis.com/v1beta/models/gemini-2.5-flash:generateContent?key=$apiKey',
    );
    final systemInstruction = '''
أنت مساعد مونتاج فيديو في تطبيق "قصة". حوّل طلب المستخدم إلى JSON فقط بدون أي نص إضافي:
{
  "reply": "رد قصير بالعربية يوضح ما تم عمله",
  "remove_silence": true/false,
  "aspect_ratio": "9:16" | "16:9" | "1:1" | "4:5" | null,
  "filter": "سينمائي دافئ" | "أبيض وأسود كلاسيك" | "نيون سايبر" | null,
  "clean_audio": true/false,
  "speed": number | null,
  "add_motion": "زر اشتراك ومتابعة" | "عنوان رئيسي متحرك" | null,
  "add_music": true/false,
  "caption_text": string | null
}
مدة الفيديو الحالية: ${project.totalDurationSec.toStringAsFixed(1)} ثانية.
''';

    final response = await http.post(
      uri,
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'contents': [
          {
            'parts': [
              {'text': '$systemInstruction\nطلب المستخدم: $prompt'},
            ],
          },
        ],
        'generationConfig': {'responseMimeType': 'application/json'},
      }),
    );

    if (response.statusCode != 200) {
      throw Exception('HTTP ${response.statusCode}');
    }
    final decoded = jsonDecode(response.body) as Map<String, dynamic>;
    final candidates = decoded['candidates'] as List?;
    if (candidates == null || candidates.isEmpty) return null;
    final text = candidates.first['content']['parts'][0]['text'] as String;
    return jsonDecode(text) as Map<String, dynamic>;
  }

  static AiExecutionResult _applyStructuredActions(
    VideoProject project,
    Map<String, dynamic> data,
  ) {
    var clips = List<TimelineClip>.from(project.clips);
    var ratio = project.aspectRatio;
    final applied = <String>[];
    int idCounter = DateTime.now().millisecondsSinceEpoch;
    String nextId(String p) => '${p}_${++idCounter}';

    if (data['remove_silence'] == true) {
      final nonSilence = clips.where((c) => !c.isSilence).toList();
      final removed = clips.length - nonSilence.length;
      final videos = nonSilence.where((c) => c.trackType == TrackType.video).toList()
        ..sort((a, b) => a.startSec.compareTo(b.startSec));
      double cursor = 0.0;
      final compacted = <TimelineClip>[];
      for (final vc in videos) {
        compacted.add(vc.copyWith(startSec: cursor));
        cursor += vc.durationSec;
      }
      clips = [...compacted, ...nonSilence.where((c) => c.trackType != TrackType.video)];
      applied.add('حذف $removed فواصل صمت مكتشفة وضغط التايم لاين');
    }

    final ratioStr = data['aspect_ratio'] as String?;
    if (ratioStr != null) {
      for (final r in AspectRatioPreset.values) {
        if (r.label == ratioStr) {
          ratio = r;
          applied.add('تغيير المقاس إلى ${r.label}');
        }
      }
    }

    final filter = data['filter'] as String?;
    if (filter != null && filter.isNotEmpty) {
      clips = clips
          .map((c) => c.trackType == TrackType.video ? c.copyWith(filterName: filter) : c)
          .toList();
      applied.add('تطبيق فلتر "$filter"');
    }

    if (data['clean_audio'] == true) {
      clips = clips
          .map((c) => (c.trackType == TrackType.video || c.trackType == TrackType.audio)
              ? c.copyWith(voiceCleaned: true)
              : c)
          .toList();
      applied.add('تفعيل تنقية الصوت وعزل الضوضاء');
    }

    final speedVal = (data['speed'] as num?)?.toDouble();
    if (speedVal != null && speedVal >= 0.5 && speedVal <= 3.0) {
      clips = clips
          .map((c) => c.trackType == TrackType.video
              ? c.copyWith(
                  speed: speedVal,
                  durationSec: (c.durationSec / speedVal).clamp(0.4, 3600),
                )
              : c)
          .toList();
      applied.add('ضبط سرعة الفيديو على ${speedVal.toStringAsFixed(2)}x');
    }

    final motion = data['add_motion'] as String?;
    if (motion != null && motion.isNotEmpty) {
      clips.add(TimelineClip(
        id: nextId('mg'),
        title: motion,
        trackType: TrackType.motionGraphic,
        startSec: 1.0,
        durationSec: 3.0,
        motionTemplate: motion,
      ));
      applied.add('إضافة موشن جرافيك "$motion"');
    }

    final caption = data['caption_text'] as String?;
    if (caption != null && caption.isNotEmpty) {
      clips.add(TimelineClip(
        id: nextId('cap'),
        title: caption.length > 14 ? '${caption.substring(0, 14)}...' : caption,
        trackType: TrackType.caption,
        startSec: 0.5,
        durationSec: 3.5,
        captionText: caption,
      ));
      applied.add('إضافة كابشن: "$caption"');
    }

    if (data['add_music'] == true) {
      clips.add(TimelineClip(
        id: nextId('aud'),
        title: 'موسيقى خلفية',
        trackType: TrackType.audio,
        startSec: 0.0,
        durationSec: project.totalDurationSec,
        volume: 0.35,
      ));
      applied.add('إضافة مسار موسيقى خلفية');
    }

    final updated = project.copyWith(
      aspectRatio: ratio,
      clips: clips,
      updatedAt: DateTime.now(),
    );

    return AiExecutionResult(
      updatedProject: updated,
      replyText: (data['reply'] as String?) ?? 'تم تنفيذ التعديلات بالذكاء الاصطناعي ✨',
      appliedActions: applied,
    );
  }

  /// التنفيذ المحلي السريع (Fallback عند عدم وجود مفتاح API)
  static AiExecutionResult executeCommand(VideoProject project, String rawPrompt) {
    final prompt = rawPrompt.trim().toLowerCase();
    var clips = List<TimelineClip>.from(project.clips);
    var ratio = project.aspectRatio;
    final actions = <String>[];
    int idCounter = DateTime.now().millisecondsSinceEpoch;

    String nextId(String prefix) {
      idCounter++;
      return '${prefix}_$idCounter';
    }

    if (_matchesAny(prompt, ['سكت', 'صمت', 'فراغ', 'pause', 'silence'])) {
      final beforeCount = clips.length;
      final nonSilence = clips.where((c) => !c.isSilence).toList();
      if (nonSilence.length < beforeCount) {
        final videoClips = nonSilence.where((c) => c.trackType == TrackType.video).toList()
          ..sort((a, b) => a.startSec.compareTo(b.startSec));
        double cursor = 0.0;
        final compactedVideos = <TimelineClip>[];
        for (final vc in videoClips) {
          compactedVideos.add(vc.copyWith(startSec: cursor));
          cursor += vc.durationSec;
        }
        clips = [
          ...compactedVideos,
          ...nonSilence.where((c) => c.trackType != TrackType.video),
        ];
        actions.add('إزالة ${beforeCount - nonSilence.length} فواصل صمت وضغط التايم لاين');
      } else {
        actions.add('لم يتم العثور على فواصل صمت في التايم لاين');
      }
    }

    if (_matchesAny(prompt, ['كابشن', 'ترجم', 'نصوص', 'caption', 'subtitle'])) {
      clips.add(
        TimelineClip(
          id: nextId('cap'),
          title: 'كابشن تلقائي',
          trackType: TrackType.caption,
          startSec: 0.5,
          durationSec: 3.5,
          captionText: 'نص الكابشن — اضغط للتعديل',
          captionStyle: 'عصري جريء',
        ),
      );
      actions.add('إضافة طبقة كابشن على التايم لاين');
    }

    if (_matchesAny(prompt, ['نضف', 'نظف', 'صوت', 'ضوضاء', 'ستوديو', 'audio', 'clean'])) {
      clips = clips
          .map((c) => (c.trackType == TrackType.video || c.trackType == TrackType.audio)
              ? c.copyWith(voiceCleaned: true, volume: 1.15)
              : c)
          .toList();
      actions.add('تفعيل تحسين الصوت وعزل الضوضاء في FFmpeg');
    }

    if (_matchesAny(prompt, ['موسيق', 'مزيكا', 'music'])) {
      clips.add(
        TimelineClip(
          id: nextId('aud'),
          title: 'موسيقى حماسية للريلز',
          trackType: TrackType.audio,
          startSec: 0.0,
          durationSec: project.totalDurationSec,
          volume: 0.35,
        ),
      );
      actions.add('إضافة مسار موسيقى خلفية');
    }

    if (_matchesAny(prompt, ['موشن', 'اشتراك', 'متابعة', 'motion', 'subscribe'])) {
      clips.add(
        TimelineClip(
          id: nextId('mg'),
          title: 'زر اشتراك ومتابعة',
          trackType: TrackType.motionGraphic,
          startSec: 1.0,
          durationSec: 3.0,
          motionTemplate: 'زر اشتراك ومتابعة',
        ),
      );
      actions.add('إضافة موشن جرافيك "زر اشتراك ومتابعة"');
    }

    if (_matchesAny(prompt, ['ريلز', 'تيك توك', '9:16', 'shorts', 'reels'])) {
      ratio = AspectRatioPreset.vertical9x16;
      actions.add('تحويل مقاس التصدير إلى 9:16 (تيك توك / ريلز)');
    } else if (_matchesAny(prompt, ['يوتيوب', '16:9', 'youtube'])) {
      ratio = AspectRatioPreset.horizontal16x9;
      actions.add('تحويل مقاس التصدير إلى 16:9 (يوتيوب)');
    } else if (_matchesAny(prompt, ['مربع', '1:1'])) {
      ratio = AspectRatioPreset.square1x1;
      actions.add('تحويل مقاس التصدير إلى 1:1 (مربع)');
    }

    if (_matchesAny(prompt, ['سينما', 'فلتر', 'cinematic', 'filter'])) {
      clips = clips
          .map((c) => c.trackType == TrackType.video
              ? c.copyWith(filterName: 'سينمائي دافئ')
              : c)
          .toList();
      actions.add('تطبيق فلتر "سينمائي دافئ" في التصدير');
    }

    if (_matchesAny(prompt, ['سرع', 'أسرع', 'speed', 'fast'])) {
      clips = clips
          .map((c) => c.trackType == TrackType.video
              ? c.copyWith(
                  speed: 1.25,
                  durationSec: (c.durationSec / 1.25).clamp(0.4, 3600),
                )
              : c)
          .toList();
      actions.add('تسريع الفيديو إلى 1.25x');
    }

    if (actions.isEmpty) {
      return AiExecutionResult(
        updatedProject: project,
        replyText:
            'الوضع المحلي يعمل الآن بالأوامر السريعة (أو أضف مفتاح Gemini API من أيقونة الإعدادات بالأعلى للفهم الكامل).\nجرب: "شيل السكتات"، "نضف الصوت"، "حول لريلز 9:16"، "فلتر سينمائي".',
        appliedActions: const [],
      );
    }

    final updated = project.copyWith(
      aspectRatio: ratio,
      clips: clips,
      updatedAt: DateTime.now(),
    );

    return AiExecutionResult(
      updatedProject: updated,
      replyText: 'تم تنفيذ التعديلات على التايم لاين ✨',
      appliedActions: actions,
    );
  }

  static bool _matchesAny(String text, List<String> keywords) {
    for (final k in keywords) {
      if (text.contains(k)) return true;
    }
    return false;
  }
}
