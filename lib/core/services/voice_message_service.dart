import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import '../models/message.dart';
import 'message_service.dart';
import 'file_sharing_service.dart';

class VoiceMessageService {
  static final VoiceMessageService _instance = VoiceMessageService._internal();
  factory VoiceMessageService() => _instance;
  VoiceMessageService._internal();

  static VoiceMessageService get instance => _instance;

  final MessageService _messageService = MessageService.instance;
  final FileSharingService _fileSharingService = FileSharingService.instance;

  // Recording state
  bool _isRecording = false;
  bool _isPaused = false;
  String? _currentRecordingPath;
  DateTime? _recordingStartTime;
  Timer? _recordingTimer;

  // Playback state
  final Map<String, VoicePlaybackState> _playbackStates = {};
  String? _currentlyPlaying;

  // Stream controllers
  final StreamController<VoiceRecordingState> _recordingStateController =
      StreamController<VoiceRecordingState>.broadcast();
  final StreamController<VoicePlaybackState> _playbackStateController =
      StreamController<VoicePlaybackState>.broadcast();

  // Streams
  Stream<VoiceRecordingState> get recordingStateStream =>
      _recordingStateController.stream;
  Stream<VoicePlaybackState> get playbackStateStream =>
      _playbackStateController.stream;

  // Recording permissions and settings
  static const int maxRecordingDuration = 300; // 5 minutes
  static const int sampleRate = 44100;
  static const int bitRate = 128000;

  // Start recording
  Future<void> startRecording() async {
    if (_isRecording) return;

    try {
      // Check microphone permission
      final hasPermission = await _checkMicrophonePermission();
      if (!hasPermission) {
        throw VoiceMessageException('Microphone permission denied');
      }

      // Generate recording file path
      _currentRecordingPath = await _generateRecordingPath();
      _recordingStartTime = DateTime.now();
      _isRecording = true;
      _isPaused = false;

      // Start recording timer
      _startRecordingTimer();

      // TODO: Initialize actual audio recording
      await _initializeAudioRecording(_currentRecordingPath!);

      // Emit recording state
      _emitRecordingState();

      debugPrint('Voice recording started: $_currentRecordingPath');
    } catch (e) {
      _isRecording = false;
      _currentRecordingPath = null;
      _recordingStartTime = null;
      _emitRecordingState();
      rethrow;
    }
  }

  // Stop recording
  Future<VoiceRecording?> stopRecording() async {
    if (!_isRecording) return null;

    try {
      _isRecording = false;
      _isPaused = false;
      _recordingTimer?.cancel();

      // TODO: Stop actual audio recording
      await _stopAudioRecording();

      if (_currentRecordingPath != null && _recordingStartTime != null) {
        final file = File(_currentRecordingPath!);
        final duration = DateTime.now().difference(_recordingStartTime!);

        // Check if recording is too short
        if (duration.inSeconds < 1) {
          await file.delete();
          _currentRecordingPath = null;
          _recordingStartTime = null;
          _emitRecordingState();
          throw VoiceMessageException('Recording too short');
        }

        final recording = VoiceRecording(
          filePath: _currentRecordingPath!,
          duration: duration,
          fileSize: await file.length(),
          waveform: await _generateWaveform(file),
        );

        _currentRecordingPath = null;
        _recordingStartTime = null;
        _emitRecordingState();

        return recording;
      }

      _emitRecordingState();
      return null;
    } catch (e) {
      _isRecording = false;
      _currentRecordingPath = null;
      _recordingStartTime = null;
      _emitRecordingState();
      rethrow;
    }
  }

  // Pause recording
  Future<void> pauseRecording() async {
    if (!_isRecording || _isPaused) return;

    _isPaused = true;
    // TODO: Pause actual audio recording
    await _pauseAudioRecording();
    _emitRecordingState();
  }

  // Resume recording
  Future<void> resumeRecording() async {
    if (!_isRecording || !_isPaused) return;

    _isPaused = false;
    // TODO: Resume actual audio recording
    await _resumeAudioRecording();
    _emitRecordingState();
  }

  // Cancel recording
  Future<void> cancelRecording() async {
    if (!_isRecording) return;

    _isRecording = false;
    _isPaused = false;
    _recordingTimer?.cancel();

    // TODO: Stop actual audio recording
    await _stopAudioRecording();

    // Delete the recording file
    if (_currentRecordingPath != null) {
      final file = File(_currentRecordingPath!);
      if (await file.exists()) {
        await file.delete();
      }
    }

    _currentRecordingPath = null;
    _recordingStartTime = null;
    _emitRecordingState();
  }

