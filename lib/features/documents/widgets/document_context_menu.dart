import 'package:flutter/material.dart';
import '../../../core/models/document.dart';
import '../../../core/models/course.dart';
import '../../../core/services/document_service.dart';
import 'document_edit_dialog.dart';
import 'folder_move_dialog.dart';

class DocumentContextMenu extends StatelessWidget {
  final Document document;
  final List<Course> courses;
  final List<DocumentFolder> folders;
  final VoidCallback onRefresh;

  const DocumentContextMenu({
    super.key,
    required this.document,
    required this.courses,
    required this.folders,
    required this.onRefresh,
  });

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<String>(
      icon: const Icon(Icons.more_vert),
      onSelected: (value) => _handleMenuAction(context, value),
      itemBuilder: (context) => [
        const PopupMenuItem(
          value: 'view',
          child: ListTile(
            leading: Icon(Icons.visibility),
            title: Text('Voir'),
            contentPadding: EdgeInsets.zero,
          ),
        ),
        const PopupMenuItem(
          value: 'edit',
          child: ListTile(
            leading: Icon(Icons.edit),
            title: Text('Modifier'),
            contentPadding: EdgeInsets.zero,
          ),
        ),
        const PopupMenuItem(
          value: 'duplicate',
          child: ListTile(
            leading: Icon(Icons.copy),
            title: Text('Dupliquer'),
            contentPadding: EdgeInsets.zero,
          ),
        ),
        const PopupMenuDivider(),
        const PopupMenuItem(
          value: 'move',
          child: ListTile(
            leading: Icon(Icons.drive_file_move),
            title: Text('Déplacer vers Dossier'),
            contentPadding: EdgeInsets.zero,
          ),
        ),
        const PopupMenuItem(
          value: 'download',
          child: ListTile(
            leading: Icon(Icons.download),
            title: Text('Télécharger'),
            contentPadding: EdgeInsets.zero,
          ),
        ),
        const PopupMenuDivider(),
        if (document.publicationStatus == PublicationStatus.draft)
          const PopupMenuItem(
            value: 'publish',
            child: ListTile(
              leading: Icon(Icons.publish, color: Colors.green),
              title: Text('Publier'),
              contentPadding: EdgeInsets.zero,
            ),
          ),
        if (document.publicationStatus == PublicationStatus.published)
          const PopupMenuItem(
            value: 'unpublish',
            child: ListTile(
              leading: Icon(Icons.cancel, color: Colors.orange),
              title: Text('Dépublier'),
              contentPadding: EdgeInsets.zero,
            ),
          ),
        if (document.publicationStatus != PublicationStatus.archived)
          const PopupMenuItem(
            value: 'archive',
            child: ListTile(
              leading: Icon(Icons.archive, color: Colors.blue),
              title: Text('Archiver'),
              contentPadding: EdgeInsets.zero,
            ),
          ),
        const PopupMenuDivider(),
        PopupMenuItem(
          value: 'delete',
          enabled: document.downloadCount == 0 && !document.hasPayment,
          child: ListTile(
            leading: Icon(
              Icons.delete,
              color: (document.downloadCount == 0 && !document.hasPayment)
                  ? Colors.red
                  : Colors.grey,
            ),
            title: Text(
              'Supprimer',
              style: TextStyle(
                color: (document.downloadCount == 0 && !document.hasPayment)
                    ? Colors.red
                    : Colors.grey,
              ),
            ),
            contentPadding: EdgeInsets.zero,
          ),
        ),
      ],
    );
  }

  Future<void> _handleMenuAction(BuildContext context, String action) async {
    final documentService = DocumentService.instance;

    try {
      switch (action) {
        case 'view':
          await _viewDocument(context);
          break;

        case 'edit':
          await _editDocument(context);
          break;

        case 'duplicate':
          await _duplicateDocument(context, documentService);
          break;

        case 'move':
          await _moveDocument(context);
          break;

        case 'download':
          await _downloadDocument(documentService);
          break;

        case 'publish':
          await _publishDocument(context, documentService);
          break;

        case 'unpublish':
          await _unpublishDocument(context, documentService);
          break;

        case 'archive':
          await _archiveDocument(context, documentService);
          break;

        case 'delete':
          await _deleteDocument(context, documentService);
          break;
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erreur: $e')),
        );
      }
    }
  }

  Future<void> _viewDocument(BuildContext context) async {
    await DocumentService.instance.incrementDocumentView(document.id);
    onRefresh();

    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Document visualisé')),
      );
    }
  }

  Future<void> _editDocument(BuildContext context) async {
    showDialog(
      context: context,
      builder: (context) => DocumentEditDialog(
        document: document,
        courses: courses,
        folders: folders,
        onDocumentUpdated: onRefresh,
      ),
    );
  }

  Future<void> _duplicateDocument(BuildContext context, DocumentService documentService) async {
    final controller = TextEditingController(text: '${document.title} (Copy)');

    final newTitle = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Dupliquer Document'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Saisissez un titre pour le document dupliqué:'),
            const SizedBox(height: 16),
            TextField(
              controller: controller,
              decoration: const InputDecoration(
                labelText: 'Titre du Document',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Annuler'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(context).pop(controller.text.trim()),
            child: const Text('Dupliquer'),
          ),
        ],
      ),
    );

    if (newTitle != null && newTitle.isNotEmpty) {
      await documentService.duplicateDocument(document.id, newTitle);
      onRefresh();

      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Document dupliqué avec succès')),
        );
      }
    }
  }

  Future<void> _moveDocument(BuildContext context) async {
    showDialog(
      context: context,
      builder: (context) => FolderMoveDialog(
        document: document,
        folders: folders,
        onMoved: onRefresh,
      ),
    );
  }

  Future<void> _downloadDocument(DocumentService documentService) async {
    await documentService.incrementDocumentDownload(document.id);
    onRefresh();
    // In a real app, implement actual file download logic here
  }

  Future<void> _publishDocument(BuildContext context, DocumentService documentService) async {
    final confirmed = await _showConfirmationDialog(
      context,
      'Publier Document',
      'Êtes-vous sûr de vouloir publier "${document.title}"? Il sera visible aux étudiants.',
    );

    if (confirmed) {
      await documentService.publishDocument(document.id);
      onRefresh();

      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Document publié avec succès')),
        );
      }
    }
  }

  Future<void> _unpublishDocument(BuildContext context, DocumentService documentService) async {
    final confirmed = await _showConfirmationDialog(
      context,
      'Dépublier Document',
      'Êtes-vous sûr de vouloir dépublier "${document.title}"? Il ne sera plus visible aux étudiants.',
    );

    if (confirmed) {
      await documentService.unpublishDocument(document.id);
      onRefresh();

      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Document dépublié avec succès')),
        );
      }
    }
  }

  Future<void> _archiveDocument(BuildContext context, DocumentService documentService) async {
    final confirmed = await _showConfirmationDialog(
      context,
      'Archiver Document',
      'Êtes-vous sûr de vouloir archiver "${document.title}"? Les documents archivés sont masqués de la vue principale.',
    );

    if (confirmed) {
      await documentService.archiveDocument(document.id);
      onRefresh();

      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Document archivé avec succès')),
        );
      }
    }
  }

  Future<void> _deleteDocument(BuildContext context, DocumentService documentService) async {
    final canDelete = await documentService.canDeleteDocument(document.id);

    if (!canDelete) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Impossible de supprimer le document: il a été téléchargé ou a un historique de paiement'),
            backgroundColor: Colors.red,
          ),
        );
      }
      return;
    }

    final confirmed = await _showConfirmationDialog(
      context,
      'Supprimer Document',
      'Êtes-vous sûr de vouloir supprimer définitivement "${document.title}"? Cette action ne peut pas être annulée.',
      isDestructive: true,
    );

    if (confirmed) {
      await documentService.deleteDocument(document.id);
      onRefresh();

      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Document supprimé avec succès')),
        );
      }
    }
  }

  Future<bool> _showConfirmationDialog(
    BuildContext context,
    String title,
    String message, {
    bool isDestructive = false,
  }) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Annuler'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: isDestructive
                ? ElevatedButton.styleFrom(backgroundColor: Colors.red)
                : null,
            child: Text(
              isDestructive ? 'Supprimer' : 'Confirmer',
              style: TextStyle(
                color: isDestructive ? Colors.white : null,
              ),
            ),
          ),
        ],
      ),
    );

    return result ?? false;
  }
}