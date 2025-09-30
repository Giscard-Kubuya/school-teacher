import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'dart:io';
import '../../../core/models/message.dart';
import '../../../core/services/media_picker_service.dart';
import '../../../core/services/camera_service.dart';
import 'emoji_picker.dart';
import 'camera_view.dart';
import 'media_gallery_picker.dart';
import 'media_viewer.dart';

class MessageInputField extends StatefulWidget {
  final TextEditingController controller;
  final Function(String, {MessageType type}) onSendMessage;
  final Chat chat;
  final Message? replyToMessage;
  final VoidCallback? onCancelReply;

  const MessageInputField({
    super.key,
    required this.controller,
    required this.onSendMessage,
    required this.chat,
    this.replyToMessage,
    this.onCancelReply,
  });

  @override
  State<MessageInputField> createState() => _MessageInputFieldState();
}

class _MessageInputFieldState extends State<MessageInputField> {
  bool _isComposing = false;
  bool _isRecording = false;
  bool _showEmojiPicker = false;
  final FocusNode _focusNode = FocusNode();
  final MediaPickerService _mediaPickerService = MediaPickerService.instance;

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_onTextChanged);
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onTextChanged);
    _focusNode.dispose();
    super.dispose();
  }

  void _onTextChanged() {
    setState(() {
      _isComposing = widget.controller.text.trim().isNotEmpty;
    });
  }

  void _sendMessage() {
    final text = widget.controller.text.trim();
    if (text.isNotEmpty) {
      widget.onSendMessage(text);
      setState(() {
        _isComposing = false;
      });
    }
  }


  void _sendImage() async {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => MediaGalleryPicker(
          onMediaSelected: (files) {
            _handleSelectedMedia(files);
          },
          allowMultiple: true,
          maxSelection: 5,
          allowedTypes: const [
            MediaType.image,
            MediaType.video,
          ],
        ),
      ),
    );
  }

  void _handleSelectedMedia(List<File> files) {
    for (final file in files) {
      final fileName = file.path.split('/').last;
      final extension = fileName.split('.').last.toLowerCase();

      MessageType messageType;
      String messageText;

      if (['jpg', 'jpeg', 'png', 'gif', 'bmp', 'webp'].contains(extension)) {
        messageType = MessageType.image;
        messageText = 'Shared an image: $fileName';
      } else if (['mp4', 'avi', 'mov', 'wmv', 'flv', 'webm'].contains(extension)) {
        messageType = MessageType.video;
        messageText = 'Shared a video: $fileName';
      } else if (['mp3', 'wav', 'aac', 'flac', 'm4a'].contains(extension)) {
        messageType = MessageType.audio;
        messageText = 'Shared an audio file: $fileName';
      } else {
        messageType = MessageType.file;
        messageText = 'Shared a file: $fileName';
      }

      widget.onSendMessage(messageText, type: messageType);
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('${files.length} ${files.length == 1 ? 'file' : 'files'} shared'),
      ),
    );
  }


  void _startRecording() {
    setState(() {
      _isRecording = true;
    });
    HapticFeedback.lightImpact();
    // TODO: Implement voice recording
  }

  void _stopRecording() {
    setState(() {
      _isRecording = false;
    });
    HapticFeedback.lightImpact();
    // TODO: Implement voice recording
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Voice messages coming soon')),
    );
  }

  void _toggleEmojiPicker() {
    setState(() {
      _showEmojiPicker = !_showEmojiPicker;
    });

    if (_showEmojiPicker) {
      _focusNode.unfocus();
    } else {
      _focusNode.requestFocus();
    }
  }

  void _onEmojiSelected(String emoji) {
    final text = widget.controller.text;
    final selection = widget.controller.selection;
    final newText = text.replaceRange(
      selection.baseOffset,
      selection.extentOffset,
      emoji,
    );

    widget.controller.text = newText;
    final newPosition = selection.baseOffset + emoji.length;
    widget.controller.selection = TextSelection.collapsed(offset: newPosition);
  }

  void _showMoreOptions() {
    showModalBottomSheet(
      context: context,
      builder: (context) => _buildMoreOptionsSheet(),
    );
  }

  Widget _buildMoreOptionsSheet() {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 40,
            height: 4,
            margin: const EdgeInsets.only(bottom: 16),
            decoration: BoxDecoration(
              color: theme.colorScheme.onSurfaceVariant.withValues(alpha: 0.4),
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          Text(
            'Send Media',
            style: theme.textTheme.titleLarge,
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _buildOptionButton(
                icon: Icons.photo_library,
                label: 'Media',
                color: Colors.purple,
                onTap: () {
                  Navigator.pop(context);
                  _sendImage();
                },
              ),
              _buildOptionButton(
                icon: Icons.attach_file,
                label: 'Files',
                color: Colors.green,
                onTap: () {
                  Navigator.pop(context);
                  _showDocumentPicker();
                },
              ),
              _buildOptionButton(
                icon: Icons.camera_alt,
                label: 'Camera',
                color: Colors.blue,
                onTap: () {
                  Navigator.pop(context);
                  _openQuickCamera();
                },
              ),
              _buildOptionButton(
                icon: Icons.poll,
                label: 'Poll',
                color: Colors.orange,
                onTap: () {
                  Navigator.pop(context);
                  _showCreatePoll();
                },
                enabled: widget.chat.allowPolls,
              ),
            ],
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }

  Widget _buildOptionButton({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
    bool enabled = true,
  }) {
    return GestureDetector(
      onTap: enabled ? onTap : null,
      child: Column(
        children: [
          Container(
            width: 60,
            height: 60,
            decoration: BoxDecoration(
              color: enabled ? color : Colors.grey.withValues(alpha: 0.3),
              borderRadius: BorderRadius.circular(30),
            ),
            child: Icon(
              icon,
              color: Colors.white,
              size: 24,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              color: enabled ? null : Colors.grey,
              fontWeight: FontWeight.normal,
            ),
          ),
        ],
      ),
    );
  }

  void _showDocumentPicker() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => MediaGalleryPicker(
          onMediaSelected: (files) {
            _handleSelectedMedia(files);
          },
          allowMultiple: true,
          maxSelection: 10,
          allowedTypes: const [
            MediaType.document,
            MediaType.spreadsheet,
            MediaType.presentation,
          ],
        ),
      ),
    );
  }

  void _openQuickCamera() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => CameraView(
          onPhotoTaken: (file) {
            _handleSelectedMedia([file]);
          },
          onVideoRecorded: (file) {
            _handleSelectedMedia([file]);
          },
        ),
      ),
    );
  }

  void _showCreatePoll() {
    showDialog(
      context: context,
      builder: (context) => CreatePollDialog(
        onCreatePoll: (question, options, allowMultiple) {
          // TODO: Implement poll creation
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Poll creation coming soon')),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isLargeScreen = MediaQuery.of(context).size.width > 800;

    return Column(
      children: [
        Container(
          decoration: BoxDecoration(
            color: theme.colorScheme.surface,
            border: Border(
              top: BorderSide(
                color: theme.dividerColor,
                width: 1,
              ),
            ),
          ),
          child: SafeArea(
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: isLargeScreen ? 24 : 16,
                vertical: 12,
              ),
              child: Column(
                children: [
                  if (widget.replyToMessage != null) _buildReplyIndicator(theme),
                  Row(
                    children: [
                      // More options button
                      IconButton(
                        icon: const Icon(Icons.add),
                        onPressed: _showMoreOptions,
                        tooltip: 'More options',
                      ),
                      // Text input field
                      Expanded(
                        child: Container(
                          decoration: BoxDecoration(
                            color: theme.colorScheme.surfaceContainerHighest,
                            borderRadius: BorderRadius.circular(24),
                          ),
                          child: Row(
                            children: [
                              // Emoji button
                              IconButton(
                                icon: Icon(_showEmojiPicker
                                    ? Icons.keyboard
                                    : Icons.emoji_emotions_outlined),
                                onPressed: _toggleEmojiPicker,
                                tooltip: _showEmojiPicker ? 'Keyboard' : 'Emoji',
                              ),
                              // Text field
                              Expanded(
                                child: TextField(
                                  controller: widget.controller,
                                  focusNode: _focusNode,
                                  decoration: const InputDecoration(
                                    hintText: 'Type a message...',
                                    border: InputBorder.none,
                                    contentPadding: EdgeInsets.symmetric(vertical: 12),
                                  ),
                                  textInputAction: TextInputAction.send,
                                  onSubmitted: (_) => _sendMessage(),
                                  maxLines: 5,
                                  minLines: 1,
                                  textCapitalization: TextCapitalization.sentences,
                                ),
                              ),
                              // Camera button
                              IconButton(
                                icon: const Icon(Icons.camera_alt),
                                onPressed: _sendImage,
                                tooltip: 'Camera',
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      // Send/Voice button
                      GestureDetector(
                        onTap: _isComposing ? _sendMessage : null,
                        onLongPressStart: _isComposing ? null : (_) => _startRecording(),
                        onLongPressEnd: _isComposing ? null : (_) => _stopRecording(),
                        child: Container(
                          width: 48,
                          height: 48,
                          decoration: BoxDecoration(
                            color: _isRecording
                                ? Colors.red
                                : (_isComposing ? theme.colorScheme.primary : theme.colorScheme.primary.withValues(alpha: 0.7)),
                            borderRadius: BorderRadius.circular(24),
                          ),
                          child: Icon(
                            _isRecording
                                ? Icons.stop
                                : (_isComposing ? Icons.send : Icons.mic),
                            color: Colors.white,
                            size: 20,
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (_isRecording) _buildRecordingIndicator(theme),
                ],
              ),
            ),
          ),
        ),
        if (_showEmojiPicker)
          EmojiPickerWidget(
            onEmojiSelected: _onEmojiSelected,
            height: 250,
          ),
      ],
    );
  }

  Widget _buildReplyIndicator(ThemeData theme) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(8),
        border: Border(
          left: BorderSide(
            color: theme.colorScheme.primary,
            width: 3,
          ),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Replying to ${widget.replyToMessage!.senderName}',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.primary,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  widget.replyToMessage!.content,
                  style: theme.textTheme.bodySmall,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          IconButton(
            icon: const Icon(Icons.close),
            onPressed: widget.onCancelReply,
            iconSize: 16,
          ),
        ],
      ),
    );
  }

  Widget _buildRecordingIndicator(ThemeData theme) {
    return Container(
      margin: const EdgeInsets.only(top: 8),
      child: Row(
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: const BoxDecoration(
              color: Colors.red,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 8),
          Text(
            'Recording... Release to send',
            style: theme.textTheme.bodySmall?.copyWith(
              color: Colors.red,
            ),
          ),
        ],
      ),
    );
  }
}

class CreatePollDialog extends StatefulWidget {
  final Function(String question, List<String> options, bool allowMultiple) onCreatePoll;

  const CreatePollDialog({
    super.key,
    required this.onCreatePoll,
  });

  @override
  State<CreatePollDialog> createState() => _CreatePollDialogState();
}

class _CreatePollDialogState extends State<CreatePollDialog> {
  final _questionController = TextEditingController();
  final List<TextEditingController> _optionControllers = [
    TextEditingController(),
    TextEditingController(),
  ];
  bool _allowMultiple = false;

  @override
  void dispose() {
    _questionController.dispose();
    for (final controller in _optionControllers) {
      controller.dispose();
    }
    super.dispose();
  }

  void _addOption() {
    if (_optionControllers.length < 10) {
      setState(() {
        _optionControllers.add(TextEditingController());
      });
    }
  }

  void _removeOption(int index) {
    if (_optionControllers.length > 2) {
      setState(() {
        _optionControllers[index].dispose();
        _optionControllers.removeAt(index);
      });
    }
  }

  void _createPoll() {
    final question = _questionController.text.trim();
    final options = _optionControllers
        .map((controller) => controller.text.trim())
        .where((text) => text.isNotEmpty)
        .toList();

    if (question.isNotEmpty && options.length >= 2) {
      widget.onCreatePoll(question, options, _allowMultiple);
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return AlertDialog(
      title: const Text('Create Poll'),
      content: SizedBox(
        width: 400,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _questionController,
              decoration: const InputDecoration(
                labelText: 'Question',
                hintText: 'What would you like to ask?',
                border: OutlineInputBorder(),
              ),
              maxLines: 2,
            ),
            const SizedBox(height: 16),
            ...List.generate(_optionControllers.length, (index) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _optionControllers[index],
                        decoration: InputDecoration(
                          labelText: 'Option ${index + 1}',
                          border: const OutlineInputBorder(),
                        ),
                      ),
                    ),
                    if (_optionControllers.length > 2)
                      IconButton(
                        icon: const Icon(Icons.remove_circle),
                        onPressed: () => _removeOption(index),
                      ),
                  ],
                ),
              );
            }),
            if (_optionControllers.length < 10)
              TextButton.icon(
                onPressed: _addOption,
                icon: const Icon(Icons.add),
                label: const Text('Add Option'),
              ),
            const SizedBox(height: 16),
            CheckboxListTile(
              title: const Text('Allow multiple votes'),
              value: _allowMultiple,
              onChanged: (value) {
                setState(() {
                  _allowMultiple = value ?? false;
                });
              },
              controlAffinity: ListTileControlAffinity.leading,
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: _createPoll,
          child: const Text('Create Poll'),
        ),
      ],
    );
  }
}