import 'dart:async';
import 'dart:io';
import '../models/message.dart';
import 'message_service.dart';

class FileSharingService {
  static final FileSharingService _instance = FileSharingService._internal();
  factory FileSharingService() => _instance;
  FileSharingService._internal();

  static FileSharingService get instance => _instance;

  final MessageService _messageService = MessageService.instance;

  // File upload progress tracking
  final Map<String, FileUploadProgress> _uploadProgress = {};
  final StreamController<FileUploadProgress> _uploadProgressController =
      StreamController<FileUploadProgress>.broadcast();

  // File download progress tracking
  final Map<String, FileDownloadProgress> _downloadProgress = {};
  final StreamController<FileDownloadProgress> _downloadProgressController =
      StreamController<FileDownloadProgress>.broadcast();

  // Supported file types
  static const Map<String, List<String>> supportedFileTypes = {
    'images': ['jpg', 'jpeg', 'png', 'gif', 'webp', 'bmp'],
    'documents': ['pdf', 'doc', 'docx', 'txt', 'rtf', 'odt'],
    'spreadsheets': ['xls', 'xlsx', 'csv', 'ods'],
    'presentations': ['ppt', 'pptx', 'odp'],
    'audio': ['mp3', 'wav', 'aac', 'flac', 'm4a'],
    'video': ['mp4', 'avi', 'mov', 'wmv', 'flv', 'webm'],
    'archives': ['zip', 'rar', '7z', 'tar', 'gz'],
    'code': ['dart', 'js', 'ts', 'py', 'java', 'cpp', 'c', 'html', 'css'],
  };

  // Maximum file size (50MB)
  static const int maxFileSize = 50 * 1024 * 1024;

  // Streams
  Stream<FileUploadProgress> get uploadProgressStream =>
      _uploadProgressController.stream;
  Stream<FileDownloadProgress> get downloadProgressStream =>
      _downloadProgressController.stream;

  // Upload file
  Future<MessageAttachment> uploadFile({
    required String messageId,
    required File file,
    String? customFileName,
    Function(double)? onProgress,
  }) async {
    final fileName = customFileName ?? file.path.split('/').last;
    final fileSize = await file.length();

    // Validate file size
    if (fileSize > maxFileSize) {
      throw FileSharingException(
          'File size exceeds maximum limit of ${_formatFileSize(maxFileSize)}');
    }

    // Validate file type
    final extension = fileName.split('.').last.toLowerCase();
    if (!_isFileTypeSupported(extension)) {
      throw FileSharingException('File type ".$extension" is not supported');
    }

    final uploadId = DateTime.now().millisecondsSinceEpoch.toString();

    try {
      // Create upload progress tracker
      final progress = FileUploadProgress(
        uploadId: uploadId,
        fileName: fileName,
        fileSize: fileSize,
        uploadedBytes: 0,
        status: FileUploadStatus.uploading,
      );

      _uploadProgress[uploadId] = progress;
      _uploadProgressController.add(progress);

      // Simulate file upload process
      final fileUrl = await _simulateFileUpload(file, onProgress: (progress) {
        final updatedProgress = _uploadProgress[uploadId]!.copyWith(
          uploadedBytes: (fileSize * progress).round(),
          progress: progress,
        );
        _uploadProgress[uploadId] = updatedProgress;
        _uploadProgressController.add(updatedProgress);
        onProgress?.call(progress);
      });

      // Generate thumbnail for images and videos
      String? thumbnailUrl;
      if (_isImageFile(extension)) {
        thumbnailUrl = await _generateImageThumbnail(file);
      } else if (_isVideoFile(extension)) {
        thumbnailUrl = await _generateVideoThumbnail(file);
      }

      // Create attachment record
      final attachment = await _messageService.addAttachment(
        messageId: messageId,
        fileName: fileName,
        fileUrl: fileUrl,
        mimeType: _getMimeType(extension),
        fileSize: fileSize,
        thumbnailUrl: thumbnailUrl,
        metadata: {
          'uploadId': uploadId,
          'originalPath': file.path,
          'extension': extension,
          'category': _getFileCategory(extension),
        },
      );

      // Update progress to completed
      final completedProgress = _uploadProgress[uploadId]!.copyWith(
        status: FileUploadStatus.completed,
        fileUrl: fileUrl,
        attachmentId: attachment.id,
      );
      _uploadProgress[uploadId] = completedProgress;
      _uploadProgressController.add(completedProgress);

      return attachment;
    } catch (e) {
      // Update progress to failed
      final failedProgress = _uploadProgress[uploadId]?.copyWith(
        status: FileUploadStatus.failed,
        error: e.toString(),
      );
      if (failedProgress != null) {
        _uploadProgress[uploadId] = failedProgress;
        _uploadProgressController.add(failedProgress);
      }

      rethrow;
    }
  }