  // Send voice message
  Future<Message> sendVoiceMessage({
    required String chatId,
    required String senderId,
    required String senderName,
    required String senderRole,
    required VoiceRecording recording,
    String? additionalText,
  }) async {
    try {
      final file = File(recording.filePath);

      // Create a message first
      final messageId = DateTime.now().millisecondsSinceEpoch.toString();

      // Upload the voice file
      final attachment = await _fileSharingService.uploadFile(
        messageId: messageId,
        file: file,
        customFileName: 'voice_${DateTime.now().millisecondsSinceEpoch}.m4a',
      );

      // Send the message
      final message = await _messageService.sendMessage(
        chatId: chatId,
        senderId: senderId,
        senderName: senderName,
        senderRole: senderRole,
        content: additionalText ?? 'Voice message',
        type: MessageType.audio,
        metadata: {
          'isVoiceMessage': true,
          'duration': recording.duration.inSeconds,
          'waveform': recording.waveform,
          'attachmentId': attachment.id,
        },
      );

      // Clean up local file
      if (await file.exists()) {
        await file.delete();
      }

      return message;
    } catch (e) {
      // Clean up on error
      final file = File(recording.filePath);
      if (await file.exists()) {
        await file.delete();
      }
      rethrow;
    }
  }

  // Play voice message
  Future<void> playVoiceMessage(String messageId, String audioUrl) async {
    try {
      // Stop any currently playing audio
      if (_currentlyPlaying != null) {
        await stopVoiceMessage(_currentlyPlaying!);
      }

      _currentlyPlaying = messageId;

      // Initialize playback state
      final playbackState = VoicePlaybackState(
        messageId: messageId,
        status: VoicePlaybackStatus.loading,
        position: Duration.zero,
        duration: Duration.zero,
      );

      _playbackStates[messageId] = playbackState;
      _playbackStateController.add(playbackState);

      // TODO: Initialize actual audio playback
      await _initializeAudioPlayback(audioUrl);

      // Update state to playing
      final playingState = playbackState.copyWith(
        status: VoicePlaybackStatus.playing,
        duration: const Duration(seconds: 30), // TODO: Get actual duration
      );

      _playbackStates[messageId] = playingState;
      _playbackStateController.add(playingState);

      // Start playback progress timer
      _startPlaybackTimer(messageId);
    } catch (e) {
      final errorState = VoicePlaybackState(
        messageId: messageId,
        status: VoicePlaybackStatus.error,
        position: Duration.zero,
        duration: Duration.zero,
        error: e.toString(),
      );

      _playbackStates[messageId] = errorState;
      _playbackStateController.add(errorState);
      _currentlyPlaying = null;
    }
  }

  // Pause voice message
  Future<void> pauseVoiceMessage(String messageId) async {
    final state = _playbackStates[messageId];
    if (state?.status != VoicePlaybackStatus.playing) return;

    // TODO: Pause actual audio playback
    await _pauseAudioPlayback();

    final pausedState = state!.copyWith(status: VoicePlaybackStatus.paused);
    _playbackStates[messageId] = pausedState;
    _playbackStateController.add(pausedState);
  }

  // Resume voice message
  Future<void> resumeVoiceMessage(String messageId) async {
    final state = _playbackStates[messageId];
    if (state?.status != VoicePlaybackStatus.paused) return;

    // TODO: Resume actual audio playback
    await _resumeAudioPlayback();

    final playingState = state!.copyWith(status: VoicePlaybackStatus.playing);
    _playbackStates[messageId] = playingState;
    _playbackStateController.add(playingState);
    _currentlyPlaying = messageId;

    _startPlaybackTimer(messageId);
  }

  // Stop voice message
  Future<void> stopVoiceMessage(String messageId) async {
    final state = _playbackStates[messageId];
    if (state == null) return;

    // TODO: Stop actual audio playback
    await _stopAudioPlayback();

    final stoppedState = state.copyWith(
      status: VoicePlaybackStatus.stopped,
      position: Duration.zero,
    );

    _playbackStates[messageId] = stoppedState;
    _playbackStateController.add(stoppedState);
    _currentlyPlaying = null;
  }

  // Seek voice message
  Future<void> seekVoiceMessage(String messageId, Duration position) async {
    final state = _playbackStates[messageId];
    if (state == null) return;

    // TODO: Seek actual audio playback
    await _seekAudioPlayback(position);

    final seekedState = state.copyWith(position: position);
    _playbackStates[messageId] = seekedState;
    _playbackStateController.add(seekedState);
  }

  // Get current recording state
  VoiceRecordingState get currentRecordingState {
    return VoiceRecordingState(
      isRecording: _isRecording,
      isPaused: _isPaused,
      duration: _recordingStartTime != null
          ? DateTime.now().difference(_recordingStartTime!)
          : Duration.zero,
      filePath: _currentRecordingPath,
    );
  }

  // Get playback state for message
  VoicePlaybackState? getPlaybackState(String messageId) {
    return _playbackStates[messageId];
  }

  // Private methods
  Future<bool> _checkMicrophonePermission() async {
    // TODO: Implement actual permission check
    await Future.delayed(const Duration(milliseconds: 100));
    return true;
  }

