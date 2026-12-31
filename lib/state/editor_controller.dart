import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:video_player/video_player.dart';
import '../models/editor_models.dart';
import '../services/ai_command_engine.dart';
import '../services/video_engine_service.dart';

class EditorController extends ChangeNotifier {
  EditorController() {
    _initSampleProjects();
  }

  final List<VideoProject> _projects = [];
  VideoProject? _activeProject;

  final List<VideoProject> _undoStack = [];
  final List<VideoProject> _redoStack = [];
  final List<ChatMessage> _chatMessages = [];

  VideoPlayerController? _videoController;

  double _currentTimeSec = 0.0;
  bool _isPlaying = false;
  Timer? _playTimer;
  double _pixelsPerSecond = 38.0;
  String? _selectedClipId;

  bool _isAnalyzingVideo = false;
  bool _isAiThinking = false;
  String _geminiApiKey = '';

  bool _isExporting = false;
  double _exportProgress = 0.0;
  String? _lastExportPath;
  String? _lastExportError;

  List<VideoProject> get projects => List.unmodifiable(_projects);
  VideoProject? get activeProject => _activeProject;
  VideoPlayerController? get videoController => _videoController;
  List<ChatMessage> get chatMessages => List.unmodifiable(_chatMessages);
  double get currentTimeSec => _currentTimeSec;
  bool get isPlaying => _isPlaying;
  double get pixelsPerSecond => _pixelsPerSecond;
  String? get selectedClipId => _selectedClipId;
  bool get canUndo => _undoStack.isNotEmpty;
  bool get canRedo => _redoStack.isNotEmpty;
  bool get isAnalyzingVideo => _isAnalyzingVideo;
  bool get isAiThinking => _isAiThinking;
  String get geminiApiKey => _geminiApiKey;
  bool get isExporting => _isExporting;
  double get exportProgress => _exportProgress;
  String? get lastExportPath => _lastExportPath;
  String? get lastExportError => _lastExportError;

  void setGeminiApiKey(String key) {
    _geminiApiKey = key.trim();
    notifyListeners();
  }

  TimelineClip? get selectedClip {
    if (_activeProject == null || _selectedClipId == null) return null;
    for (final c in _activeProject!.clips) {
      if (c.id == _selectedClipId) return c;
    }
    return null;
  }

  void _initSampleProjects() {
    final now = DateTime.now();
    _projects.add(
      VideoProject(
        id: 'proj_demo_1',
        title: 'مشروع تجريبي (استورد فيديو حقيقي للتصدير)',
        aspectRatio: AspectRatioPreset.vertical9x16,
        updatedAt: now,
        clips: const [
          TimelineClip(
            id: 'v1',
            title: 'مقدمة المتحدث',
            trackType: TrackType.video,
            startSec: 0.0,
            durationSec: 4.5,
            sourceStartSec: 0.0,
          ),
          TimelineClip(
            id: 's1',
            title: 'فترة صمت',
            trackType: TrackType.video,
            startSec: 4.5,
            durationSec: 1.5,
            sourceStartSec: 4.5,
            isSilence: true,
          ),
          TimelineClip(
            id: 'v2',
            title: 'الشرح الرئيسي',
            trackType: TrackType.video,
            startSec: 6.0,
            durationSec: 6.0,
            sourceStartSec: 6.0,
          ),
        ],
      ),
    );
  }

  Future<VideoProject?> importVideoFromDevice({
    AspectRatioPreset aspectRatio = AspectRatioPreset.vertical9x16,
  }) async {
    final filePath = await VideoEngineService.pickVideoFile();
    if (filePath == null) return null;

    _isAnalyzingVideo = true;
    notifyListeners();

    try {
      final probe = await VideoEngineService.analyzeVideo(filePath);
      final clips = _buildClipsFromProbe(probe);
      final fileName = filePath.split(Platform.pathSeparator).last;

      final project = VideoProject(
        id: 'proj_${DateTime.now().millisecondsSinceEpoch}',
        title: fileName,
        aspectRatio: aspectRatio,
        updatedAt: DateTime.now(),
        sourceFilePath: filePath,
        clips: clips,
      );

      _projects.insert(0, project);
      await openProject(project);
      return project;
    } finally {
      _isAnalyzingVideo = false;
      notifyListeners();
    }
  }