  // Download file
  Future<File> downloadFile({
    required MessageAttachment attachment,
    required String downloadPath,
    Function(double)? onProgress,
  }) async {
    final downloadId = DateTime.now().millisecondsSinceEpoch.toString();

    try {
      // Create download progress tracker
      final progress = FileDownloadProgress(
        downloadId: downloadId,
        attachmentId: attachment.id,
        fileName: attachment.fileName,
        fileSize: attachment.fileSize,
        downloadedBytes: 0,
        status: FileDownloadStatus.downloading,
      );

      _downloadProgress[downloadId] = progress;
      _downloadProgressController.add(progress);

      // Simulate file download
      final file = await _simulateFileDownload(
        attachment.fileUrl,
        downloadPath,
        onProgress: (progress) {
          final updatedProgress = _downloadProgress[downloadId]!.copyWith(
            downloadedBytes: (attachment.fileSize * progress).round(),
            progress: progress,
          );
          _downloadProgress[downloadId] = updatedProgress;
          _downloadProgressController.add(updatedProgress);
          onProgress?.call(progress);
        },
      );

      // Update progress to completed
      final completedProgress = _downloadProgress[downloadId]!.copyWith(
        status: FileDownloadStatus.completed,
        filePath: file.path,
      );
      _downloadProgress[downloadId] = completedProgress;
      _downloadProgressController.add(completedProgress);

      return file;
    } catch (e) {
      // Update progress to failed
      final failedProgress = _downloadProgress[downloadId]?.copyWith(
        status: FileDownloadStatus.failed,
        error: e.toString(),
      );
      if (failedProgress != null) {
        _downloadProgress[downloadId] = failedProgress;
        _downloadProgressController.add(failedProgress);
      }

      rethrow;
    }
  }

  // Cancel upload
  void cancelUpload(String uploadId) {
    final progress = _uploadProgress[uploadId];
    if (progress != null && progress.status == FileUploadStatus.uploading) {
      final cancelledProgress = progress.copyWith(
        status: FileUploadStatus.cancelled,
      );
      _uploadProgress[uploadId] = cancelledProgress;
      _uploadProgressController.add(cancelledProgress);
    }
  }

  // Cancel download
  void cancelDownload(String downloadId) {
    final progress = _downloadProgress[downloadId];
    if (progress != null && progress.status == FileDownloadStatus.downloading) {
      final cancelledProgress = progress.copyWith(
        status: FileDownloadStatus.cancelled,
      );
      _downloadProgress[downloadId] = cancelledProgress;
      _downloadProgressController.add(cancelledProgress);
    }
  }

  // Get file icon
  String getFileIcon(String extension) {
    if (_isImageFile(extension)) return 'image';
    if (_isVideoFile(extension)) return 'video';
    if (_isAudioFile(extension)) return 'audio';
    if (_isDocumentFile(extension)) return 'document';
    if (_isSpreadsheetFile(extension)) return 'spreadsheet';
    if (_isPresentationFile(extension)) return 'presentation';
    if (_isArchiveFile(extension)) return 'archive';
    if (_isCodeFile(extension)) return 'code';
    return 'file';
  }

  // Utility methods
  bool _isFileTypeSupported(String extension) {
    return supportedFileTypes.values
        .any((types) => types.contains(extension.toLowerCase()));
  }

  bool _isImageFile(String extension) {
    return supportedFileTypes['images']!.contains(extension.toLowerCase());
  }

  bool _isVideoFile(String extension) {
    return supportedFileTypes['video']!.contains(extension.toLowerCase());
  }

  bool _isAudioFile(String extension) {
    return supportedFileTypes['audio']!.contains(extension.toLowerCase());
  }

  bool _isDocumentFile(String extension) {
    return supportedFileTypes['documents']!.contains(extension.toLowerCase());
  }

  bool _isSpreadsheetFile(String extension) {
    return supportedFileTypes['spreadsheets']!
        .contains(extension.toLowerCase());
  }

  bool _isPresentationFile(String extension) {
    return supportedFileTypes['presentations']!
        .contains(extension.toLowerCase());
  }

  bool _isArchiveFile(String extension) {
    return supportedFileTypes['archives']!.contains(extension.toLowerCase());
  }

  bool _isCodeFile(String extension) {
    return supportedFileTypes['code']!.contains(extension.toLowerCase());
  }

  String _getFileCategory(String extension) {
    for (final entry in supportedFileTypes.entries) {
      if (entry.value.contains(extension.toLowerCase())) {
        return entry.key;
      }
    }
    return 'other';
  }

  String _getMimeType(String extension) {
    switch (extension.toLowerCase()) {
      // Images
      case 'jpg':
      case 'jpeg':
        return 'image/jpeg';
      case 'png':
        return 'image/png';
      case 'gif':
        return 'image/gif';
      case 'webp':
        return 'image/webp';
      case 'bmp':
        return 'image/bmp';

      // Documents
      case 'pdf':
        return 'application/pdf';
      case 'doc':
        return 'application/msword';
      case 'docx':
        return 'application/vnd.openxmlformats-officedocument.wordprocessingml.document';
      case 'txt':
        return 'text/plain';

      // Audio
      case 'mp3':
        return 'audio/mpeg';
      case 'wav':
        return 'audio/wav';
      case 'aac':
        return 'audio/aac';

      // Video
      case 'mp4':
        return 'video/mp4';
      case 'avi':
        return 'video/x-msvideo';
      case 'mov':
        return 'video/quicktime';

      default:
        return 'application/octet-stream';
    }
  }

