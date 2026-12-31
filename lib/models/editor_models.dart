import 'package:flutter/material.dart';

enum AspectRatioPreset {
  vertical9x16('9:16', 'تيك توك / ريلز', 9 / 16),
  horizontal16x9('16:9', 'يوتيوب', 16 / 9),
  square1x1('1:1', 'إنستجرام مربع', 1.0),
  portrait4x5('4:5', 'بوست إنستجرام', 4 / 5);

  const AspectRatioPreset(this.label, this.description, this.ratio);
  final String label;
  final String description;
  final double ratio;
}

enum TrackType {
  video('فيديو', Color(0xFF3B82F6)),
  caption('كابشن', Color(0xFFF59E0B)),
  motionGraphic('موشن جرافيك', Color(0xFFEC4899)),
  audio('صوت وموسيقى', Color(0xFF10B981));

  const TrackType(this.label, this.color);
  final String label;
  final Color color;
}

class TimelineClip {
  const TimelineClip({
    required this.id,
    required this.title,
    required this.trackType,
    required this.startSec,
    required this.durationSec,
    this.sourceStartSec = 0.0,
    this.speed = 1.0,
    this.volume = 1.0,
    this.isMuted = false,
    this.filterName,
    this.transitionName,
    this.captionText,
    this.captionStyle = 'عصري جريء',
    this.motionTemplate,
    this.isSilence = false,
    this.voiceCleaned = false,
    this.chromaKeyEnabled = false,
    this.stabilized = false,
  });

  final String id;
  final String title;
  final TrackType trackType;
  final double startSec;
  final double durationSec;
  final double sourceStartSec;
  final double speed;
  final double volume;
  final bool isMuted;
  final String? filterName;
  final String? transitionName;
  final String? captionText;
  final String captionStyle;
  final String? motionTemplate;
  final bool isSilence;
  final bool voiceCleaned;
  final bool chromaKeyEnabled;
  final bool stabilized;

  double get endSec => startSec + durationSec;

  TimelineClip copyWith({
    String? id,
    String? title,
    TrackType? trackType,
    double? startSec,
    double? durationSec,
    double? sourceStartSec,
    double? speed,
    double? volume,
    bool? isMuted,
    String? filterName,
    String? transitionName,
    String? captionText,
    String? captionStyle,
    String? motionTemplate,
    bool? isSilence,
    bool? voiceCleaned,
    bool? chromaKeyEnabled,
    bool? stabilized,
  }) {
    return TimelineClip(
      id: id ?? this.id,
      title: title ?? this.title,
      trackType: trackType ?? this.trackType,
      startSec: startSec ?? this.startSec,
      durationSec: durationSec ?? this.durationSec,
      sourceStartSec: sourceStartSec ?? this.sourceStartSec,
      speed: speed ?? this.speed,
      volume: volume ?? this.volume,
      isMuted: isMuted ?? this.isMuted,
      filterName: filterName ?? this.filterName,
      transitionName: transitionName ?? this.transitionName,
      captionText: captionText ?? this.captionText,
      captionStyle: captionStyle ?? this.captionStyle,
      motionTemplate: motionTemplate ?? this.motionTemplate,
      isSilence: isSilence ?? this.isSilence,
      voiceCleaned: voiceCleaned ?? this.voiceCleaned,
      chromaKeyEnabled: chromaKeyEnabled ?? this.chromaKeyEnabled,
      stabilized: stabilized ?? this.stabilized,
    );
  }
}

class ChatMessage {
  const ChatMessage({
    required this.id,
    required this.isUser,
    required this.text,
    required this.timestamp,
    this.appliedActions = const [],
  });

  final String id;
  final bool isUser;
  final String text;
  final DateTime timestamp;
  final List<String> appliedActions;
}

class VideoProject {
  const VideoProject({
    required this.id,
    required this.title,
    required this.aspectRatio,
    required this.clips,
    required this.updatedAt,
    this.sourceFilePath,
  });

  final String id;
  final String title;
  final AspectRatioPreset aspectRatio;
  final List<TimelineClip> clips;
  final DateTime updatedAt;
  final String? sourceFilePath;

  double get totalDurationSec {
    if (clips.isEmpty) return 15.0;
    double maxEnd = 0;
    for (final clip in clips) {
      if (clip.endSec > maxEnd) maxEnd = clip.endSec;
    }
    return maxEnd < 5.0 ? 5.0 : maxEnd;
  }

  VideoProject copyWith({
    String? id,
    String? title,
    AspectRatioPreset? aspectRatio,
    List<TimelineClip>? clips,
    DateTime? updatedAt,
    String? sourceFilePath,
  }) {
    return VideoProject(
      id: id ?? this.id,
      title: title ?? this.title,
      aspectRatio: aspectRatio ?? this.aspectRatio,
      clips: clips ?? this.clips,
      updatedAt: updatedAt ?? this.updatedAt,
      sourceFilePath: sourceFilePath ?? this.sourceFilePath,
    );
  }
}