  List<TimelineClip> _buildClipsFromProbe(VideoProbeResult probe) {
    if (probe.silenceRanges.isEmpty) {
      return [
        TimelineClip(
          id: 'vid_${DateTime.now().millisecondsSinceEpoch}',
          title: 'الفيديو الكامل',
          trackType: TrackType.video,
          startSec: 0.0,
          durationSec: probe.durationSec,
          sourceStartSec: 0.0,
        ),
      ];
    }

    final clips = <TimelineClip>[];
    double cursor = 0.0;
    int idx = 0;

    for (final s in probe.silenceRanges) {
      if (s.startSec > cursor + 0.2) {
        clips.add(TimelineClip(
          id: 'seg_${idx++}',
          title: 'مقطع $idx',
          trackType: TrackType.video,
          startSec: cursor,
          durationSec: s.startSec - cursor,
          sourceStartSec: cursor,
        ));
      }
      clips.add(TimelineClip(
        id: 'sil_${idx++}',
        title: 'صمت مكتشف',
        trackType: TrackType.video,
        startSec: s.startSec,
        durationSec: (s.endSec - s.startSec).clamp(0.3, probe.durationSec),
        sourceStartSec: s.startSec,
        isSilence: true,
      ));
      cursor = s.endSec;
    }

    if (cursor < probe.durationSec - 0.2) {
      clips.add(TimelineClip(
        id: 'seg_${idx++}',
        title: 'مقطع $idx',
        trackType: TrackType.video,
        startSec: cursor,
        durationSec: probe.durationSec - cursor,
        sourceStartSec: cursor,
      ));
    }

    return clips;
  }

  VideoProject createNewProject({
    required String title,
    AspectRatioPreset aspectRatio = AspectRatioPreset.vertical9x16,
    String? sourceFilePath,
  }) {
    final project = VideoProject(
      id: 'proj_${DateTime.now().millisecondsSinceEpoch}',
      title: title,
      aspectRatio: aspectRatio,
      updatedAt: DateTime.now(),
      sourceFilePath: sourceFilePath,
      clips: [
        TimelineClip(
          id: 'v_${DateTime.now().millisecondsSinceEpoch}',
          title: 'المقطع الأساسي',
          trackType: TrackType.video,
          startSec: 0.0,
          durationSec: 6.0,
          sourceStartSec: 0.0,
        ),
      ],
    );
    _projects.insert(0, project);
    openProject(project);
    return project;
  }

  Future<void> openProject(VideoProject project) async {
    pause();
    await _disposeVideoController();

    _activeProject = project;
    _undoStack.clear();
    _redoStack.clear();
    _currentTimeSec = 0.0;
    _selectedClipId = project.clips.isNotEmpty ? project.clips.first.id : null;
    _lastExportPath = null;
    _lastExportError = null;

    final silenceCount = project.clips.where((c) => c.isSilence).length;
    final hasRealFile = project.sourceFilePath != null;

    _chatMessages
      ..clear()
      ..add(
        ChatMessage(
          id: 'welcome',
          isUser: false,
          text: hasRealFile
              ? 'تم تحميل الفيديو وتحليله عبر FFmpeg! تم اكتشاف $silenceCount فواصل صمت.\nاكتب تعديلك (مثلاً: "شيل السكتات وحول لريلز 9:16").'
              : 'أهلاً بك في **قصة v2**! يمكنك استيراد فيديو حقيقي من جهازك من زر الاستيراد بالأعلى لتشغيله وتصديره بـ FFmpeg، أو تجربة التايم لاين هنا.',
          timestamp: DateTime.now(),
        ),
      );

    if (hasRealFile && !kIsWeb && (Platform.isAndroid || Platform.isIOS)) {
      final file = File(project.sourceFilePath!);
      if (file.existsSync()) {
        final ctrl = VideoPlayerController.file(file);
        try {
          await ctrl.initialize();
          _videoController = ctrl;
        } catch (_) {
          await ctrl.dispose();
        }
      }
    }

    notifyListeners();
  }

  Future<void> _disposeVideoController() async {
    final old = _videoController;
    _videoController = null;
    if (old != null) {
      await old.dispose();
    }
  }

  void deleteProject(String projectId) {
    _projects.removeWhere((p) => p.id == projectId);
    if (_activeProject?.id == projectId) {
      _activeProject = null;
    }
    notifyListeners();
  }

  void _commitProjectChange(VideoProject updated) {
    if (_activeProject != null) {
      _undoStack.add(_activeProject!);
      if (_undoStack.length > 30) _undoStack.removeAt(0);
      _redoStack.clear();
    }
    _activeProject = updated;
    final idx = _projects.indexWhere((p) => p.id == updated.id);
    if (idx != -1) _projects[idx] = updated;
    notifyListeners();
  }

  void undo() {
    if (_undoStack.isEmpty || _activeProject == null) return;
    _redoStack.add(_activeProject!);
    _activeProject = _undoStack.removeLast();
    final idx = _projects.indexWhere((p) => p.id == _activeProject!.id);
    if (idx != -1) _projects[idx] = _activeProject!;
    notifyListeners();
  }