  String _formatFileSize(int bytes) {
    if (bytes < 1024) return '${bytes}B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)}KB';
    if (bytes < 1024 * 1024 * 1024)
      return '${(bytes / (1024 * 1024)).toStringAsFixed(1)}MB';
    return '${(bytes / (1024 * 1024 * 1024)).toStringAsFixed(1)}GB';
  }

  // Simulated file operations (replace with actual implementation)
  Future<String> _simulateFileUpload(File file,
      {Function(double)? onProgress}) async {
    // Simulate upload with progress
    for (int i = 0; i <= 100; i += 10) {
      await Future.delayed(const Duration(milliseconds: 100));
      onProgress?.call(i / 100);
    }

    // Return simulated file URL
    return 'https://example.com/files/${DateTime.now().millisecondsSinceEpoch}_${file.path.split('/').last}';
  }

  Future<File> _simulateFileDownload(String url, String downloadPath,
      {Function(double)? onProgress}) async {
    // Simulate download with progress
    for (int i = 0; i <= 100; i += 10) {
      await Future.delayed(const Duration(milliseconds: 100));
      onProgress?.call(i / 100);
    }

    // Create a simulated file
    final file = File(downloadPath);
    await file.writeAsString('Simulated file content for $url');
    return file;
  }

  Future<String?> _generateImageThumbnail(File imageFile) async {
    // TODO: Implement actual image thumbnail generation
    await Future.delayed(const Duration(milliseconds: 500));
    return 'https://example.com/thumbnails/${DateTime.now().millisecondsSinceEpoch}_thumb.jpg';
  }

  Future<String?> _generateVideoThumbnail(File videoFile) async {
    // TODO: Implement actual video thumbnail generation
    await Future.delayed(const Duration(milliseconds: 1000));
    return 'https://example.com/thumbnails/${DateTime.now().millisecondsSinceEpoch}_video_thumb.jpg';
  }

  // Cleanup
  void dispose() {
    _uploadProgressController.close();
    _downloadProgressController.close();
  }
}

// Supporting classes
enum FileUploadStatus {
  uploading,
  completed,
  failed,
  cancelled,
}

enum FileDownloadStatus {
  downloading,
  completed,
  failed,
  cancelled,
}

class FileUploadProgress {
  final String uploadId;
  final String fileName;
  final int fileSize;
  final int uploadedBytes;
  final FileUploadStatus status;
  final double progress;
  final String? error;
  final String? fileUrl;
  final String? attachmentId;

  FileUploadProgress({
    required this.uploadId,
    required this.fileName,
    required this.fileSize,
    required this.uploadedBytes,
    required this.status,
    this.error,
    this.fileUrl,
    this.attachmentId,
  }) : progress = fileSize > 0 ? uploadedBytes / fileSize : 0.0;

  FileUploadProgress copyWith({
    String? uploadId,
    String? fileName,
    int? fileSize,
    int? uploadedBytes,
    FileUploadStatus? status,
    String? error,
    String? fileUrl,
    String? attachmentId,
  }) {
    return FileUploadProgress(
      uploadId: uploadId ?? this.uploadId,
      fileName: fileName ?? this.fileName,
      fileSize: fileSize ?? this.fileSize,
      uploadedBytes: uploadedBytes ?? this.uploadedBytes,
      status: status ?? this.status,
      error: error ?? this.error,
      fileUrl: fileUrl ?? this.fileUrl,
      attachmentId: attachmentId ?? this.attachmentId,
    );
  }
}

class FileDownloadProgress {
  final String downloadId;
  final String attachmentId;
  final String fileName;
  final int fileSize;
  final int downloadedBytes;
  final FileDownloadStatus status;
  final double progress;
  final String? error;
  final String? filePath;

  FileDownloadProgress({
    required this.downloadId,
    required this.attachmentId,
    required this.fileName,
    required this.fileSize,
    required this.downloadedBytes,
    required this.status,
    this.error,
    this.filePath,
  }) : progress = fileSize > 0 ? downloadedBytes / fileSize : 0.0;

  FileDownloadProgress copyWith({
    String? downloadId,
    String? attachmentId,
    String? fileName,
    int? fileSize,
    int? downloadedBytes,
    FileDownloadStatus? status,
    String? error,
    String? filePath,
  }) {
    return FileDownloadProgress(
      downloadId: downloadId ?? this.downloadId,
      attachmentId: attachmentId ?? this.attachmentId,
      fileName: fileName ?? this.fileName,
      fileSize: fileSize ?? this.fileSize,
      downloadedBytes: downloadedBytes ?? this.downloadedBytes,
      status: status ?? this.status,
      error: error ?? this.error,
      filePath: filePath ?? this.filePath,
    );
  }
}

class FileSharingException implements Exception {
  final String message;

  FileSharingException(this.message);

  @override
  String toString() => 'FileSharingException: $message';
}
