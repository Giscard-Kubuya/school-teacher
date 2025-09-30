import 'package:flutter/material.dart';
import '../../../core/models/document.dart';

class FolderListView extends StatelessWidget {
  final List<DocumentFolder> folders;
  final Function(String) onFolderTap;
  final Function(DocumentFolder)? onFolderLongPress;

  const FolderListView({
    super.key,
    required this.folders,
    required this.onFolderTap,
    this.onFolderLongPress,
  });

  @override
  Widget build(BuildContext context) {
    if (folders.isEmpty) {
      return const SizedBox.shrink();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.all(16),
          child: Text(
            'Folders',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        SizedBox(
          height: 120,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: folders.length,
            itemBuilder: (context, index) {
              final folder = folders[index];
              return FolderCard(
                folder: folder,
                onTap: () => onFolderTap(folder.id),
                onLongPress: onFolderLongPress != null
                    ? () => onFolderLongPress!(folder)
                    : null,
              );
            },
          ),
        ),
        const Divider(),
      ],
    );
  }
}

class FolderCard extends StatelessWidget {
  final DocumentFolder folder;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;

  const FolderCard({
    super.key,
    required this.folder,
    required this.onTap,
    this.onLongPress,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 100,
      margin: const EdgeInsets.only(right: 16),
      child: InkWell(
        onTap: onTap,
        onLongPress: onLongPress,
        borderRadius: BorderRadius.circular(12),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 60,
              height: 60,
              decoration: BoxDecoration(
                color: _getFolderColor(folder.color).withOpacity(0.2),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: _getFolderColor(folder.color),
                  width: 2,
                ),
              ),
              child: Icon(
                Icons.folder,
                size: 32,
                color: _getFolderColor(folder.color),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              folder.name,
              style: const TextStyle(
                fontWeight: FontWeight.w500,
                fontSize: 12,
              ),
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 4),
            Text(
              '${folder.documentCount} docs',
              style: TextStyle(
                color: Colors.grey[600],
                fontSize: 10,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Color _getFolderColor(FolderColor color) {
    switch (color) {
      case FolderColor.blue:
        return Colors.blue;
      case FolderColor.green:
        return Colors.green;
      case FolderColor.orange:
        return Colors.orange;
      case FolderColor.red:
        return Colors.red;
      case FolderColor.purple:
        return Colors.purple;
      case FolderColor.gray:
        return Colors.grey;
    }
  }
}