  void redo() {
    if (_redoStack.isEmpty || _activeProject == null) return;
    _undoStack.add(_activeProject!);
    _activeProject = _redoStack.removeLast();
    final idx = _projects.indexWhere((p) => p.id == _activeProject!.id);
    if (idx != -1) _projects[idx] = _activeProject!;
    notifyListeners();
  }

  void togglePlay() {
    if (_isPlaying) {
      pause();
    } else {
      play();
    }
  }

  void play() {
    if (_activeProject == null || _isPlaying) return;
    _isPlaying = true;
    _videoController?.play();
    _playTimer = Timer.periodic(const Duration(milliseconds: 50), (_) {
      if (_activeProject == null) {
        pause();
        return;
      }
      if (_videoController != null && _videoController!.value.isInitialized) {
        _currentTimeSec = _videoController!.value.position.inMilliseconds / 1000.0;
      } else {
        _currentTimeSec += 0.05;
      }
      if (_currentTimeSec >= _activeProject!.totalDurationSec) {
        _currentTimeSec = 0.0;
        _videoController?.seekTo(Duration.zero);
      }
      notifyListeners();
    });
    notifyListeners();
  }

  void pause() {
    _isPlaying = false;
    _playTimer?.cancel();
    _playTimer = null;
    _videoController?.pause();
    notifyListeners();
  }

  void seek(double sec) {
    if (_activeProject == null) return;
    _currentTimeSec = sec.clamp(0.0, _activeProject!.totalDurationSec);
    _videoController?.seekTo(Duration(milliseconds: (_currentTimeSec * 1000).round()));
    notifyListeners();
  }

  void setZoom(double pps) {
    _pixelsPerSecond = pps.clamp(18.0, 90.0);
    notifyListeners();
  }

  void selectClip(String? clipId) {
    _selectedClipId = clipId;
    notifyListeners();
  }

  void setAspectRatio(AspectRatioPreset ratio) {
    if (_activeProject == null) return;
    _commitProjectChange(_activeProject!.copyWith(
      aspectRatio: ratio,
      updatedAt: DateTime.now(),
    ));
  }

  void splitSelectedOrAtPlayhead() {
    if (_activeProject == null) return;
    final clips = List<TimelineClip>.from(_activeProject!.clips);
    final idx = clips.indexWhere((c) =>
        (c.id == _selectedClipId || _selectedClipId == null) &&
        _currentTimeSec > c.startSec + 0.2 &&
        _currentTimeSec < c.endSec - 0.2);

    if (idx == -1) return;
    final target = clips[idx];
    final firstDur = _currentTimeSec - target.startSec;
    final secondDur = target.endSec - _currentTimeSec;

    final firstHalf = target.copyWith(
      durationSec: firstDur,
      title: '${target.title} (1)',
    );
    final secondHalf = target.copyWith(
      id: '${target.id}_split_${DateTime.now().millisecondsSinceEpoch}',
      startSec: _currentTimeSec,
      durationSec: secondDur,
      sourceStartSec: target.sourceStartSec + firstDur,
      title: '${target.title} (2)',
    );

    clips.removeAt(idx);
    clips.insert(idx, firstHalf);
    clips.insert(idx + 1, secondHalf);
    _selectedClipId = secondHalf.id;
    _commitProjectChange(_activeProject!.copyWith(clips: clips, updatedAt: DateTime.now()));
  }

  void deleteSelectedClip() {
    if (_activeProject == null || _selectedClipId == null) return;
    final clips = _activeProject!.clips.where((c) => c.id != _selectedClipId).toList();
    _selectedClipId = null;
    _commitProjectChange(_activeProject!.copyWith(clips: clips, updatedAt: DateTime.now()));
  }

  void updateSelectedClip({
    double? speed,
    double? volume,
    bool? isMuted,
    String? filterName,
    String? transitionName,
    String? captionText,
    String? captionStyle,
    bool? voiceCleaned,
    bool? chromaKeyEnabled,
    bool? stabilized,
  }) {
    if (_activeProject == null || _selectedClipId == null) return;
    final clips = _activeProject!.clips.map((c) {
      if (c.id != _selectedClipId) return c;
      return c.copyWith(
        speed: speed,
        volume: volume,
        isMuted: isMuted,
        filterName: filterName,
        transitionName: transitionName,
        captionText: captionText,
        captionStyle: captionStyle,
        voiceCleaned: voiceCleaned,
        chromaKeyEnabled: chromaKeyEnabled,
        stabilized: stabilized,
      );
    }).toList();
    _commitProjectChange(_activeProject!.copyWith(clips: clips, updatedAt: DateTime.now()));
  }