  Future<String> _generateRecordingPath() async {
    // TODO: Generate actual recording path
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    return '/tmp/voice_recording_$timestamp.m4a';
  }

  void _startRecordingTimer() {
    _recordingTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_recordingStartTime != null) {
        final duration = DateTime.now().difference(_recordingStartTime!);
        if (duration.inSeconds >= maxRecordingDuration) {
          stopRecording();
        } else {
          _emitRecordingState();
        }
      }
    });
  }

  void _startPlaybackTimer(String messageId) {
    Timer.periodic(const Duration(milliseconds: 100), (timer) {
      final state = _playbackStates[messageId];
      if (state?.status == VoicePlaybackStatus.playing) {
        // TODO: Get actual playback position
        final newPosition = state!.position + const Duration(milliseconds: 100);

        if (newPosition >= state.duration) {
          // Playback completed
          final completedState = state.copyWith(
            status: VoicePlaybackStatus.completed,
            position: state.duration,
          );
          _playbackStates[messageId] = completedState;
          _playbackStateController.add(completedState);
          _currentlyPlaying = null;
          timer.cancel();
        } else {
          final updatedState = state.copyWith(position: newPosition);
          _playbackStates[messageId] = updatedState;
          _playbackStateController.add(updatedState);
        }
      } else {
        timer.cancel();
      }
    });
  }

  void _emitRecordingState() {
    _recordingStateController.add(currentRecordingState);
  }

  Future<List<double>> _generateWaveform(File audioFile) async {
    // TODO: Generate actual waveform data
    await Future.delayed(const Duration(milliseconds: 500));

    // Return dummy waveform data
    return List.generate(50, (index) => 0.1 + (0.9 * (index % 10) / 10));
  }

  // Audio recording methods (to be implemented with actual audio package)
  Future<void> _initializeAudioRecording(String filePath) async {
    // TODO: Initialize actual audio recording
    await Future.delayed(const Duration(milliseconds: 100));
  }

  Future<void> _stopAudioRecording() async {
    // TODO: Stop actual audio recording
    await Future.delayed(const Duration(milliseconds: 100));
  }

  Future<void> _pauseAudioRecording() async {
    // TODO: Pause actual audio recording
    await Future.delayed(const Duration(milliseconds: 50));
  }

  Future<void> _resumeAudioRecording() async {
    // TODO: Resume actual audio recording
    await Future.delayed(const Duration(milliseconds: 50));
  }

  // Audio playback methods (to be implemented with actual audio package)
  Future<void> _initializeAudioPlayback(String audioUrl) async {
    // TODO: Initialize actual audio playback
    await Future.delayed(const Duration(milliseconds: 200));
  }

  Future<void> _pauseAudioPlayback() async {
    // TODO: Pause actual audio playback
    await Future.delayed(const Duration(milliseconds: 50));
  }

  Future<void> _resumeAudioPlayback() async {
    // TODO: Resume actual audio playback
    await Future.delayed(const Duration(milliseconds: 50));
  }

  Future<void> _stopAudioPlayback() async {
    // TODO: Stop actual audio playback
    await Future.delayed(const Duration(milliseconds: 50));
  }

  Future<void> _seekAudioPlayback(Duration position) async {
    // TODO: Seek actual audio playback
    await Future.delayed(const Duration(milliseconds: 50));
  }

  // Cleanup
  void dispose() {
    _recordingTimer?.cancel();
    _recordingStateController.close();
    _playbackStateController.close();
  }
}

// Supporting classes
class VoiceRecording {
  final String filePath;
  final Duration duration;
  final int fileSize;
  final List<double> waveform;

  VoiceRecording({
    required this.filePath,
    required this.duration,
    required this.fileSize,
    required this.waveform,
  });
}

class VoiceRecordingState {
  final bool isRecording;
  final bool isPaused;
  final Duration duration;
  final String? filePath;

  VoiceRecordingState({
    required this.isRecording,
    required this.isPaused,
    required this.duration,
    this.filePath,
  });
}

enum VoicePlaybackStatus {
  loading,
  playing,
  paused,
  stopped,
  completed,
  error,
}

class VoicePlaybackState {
  final String messageId;
  final VoicePlaybackStatus status;
  final Duration position;
  final Duration duration;
  final String? error;

  VoicePlaybackState({
    required this.messageId,
    required this.status,
    required this.position,
    required this.duration,
    this.error,
  });

  VoicePlaybackState copyWith({
    String? messageId,
    VoicePlaybackStatus? status,
    Duration? position,
    Duration? duration,
    String? error,
  }) {
    return VoicePlaybackState(
      messageId: messageId ?? this.messageId,
      status: status ?? this.status,
      position: position ?? this.position,
      duration: duration ?? this.duration,
      error: error ?? this.error,
    );
  }
}

class VoiceMessageException implements Exception {
  final String message;

  VoiceMessageException(this.message);

  @override
  String toString() => 'VoiceMessageException: $message';
}