class AssetCatalogItem {
  const AssetCatalogItem({
    required this.name,
    required this.category,
    required this.icon,
    this.previewColor = const Color(0xFF7C5CFF),
  });

  final String name;
  final String category;
  final IconData icon;
  final Color previewColor;
}

class EditFastCatalog {
  static const List<AssetCatalogItem> videoEffects = [
    AssetCatalogItem(name: 'سينمائي دافئ', category: 'أفلام', icon: Icons.movie_filter, previewColor: Color(0xFFF59E0B)),
    AssetCatalogItem(name: 'نيون سايبر', category: 'ألوان', icon: Icons.auto_awesome, previewColor: Color(0xFF00D2FF)),
    AssetCatalogItem(name: 'خطوط خلف الشخص', category: 'ذكاء اصطناعي', icon: Icons.bolt, previewColor: Color(0xFFEC4899)),
    AssetCatalogItem(name: 'ضبابية الخلفية', category: 'بورتريه', icon: Icons.blur_on, previewColor: Color(0xFF7C5CFF)),
    AssetCatalogItem(name: 'أبيض وأسود كلاسيك', category: 'كلاسيك', icon: Icons.contrast, previewColor: Color(0xFF9CA3AF)),
    AssetCatalogItem(name: 'توهج ريلز', category: 'سوشيال', icon: Icons.wb_sunny, previewColor: Color(0xFFF97316)),
  ];

  static const List<AssetCatalogItem> transitions = [
    AssetCatalogItem(name: 'زوم سريع (Zoom)', category: 'ريلز', icon: Icons.zoom_in, previewColor: Color(0xFF3B82F6)),
    AssetCatalogItem(name: 'لف الكاميرا (Spin)', category: 'ريلز', icon: Icons.rotate_right, previewColor: Color(0xFF7C5CFF)),
    AssetCatalogItem(name: 'سحب خاطف (Whip)', category: 'حركة', icon: Icons.swipe, previewColor: Color(0xFF00D2FF)),
    AssetCatalogItem(name: 'جليتش (Glitch)', category: 'رقمي', icon: Icons.broken_image, previewColor: Color(0xFFEC4899)),
    AssetCatalogItem(name: 'تلاشي ناعم (Fade)', category: 'ناعم', icon: Icons.gradient, previewColor: Color(0xFF10B981)),
  ];

  static const List<AssetCatalogItem> captionStyles = [
    AssetCatalogItem(name: 'عصري جريء', category: 'تيك توك', icon: Icons.subtitles, previewColor: Color(0xFFF59E0B)),
    AssetCatalogItem(name: 'كلمة بكلمة (Karaoke)', category: 'ريلز', icon: Icons.text_fields, previewColor: Color(0xFF00D2FF)),
    AssetCatalogItem(name: 'صندوق أصفر', category: 'يوتيوب', icon: Icons.format_quote, previewColor: Color(0xFFEAB308)),
    AssetCatalogItem(name: 'نيون متوهج', category: 'موشن', icon: Icons.title, previewColor: Color(0xFFEC4899)),
  ];

  static const List<AssetCatalogItem> motionGraphics = [
    AssetCatalogItem(name: 'زر اشتراك ومتابعة', category: 'تفاعل', icon: Icons.notifications_active, previewColor: Color(0xFFEF4444)),
    AssetCatalogItem(name: 'عنوان رئيسي متحرك', category: 'عناوين', icon: Icons.view_headline, previewColor: Color(0xFF7C5CFF)),
    AssetCatalogItem(name: 'فقاعة شات', category: 'سوشيال', icon: Icons.chat_bubble, previewColor: Color(0xFF10B981)),
    AssetCatalogItem(name: 'عداد أرقام وإحصائيات', category: 'بيانات', icon: Icons.trending_up, previewColor: Color(0xFF00D2FF)),
    AssetCatalogItem(name: 'بطاقة اسم المتحدث', category: 'تعريف', icon: Icons.badge, previewColor: Color(0xFFF59E0B)),
  ];

  static const List<AssetCatalogItem> soundAssets = [
    AssetCatalogItem(name: 'موسيقى حماسية للريلز', category: 'موسيقى', icon: Icons.music_note, previewColor: Color(0xFF10B981)),
    AssetCatalogItem(name: 'موسيقى هادئة للشرح', category: 'موسيقى', icon: Icons.headphones, previewColor: Color(0xFF3B82F6)),
    AssetCatalogItem(name: 'صوت انتقال (Whoosh)', category: 'مؤثر صوتي', icon: Icons.air, previewColor: Color(0xFF00D2FF)),
    AssetCatalogItem(name: 'صوت تنبيه (Pop)', category: 'مؤثر صوتي', icon: Icons.bubble_chart, previewColor: Color(0xFFF59E0B)),
    AssetCatalogItem(name: 'تصفيق وتشجيع', category: 'مؤثر صوتي', icon: Icons.celebration, previewColor: Color(0xFFEC4899)),
  ];
}