  void applyFilterToAllVideos(String filterName) {
    if (_activeProject == null) return;
    final clips = _activeProject!.clips
        .map((c) => c.trackType == TrackType.video ? c.copyWith(filterName: filterName) : c)
        .toList();
    _commitProjectChange(_activeProject!.copyWith(clips: clips, updatedAt: DateTime.now()));
  }

  void applyTransitionToSelected(String transitionName) {
    if (_activeProject == null) return;
    if (_selectedClipId != null) {
      updateSelectedClip(transitionName: transitionName);
    } else if (_activeProject!.clips.isNotEmpty) {
      _selectedClipId = _activeProject!.clips.first.id;
      updateSelectedClip(transitionName: transitionName);
    }
  }

  void addCaptionClip(String text, {String style = 'عصري جريء'}) {
    if (_activeProject == null) return;
    final id = 'cap_${DateTime.now().millisecondsSinceEpoch}';
    final newClip = TimelineClip(
      id: id,
      title: text.length > 14 ? '${text.substring(0, 14)}...' : text,
      trackType: TrackType.caption,
      startSec: _currentTimeSec,
      durationSec: 3.0,
      captionText: text,
      captionStyle: style,
    );
    final clips = [..._activeProject!.clips, newClip];
    _selectedClipId = id;
    _commitProjectChange(_activeProject!.copyWith(clips: clips, updatedAt: DateTime.now()));
  }

  void addMotionGraphic(String templateName) {
    if (_activeProject == null) return;
    final id = 'mg_${DateTime.now().millisecondsSinceEpoch}';
    final newClip = TimelineClip(
      id: id,
      title: templateName,
      trackType: TrackType.motionGraphic,
      startSec: _currentTimeSec,
      durationSec: 3.0,
      motionTemplate: templateName,
    );
    final clips = [..._activeProject!.clips, newClip];
    _selectedClipId = id;
    _commitProjectChange(_activeProject!.copyWith(clips: clips, updatedAt: DateTime.now()));
  }

  void addAudioClip(String title) {
    if (_activeProject == null) return;
    final id = 'aud_${DateTime.now().millisecondsSinceEpoch}';
    final newClip = TimelineClip(
      id: id,
      title: title,
      trackType: TrackType.audio,
      startSec: _currentTimeSec,
      durationSec: 4.0,
      volume: 0.6,
    );
    final clips = [..._activeProject!.clips, newClip];
    _selectedClipId = id;
    _commitProjectChange(_activeProject!.copyWith(clips: clips, updatedAt: DateTime.now()));
  }

  Future<void> sendAiCommand(String prompt) async {
    if (_activeProject == null || prompt.trim().isEmpty) return;
    _chatMessages.add(
      ChatMessage(
        id: 'u_${DateTime.now().millisecondsSinceEpoch}',
        isUser: true,
        text: prompt.trim(),
        timestamp: DateTime.now(),
      ),
    );
    _isAiThinking = true;
    notifyListeners();

    try {
      final result = await AiCommandEngine.executeSmartCommand(
        project: _activeProject!,
        rawPrompt: prompt,
        geminiApiKey: _geminiApiKey,
      );
      if (result.appliedActions.isNotEmpty) {
        _commitProjectChange(result.updatedProject);
      }

      _chatMessages.add(
        ChatMessage(
          id: 'ai_${DateTime.now().millisecondsSinceEpoch + 1}',
          isUser: false,
          text: result.replyText,
          timestamp: DateTime.now(),
          appliedActions: result.appliedActions,
        ),
      );
    } finally {
      _isAiThinking = false;
      notifyListeners();
    }
  }

  Future<void> startLocalExport({
    required String resolution,
    required int fps,
    required String format,
  }) async {
    if (_isExporting || _activeProject == null) return;
    _isExporting = true;
    _exportProgress = 0.0;
    _lastExportPath = null;
    _lastExportError = null;
    notifyListeners();

    final result = await VideoEngineService.exportProject(
      project: _activeProject!,
      resolution: resolution,
      fps: fps,
      onProgress: (p) {
        _exportProgress = p;
        notifyListeners();
      },
    );

    _isExporting = false;
    if (result.success) {
      _lastExportPath = result.outputPath;
      _exportProgress = 1.0;
    } else {
      _lastExportError = result.errorMessage;
    }
    notifyListeners();
  }

  @override
  void dispose() {
    _playTimer?.cancel();
    _videoController?.dispose();
    super.dispose();
  }
}
