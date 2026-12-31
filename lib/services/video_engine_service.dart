import 'dart:async';
import 'dart:io';
import 'package:ffmpeg_kit_flutter_new/ffmpeg_kit.dart';
import 'package:ffmpeg_kit_flutter_new/ffprobe_kit.dart';
import 'package:ffmpeg_kit_flutter_new/return_code.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import '../models/editor_models.dart';

class SilenceRange {
  const SilenceRange({required this.startSec, required this.endSec});
  final double startSec;
  final double endSec;
}

class VideoProbeResult {
  const VideoProbeResult({
    required this.durationSec,
    required this.silenceRanges,
  });
  final double durationSec;
  final List<SilenceRange> silenceRanges;
}

class VideoExportResult {
  const VideoExportResult({
    required this.success,
    this.outputPath,
    this.errorMessage,
  });
  final bool success;
  final String? outputPath;
  final String? errorMessage;
}

class VideoEngineService {
  static bool get _isMobile => !kIsWeb && (Platform.isAndroid || Platform.isIOS);

  /// اختيار ملف فيديو حقيقي من الجهاز
  static Future<String?> pickVideoFile() async {
    final result = await FilePicker.pickFiles(
      type: FileType.video,
    );
    if (result.isEmpty) return null;
    return result.first.path;
  }

  /// فحص مدة الفيديو الحقيقية واكتشاف فترات الصمت من الصوت عبر FFmpeg
  static Future<VideoProbeResult> analyzeVideo(String filePath) async {
    double durationSec = 10.0;
    final silences = <SilenceRange>[];

    try {
      if (_isMobile) {
        final infoSession = await FFprobeKit.getMediaInformation(filePath);
        final info = infoSession.getMediaInformation();
        final durStr = info?.getDuration();
        if (durStr != null) {
          durationSec = double.tryParse(durStr) ?? 10.0;
        }

        // كشف السكتات الحقيقي من مسار الصوت
        final session = await FFmpegKit.execute(
          '-i "$filePath" -af silencedetect=noise=-30dB:d=0.6 -f null -',
        );
        final logs = await session.getAllLogsAsString() ?? '';
        _parseSilenceLogs(logs, silences, durationSec);
      } else {
        // سطح المكتب (Linux/Windows/macOS) باستخدام ffmpeg/ffprobe المثبت على النظام
        final probe = await Process.run('ffprobe', [
          '-v',
          'error',
          '-show_entries',
          'format=duration',
          '-of',
          'default=noprint_wrappers=1:nokey=1',
          filePath,
        ]);
        if (probe.exitCode == 0) {
          durationSec = double.tryParse(probe.stdout.toString().trim()) ?? 10.0;
        }
        final proc = await Process.run('ffmpeg', [
          '-i',
          filePath,
          '-af',
          'silencedetect=noise=-30dB:d=0.6',
          '-f',
          'null',
          '-',
        ]);
        _parseSilenceLogs(proc.stderr.toString(), silences, durationSec);
      }
    } catch (_) {
      // في حالة عدم توفر ffprobe/ffmpeg على نظام سطح المكتب
    }

    return VideoProbeResult(
      durationSec: durationSec.clamp(1.0, 36000.0),
      silenceRanges: silences,
    );
  }

  static void _parseSilenceLogs(
    String logs,
    List<SilenceRange> out,
    double totalDuration,
  ) {
    final startRegex = RegExp(r'silence_start:\s*([0-9.]+)');
    final endRegex = RegExp(r'silence_end:\s*([0-9.]+)');

    final starts = startRegex
        .allMatches(logs)
        .map((m) => double.tryParse(m.group(1) ?? '') ?? 0.0)
        .toList();
    final ends = endRegex
        .allMatches(logs)
        .map((m) => double.tryParse(m.group(1) ?? '') ?? totalDuration)
        .toList();

    for (int i = 0; i < starts.length; i++) {
      final s = starts[i];
      final e = i < ends.length ? ends[i] : totalDuration;
      if (e - s >= 0.5) {
        out.add(SilenceRange(startSec: s, endSec: e));
      }
    }
  }

