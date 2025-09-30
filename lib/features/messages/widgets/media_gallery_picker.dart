import 'package:flutter/material.dart';
import 'dart:io';
import '../../../core/services/media_picker_service.dart';
import 'media_viewer.dart';

class MediaGalleryPicker extends StatefulWidget {
  final Function(List<File>) onMediaSelected;
  final bool allowMultiple;
  final int maxSelection;
  final List<MediaType> allowedTypes;

  const MediaGalleryPicker({
    super.key,
    required this.onMediaSelected,
    this.allowMultiple = true,
    this.maxSelection = 10,
    this.allowedTypes = const [
      MediaType.image,
      MediaType.video,
      MediaType.audio,
      MediaType.document,
    ],
  });

  @override
  State<MediaGalleryPicker> createState() => _MediaGalleryPickerState();
}

class _MediaGalleryPickerState extends State<MediaGalleryPicker>
    with TickerProviderStateMixin {
  final MediaPickerService _mediaService = MediaPickerService.instance;
  late TabController _tabController;

  List<File> _selectedFiles = [];
  List<File> _recentFiles = [];
  bool _isLoading = false;

  final List<String> _tabLabels = ['Camera', 'Gallery', 'Files', 'Recent'];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: _tabLabels.length, vsync: this);
    _loadRecentFiles();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadRecentFiles() async {
    // TODO: Load recent files from app storage
    // For now, we'll simulate some recent files
    setState(() {
      _isLoading = true;
    });

    await Future.delayed(const Duration(milliseconds: 500));

    setState(() {
      _recentFiles = []; // Placeholder
      _isLoading = false;
    });
  }

  void _toggleFileSelection(File file) {
    setState(() {
      if (_selectedFiles.contains(file)) {
        _selectedFiles.remove(file);
      } else {
        if (!widget.allowMultiple) {
          _selectedFiles.clear();
        }
        if (_selectedFiles.length < widget.maxSelection) {
          _selectedFiles.add(file);
        }
      }
    });
  }

  void _confirmSelection() {
    if (_selectedFiles.isNotEmpty) {
      widget.onMediaSelected(_selectedFiles);
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text('Select Media'),
        bottom: TabBar(
          controller: _tabController,
          tabs: _tabLabels.map((label) => Tab(text: label)).toList(),
        ),
        actions: [
          if (_selectedFiles.isNotEmpty)
            TextButton(
              onPressed: _confirmSelection,
              child: Text(
                'Done (${_selectedFiles.length})',
                style: TextStyle(color: theme.colorScheme.primary),
              ),
            ),
        ],
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildCameraTab(),
          _buildGalleryTab(),
          _buildFilesTab(),
          _buildRecentTab(),
        ],
      ),
    );
  }

  Widget _buildCameraTab() {
    return Container(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          // Take Photo
          _buildCameraOption(
            icon: Icons.camera_alt,
            title: 'Take Photo',
            subtitle: 'Capture a new photo',
            onTap: _takePhoto,
          ),
          const SizedBox(height: 16),

          // Record Video
          _buildCameraOption(
            icon: Icons.videocam,
            title: 'Record Video',
            subtitle: 'Record a new video',
            onTap: _recordVideo,
          ),
          const SizedBox(height: 16),

          // Record Audio
          if (widget.allowedTypes.contains(MediaType.audio))
            _buildCameraOption(
              icon: Icons.mic,
              title: 'Record Audio',
              subtitle: 'Record voice message',
              onTap: _recordAudio,
            ),
        ],
      ),
    );
  }

  Widget _buildCameraOption({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return Card(
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: Theme.of(context).colorScheme.primary,
          child: Icon(icon, color: Colors.white),
        ),
        title: Text(title),
        subtitle: Text(subtitle),
        trailing: const Icon(Icons.arrow_forward_ios),
        onTap: onTap,
      ),
    );
  }

  Widget _buildGalleryTab() {
    return Container(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          // Quick actions
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: _pickImages,
                  icon: const Icon(Icons.photo_library),
                  label: const Text('Pick Images'),
                ),
              ),
              const SizedBox(width: 8),
              if (widget.allowedTypes.contains(MediaType.video))
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: _pickVideos,
                    icon: const Icon(Icons.video_library),
                    label: const Text('Pick Videos'),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 16),

          // Gallery grid placeholder
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                color: Colors.grey.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.photo_library,
                      size: 64,
                      color: Colors.grey.withValues(alpha: 0.5),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Gallery Preview',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: Colors.grey.withValues(alpha: 0.7),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Use the buttons above to pick media\nor implement gallery grid here',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: Colors.grey.withValues(alpha: 0.6),
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilesTab() {
    return Container(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          // File type options
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _buildFileTypeChip('Documents', Icons.description, _pickDocuments),
              _buildFileTypeChip('Spreadsheets', Icons.table_chart, _pickSpreadsheets),
              _buildFileTypeChip('Presentations', Icons.slideshow, _pickPresentations),
              _buildFileTypeChip('All Files', Icons.folder, _pickAllFiles),
            ],
          ),
          const SizedBox(height: 24),

          // File browser placeholder
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                color: Colors.grey.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.folder_open,
                      size: 64,
                      color: Colors.grey.withValues(alpha: 0.5),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'File Browser',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: Colors.grey.withValues(alpha: 0.7),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Use the chips above to pick specific file types',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: Colors.grey.withValues(alpha: 0.6),
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFileTypeChip(String label, IconData icon, VoidCallback onTap) {
    return ActionChip(
      avatar: Icon(icon, size: 18),
      label: Text(label),
      onPressed: onTap,
    );
  }

  Widget _buildRecentTab() {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_recentFiles.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.history,
              size: 64,
              color: Colors.grey.withValues(alpha: 0.5),
            ),
            const SizedBox(height: 16),
            Text(
              'No Recent Files',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                color: Colors.grey.withValues(alpha: 0.7),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Files you\'ve recently shared will appear here',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Colors.grey.withValues(alpha: 0.6),
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      );
    }

    return GridView.builder(
      padding: const EdgeInsets.all(16),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        crossAxisSpacing: 8,
        mainAxisSpacing: 8,
      ),
      itemCount: _recentFiles.length,
      itemBuilder: (context, index) {
        final file = _recentFiles[index];
        final isSelected = _selectedFiles.contains(file);

        return GestureDetector(
          onTap: () => _toggleFileSelection(file),
          child: Stack(
            children: [
              Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(8),
                  border: isSelected
                      ? Border.all(
                          color: Theme.of(context).colorScheme.primary,
                          width: 2,
                        )
                      : null,
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: _buildFileThumbnail(file),
                ),
              ),
              if (isSelected)
                Positioned(
                  top: 4,
                  right: 4,
                  child: Container(
                    width: 24,
                    height: 24,
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.primary,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.check,
                      color: Colors.white,
                      size: 16,
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildFileThumbnail(File file) {
    final extension = file.path.split('.').last.toLowerCase();

    if (['jpg', 'jpeg', 'png', 'gif', 'bmp', 'webp'].contains(extension)) {
      return Image.file(
        file,
        fit: BoxFit.cover,
        width: double.infinity,
        height: double.infinity,
      );
    }

    // For non-image files, show an icon
    IconData icon;
    Color color;

    if (['mp4', 'avi', 'mov', 'wmv', 'flv', 'webm'].contains(extension)) {
      icon = Icons.video_file;
      color = Colors.red;
    } else if (['mp3', 'wav', 'aac', 'flac', 'm4a'].contains(extension)) {
      icon = Icons.audio_file;
      color = Colors.purple;
    } else if (['pdf'].contains(extension)) {
      icon = Icons.picture_as_pdf;
      color = Colors.red;
    } else if (['doc', 'docx'].contains(extension)) {
      icon = Icons.description;
      color = Colors.blue;
    } else {
      icon = Icons.insert_drive_file;
      color = Colors.grey;
    }

    return Container(
      color: color.withValues(alpha: 0.1),
      child: Center(
        child: Icon(
          icon,
          size: 40,
          color: color,
        ),
      ),
    );
  }

  // Camera actions
  Future<void> _takePhoto() async {
    try {
      final file = await _mediaService.pickImage(source: ImageSource.camera);
      if (file != null) {
        _toggleFileSelection(file);
      }
    } catch (e) {
      _showError('Failed to take photo: $e');
    }
  }

  Future<void> _recordVideo() async {
    try {
      final file = await _mediaService.pickVideo(source: VideoSource.camera);
      if (file != null) {
        _toggleFileSelection(file);
      }
    } catch (e) {
      _showError('Failed to record video: $e');
    }
  }

  Future<void> _recordAudio() async {
    try {
      final file = await _mediaService.pickAudio();
      if (file != null) {
        _toggleFileSelection(file);
      }
    } catch (e) {
      _showError('Failed to record audio: $e');
    }
  }

  // Gallery actions
  Future<void> _pickImages() async {
    try {
      if (widget.allowMultiple) {
        final files = await _mediaService.pickMultipleImages(
          maxImages: widget.maxSelection,
        );
        for (final file in files) {
          _toggleFileSelection(file);
        }
      } else {
        final file = await _mediaService.pickImage();
        if (file != null) {
          _toggleFileSelection(file);
        }
      }
    } catch (e) {
      _showError('Failed to pick images: $e');
    }
  }

  Future<void> _pickVideos() async {
    try {
      final file = await _mediaService.pickVideo();
      if (file != null) {
        _toggleFileSelection(file);
      }
    } catch (e) {
      _showError('Failed to pick video: $e');
    }
  }

  // File actions
  Future<void> _pickDocuments() async {
    try {
      final files = await _mediaService.pickFiles(
        allowedExtensions: ['pdf', 'doc', 'docx', 'txt', 'rtf'],
        type: FileType.document,
        allowMultiple: widget.allowMultiple,
      );
      for (final file in files) {
        _toggleFileSelection(file);
      }
    } catch (e) {
      _showError('Failed to pick documents: $e');
    }
  }

  Future<void> _pickSpreadsheets() async {
    try {
      final files = await _mediaService.pickFiles(
        allowedExtensions: ['xls', 'xlsx', 'csv'],
        allowMultiple: widget.allowMultiple,
      );
      for (final file in files) {
        _toggleFileSelection(file);
      }
    } catch (e) {
      _showError('Failed to pick spreadsheets: $e');
    }
  }

  Future<void> _pickPresentations() async {
    try {
      final files = await _mediaService.pickFiles(
        allowedExtensions: ['ppt', 'pptx'],
        allowMultiple: widget.allowMultiple,
      );
      for (final file in files) {
        _toggleFileSelection(file);
      }
    } catch (e) {
      _showError('Failed to pick presentations: $e');
    }
  }

  Future<void> _pickAllFiles() async {
    try {
      final files = await _mediaService.pickFiles(
        type: FileType.any,
        allowMultiple: widget.allowMultiple,
      );
      for (final file in files) {
        _toggleFileSelection(file);
      }
    } catch (e) {
      _showError('Failed to pick files: $e');
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
      ),
    );
  }
}