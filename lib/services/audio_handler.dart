import 'package:audio_service/audio_service.dart';
import 'package:audio_session/audio_session.dart';
import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';

import '../models/content.dart';
import 'download_manager.dart';
import 'library_store.dart';
import 'sleep_timer.dart';

class LessonAudioHandler extends BaseAudioHandler with SeekHandler {
  LessonAudioHandler._(this.store, this.downloads) {
    sleep = SleepTimer(pause);
    player.playbackEventStream
        .listen((_) => _broadcast(), onError: (Object _) => _fail());
    player.playingStream.listen((_) => _broadcast());
    player.processingStateStream
        .distinct()
        .where((s) => s == ProcessingState.completed)
        .listen((_) => _onCompleted());
    player.positionStream.listen((p) {
      if (player.playing && (p - _saved).abs() >= const Duration(seconds: 5)) {
        _save();
      }
    });
    player.durationStream.listen((d) {
      final item = mediaItem.value;
      if (item != null && d != null) mediaItem.add(item.copyWith(duration: d));
    });
  }

  static const skip = Duration(seconds: 15);

  final LibraryStore store;
  final DownloadManager downloads;
  final player = AudioPlayer();
  late final SleepTimer sleep;
  final error = ValueNotifier<String?>(null);

  List<ContentItem> _lessons = const [];
  int _index = 0;
  bool _ready = false;
  Duration _saved = Duration.zero;

  ContentItem? get current => _lessons.isEmpty ? null : _lessons[_index];

  static Future<LessonAudioHandler> start(
      LibraryStore store, DownloadManager downloads) async {
    final session = await AudioSession.instance;
    await session.configure(const AudioSessionConfiguration.speech());
    final handler = await AudioService.init(
      builder: () => LessonAudioHandler._(store, downloads),
      config: const AudioServiceConfig(
        androidNotificationChannelId: 'com.hossam.osaimi.audio',
        androidNotificationChannelName: 'تشغيل الدروس',
        androidNotificationOngoing: true,
      ),
    );
    await handler.player.setSpeed(store.speed);
    return handler;
  }

  Future<void> playLessons(List<ContentItem> lessons, int index) async {
    await _save();
    _lessons = lessons.where((l) => l.audioUrl != null).toList();
    if (_lessons.isEmpty) return;
    final i = _lessons.indexWhere((l) => l.id == lessons[index].id);
    await _load(i < 0 ? 0 : i);
  }

  Future<void> _load(int index) async {
    _ready = false;
    _index = index;
    error.value = null;
    final l = _lessons[index];
    mediaItem.add(MediaItem(
      id: l.id,
      title: l.title,
      album: l.seriesTitle,
      artist: 'الشيخ صالح العصيمي',
      artUri: l.imageUrl == null ? null : Uri.parse(l.imageUrl!),
    ));
    final local = downloads.localPath(l.id);
    _saved = store.resumePosition(l.id);
    try {
      await player.setAudioSource(
        AudioSource.uri(
            local != null ? Uri.file(local) : Uri.parse(l.audioUrl!)),
        initialPosition: _saved,
      );
    } on PlayerInterruptedException {
      return; // حلّ محلّه تحميل أحدث.
    } catch (_) {
      _fail();
      return;
    }
    _ready = true;
    player.play();
  }

  Future<void> _save({bool completed = false}) async {
    final l = current;
    if (l == null || !_ready) return;
    _saved = player.position;
    await store.saveProgress(l, _saved, player.duration ?? Duration.zero,
        completed: completed);
  }

  Future<void> _onCompleted() async {
    if (!_ready) return;
    await _save(completed: true);
    if (!sleep.endOfLesson && _index + 1 < _lessons.length) {
      await _load(_index + 1);
    } else {
      sleep.cancel();
      await player.pause();
    }
  }

  @override
  Future<void> play() async {
    if (current == null) return;
    if (!_ready) return _load(_index);
    if (player.processingState == ProcessingState.completed) {
      await player.seek(Duration.zero);
    }
    player.play();
  }

  @override
  Future<void> pause() async {
    await player.pause();
    if (player.processingState != ProcessingState.completed) await _save();
  }

  @override
  Future<void> stop() async {
    await pause();
    await player.stop();
    _ready = false;
    await super.stop();
  }

  @override
  Future<void> seek(Duration position) async {
    final end = player.duration ?? position;
    await player.seek(position < Duration.zero
        ? Duration.zero
        : (position > end ? end : position));
  }

  @override
  Future<void> fastForward() => seek(player.position + skip);

  @override
  Future<void> rewind() => seek(player.position - skip);

  @override
  Future<void> skipToNext() async {
    if (_index + 1 >= _lessons.length) return;
    await _save();
    await _load(_index + 1);
  }

  @override
  Future<void> skipToPrevious() async {
    if (_index == 0) return seek(Duration.zero);
    await _save();
    await _load(_index - 1);
  }

  @override
  Future<void> setSpeed(double speed) async {
    final v = speed.clamp(0.75, 2.0);
    await player.setSpeed(v);
    await store.setSpeed(v);
    _broadcast();
  }

  void _fail() {
    _ready = false;
    error.value = 'تعذّر تشغيل الدرس';
    playbackState.add(playbackState.value.copyWith(
        processingState: AudioProcessingState.error, playing: false));
  }

  void _broadcast() {
    playbackState.add(PlaybackState(
      controls: [
        MediaControl.skipToPrevious,
        MediaControl.rewind,
        player.playing ? MediaControl.pause : MediaControl.play,
        MediaControl.fastForward,
        MediaControl.skipToNext,
      ],
      androidCompactActionIndices: const [1, 2, 3],
      systemActions: const {MediaAction.seek},
      processingState: switch (player.processingState) {
        ProcessingState.idle => AudioProcessingState.idle,
        ProcessingState.loading => AudioProcessingState.loading,
        ProcessingState.buffering => AudioProcessingState.buffering,
        ProcessingState.ready => AudioProcessingState.ready,
        ProcessingState.completed => AudioProcessingState.completed,
      },
      playing: player.playing,
      updatePosition: player.position,
      bufferedPosition: player.bufferedPosition,
      speed: player.speed,
    ));
  }
}