  /// تصدير ملف MP4 حقيقي باستخدام FFmpeg بناءً على التعديلات الموجودة في التايم لاين
  static Future<VideoExportResult> exportProject({
    required VideoProject project,
    required String resolution,
    required int fps,
    required void Function(double progress) onProgress,
  }) async {
    final sourcePath = project.sourceFilePath;
    if (sourcePath == null || sourcePath.isEmpty || !File(sourcePath).existsSync()) {
      return const VideoExportResult(
        success: false,
        errorMessage: 'يرجى استيراد ملف فيديو حقيقي أولاً قبل التصدير.',
      );
    }

    final outDir = await _resolveOutputDirectory();
    final safeName = project.title.replaceAll(RegExp(r'[^\w\u0600-\u06FF]+'), '_');
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    final outputPath = '${outDir.path}/qessa_${safeName}_$timestamp.mp4';

    final videoClips = project.clips
        .where((c) => c.trackType == TrackType.video && !c.isSilence)
        .toList()
      ..sort((a, b) => a.startSec.compareTo(b.startSec));

    if (videoClips.isEmpty) {
      return const VideoExportResult(
        success: false,
        errorMessage: 'لا توجد مقاطع فيديو غير صامتة للتصدير.',
      );
    }

    final targetSize = _targetDimensions(project.aspectRatio, resolution);
    final filterComplex = _buildFilterComplex(
      videoClips: videoClips,
      width: targetSize.$1,
      height: targetSize.$2,
    );

    final args = <String>[
      '-y',
      '-i',
      sourcePath,
      '-filter_complex',
      filterComplex,
      '-map',
      '[vout]',
      '-map',
      '[aout]',
      '-r',
      '$fps',
      '-c:v',
      'libx264',
      '-preset',
      'veryfast',
      '-crf',
      '23',
      '-c:a',
      'aac',
      '-b:a',
      '128k',
      outputPath,
    ];

    final totalMs = (project.totalDurationSec * 1000).clamp(1000.0, 3600000.0);

    try {
      if (_isMobile) {
        final completer = Completer<VideoExportResult>();
        await FFmpegKit.executeWithArgumentsAsync(
          args,
          (session) async {
            final returnCode = await session.getReturnCode();
            if (ReturnCode.isSuccess(returnCode)) {
              onProgress(1.0);
              completer.complete(
                VideoExportResult(success: true, outputPath: outputPath),
              );
            } else {
              final logs = await session.getFailStackTrace() ??
                  await session.getAllLogsAsString() ??
                  'فشل التصدير';
              completer.complete(
                VideoExportResult(success: false, errorMessage: logs),
              );
            }
          },
          null,
          (statistics) {
            final timeMs = statistics.getTime();
            if (timeMs > 0) {
              onProgress((timeMs / totalMs).clamp(0.02, 0.98));
            }
          },
        );
        return await completer.future;
      } else {
        onProgress(0.2);
        final proc = await Process.run('ffmpeg', args);
        if (proc.exitCode == 0 && File(outputPath).existsSync()) {
          onProgress(1.0);
          return VideoExportResult(success: true, outputPath: outputPath);
        }
        return VideoExportResult(
          success: false,
          errorMessage: proc.stderr.toString(),
        );
      }
    } catch (e) {
      return VideoExportResult(
        success: false,
        errorMessage: 'تعذر تشغيل FFmpeg: $e',
      );
    }
  }

  static Future<Directory> _resolveOutputDirectory() async {
    if (!kIsWeb && Platform.isAndroid) {
      final downloads = Directory('/storage/emulated/0/Download');
      if (downloads.existsSync()) return downloads;
    }
    return await getApplicationDocumentsDirectory();
  }

  static (int, int) _targetDimensions(AspectRatioPreset ratio, String res) {
    final is4k = res.contains('4K');
    final is720 = res.contains('720');
    final shortSide = is4k ? 2160 : (is720 ? 720 : 1080);

    switch (ratio) {
      case AspectRatioPreset.vertical9x16:
        return (shortSide, (shortSide * 16 / 9).round());
      case AspectRatioPreset.horizontal16x9:
        return ((shortSide * 16 / 9).round(), shortSide);
      case AspectRatioPreset.square1x1:
        return (shortSide, shortSide);
      case AspectRatioPreset.portrait4x5:
        return (shortSide, (shortSide * 5 / 4).round());
    }
  }

  static String _buildFilterComplex({
    required List<TimelineClip> videoClips,
    required int width,
    required int height,
  }) {
    final buf = StringBuffer();
    final concatInputs = StringBuffer();

    for (int i = 0; i < videoClips.length; i++) {
      final c = videoClips[i];
      final start = c.sourceStartSec;
      final end = c.sourceStartSec + c.durationSec;
      final speed = c.speed.clamp(0.5, 3.0);

      // فلتر الفيديو: قص + تغيير سرعة + مقاس + ألوان
      final vf = <String>[
        'trim=start=${start.toStringAsFixed(3)}:end=${end.toStringAsFixed(3)}',
        'setpts=(PTS-STARTPTS)/${speed.toStringAsFixed(2)}',
        'scale=$width:$height:force_original_aspect_ratio=increase',
        'crop=$width:$height',
      ];
      if (c.filterName == 'سينمائي دافئ') {
        vf.add('eq=contrast=1.08:saturation=1.15:brightness=0.02');
      } else if (c.filterName == 'أبيض وأسود كلاسيك') {
        vf.add('hue=s=0');
      } else if (c.filterName == 'نيون سايبر') {
        vf.add('eq=saturation=1.45:contrast=1.12');
      }

      buf.write('[0:v]${vf.join(',')}[v$i];');

      // فلتر الصوت: قص + سرعة + تنظيف/كتم
      final af = <String>[
        'atrim=start=${start.toStringAsFixed(3)}:end=${end.toStringAsFixed(3)}',
        'asetpts=PTS-STARTPTS',
      ];
      if ((speed - 1.0).abs() > 0.01) {
        af.add('atempo=${speed.clamp(0.5, 2.0).toStringAsFixed(2)}');
      }
      if (c.isMuted) {
        af.add('volume=0');
      } else {
        af.add('volume=${c.volume.toStringAsFixed(2)}');
      }
      if (c.voiceCleaned) {
        af.add('highpass=f=85,lowpass=f=12000');
      }

      buf.write('[0:a]${af.join(',')}[a$i];');
      concatInputs.write('[v$i][a$i]');
    }

    buf.write(
      '${concatInputs.toString()}concat=n=${videoClips.length}:v=1:a=1[vout][aout]',
    );
    return buf.toString();
  }
}
