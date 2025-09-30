import 'package:flutter/material.dart';
import '../../../core/models/document.dart';
import '../../../core/models/course.dart';
import '../../../core/models/currency.dart';
import 'document_context_menu.dart';

class DocumentListView extends StatelessWidget {
  final List<Document> documents;
  final List<Course> courses;
  final List<DocumentFolder> folders;
  final Function(Document) onDocumentTap;
  final Function(Document)? onDocumentLongPress;
  final VoidCallback onRefresh;

  const DocumentListView({
    Key? key,
    required this.documents,
    required this.courses,
    required this.folders,
    required this.onDocumentTap,
    this.onDocumentLongPress,
    required this.onRefresh,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    if (documents.isEmpty) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.description, size: 64, color: Colors.grey),
            SizedBox(height: 16),
            Text(
              'No documents found',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            SizedBox(height: 8),
            Text(
              'Create or upload your first document',
              style: TextStyle(color: Colors.grey),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: documents.length,
      itemBuilder: (context, index) {
        final document = documents[index];
        return DocumentCard(
          document: document,
          courses: courses,
          folders: folders,
          onTap: () => onDocumentTap(document),
          onLongPress: onDocumentLongPress != null
              ? () => onDocumentLongPress!(document)
              : null,
          onRefresh: onRefresh,
        );
      },
    );
  }
}

class DocumentCard extends StatelessWidget {
  final Document document;
  final List<Course> courses;
  final List<DocumentFolder> folders;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;
  final VoidCallback onRefresh;

  const DocumentCard({
    Key? key,
    required this.document,
    required this.courses,
    required this.folders,
    required this.onTap,
    this.onLongPress,
    required this.onRefresh,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: InkWell(
        onTap: onTap,
        onLongPress: onLongPress,
        borderRadius: BorderRadius.circular(8),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    _getDocumentIcon(document.type),
                    color: _getDocumentColor(document.type),
                    size: 24,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          document.title,
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        if (document.description != null)
                          Text(
                            document.description!,
                            style: TextStyle(
                              color: Colors.grey[600],
                              fontSize: 14,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                      ],
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      _buildStatusChip(document.publicationStatus),
                      const SizedBox(height: 4),
                      _buildAccessLevelChip(document.accessLevel),
                    ],
                  ),
                  DocumentContextMenu(
                    document: document,
                    courses: courses,
                    folders: folders,
                    onRefresh: onRefresh,
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Icon(Icons.category, size: 16, color: Colors.grey[600]),
                  const SizedBox(width: 4),
                  Text(
                    document.categoryDisplayName,
                    style: TextStyle(
                      color: Colors.grey[600],
                      fontSize: 12,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Icon(Icons.visibility, size: 16, color: Colors.grey[600]),
                  const SizedBox(width: 4),
                  Text(
                    '${document.viewCount}',
                    style: TextStyle(
                      color: Colors.grey[600],
                      fontSize: 12,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Icon(Icons.download, size: 16, color: Colors.grey[600]),
                  const SizedBox(width: 4),
                  Text(
                    '${document.downloadCount}',
                    style: TextStyle(
                      color: Colors.grey[600],
                      fontSize: 12,
                    ),
                  ),
                  if (document.hasPayment) ...[
                    const SizedBox(width: 16),
                    Icon(Icons.attach_money, size: 16, color: Colors.green[600]),
                    const SizedBox(width: 4),
                    Text(
                      _formatPayment(document.paymentAmount, document.paymentCurrency),
                      style: TextStyle(
                        color: Colors.green[600],
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                  const Spacer(),
                  Text(
                    _formatDate(document.updatedAt),
                    style: TextStyle(
                      color: Colors.grey[600],
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
              if (document.hasRestrictions) ...[
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.orange[100],
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.security, size: 16, color: Colors.orange[800]),
                      const SizedBox(width: 4),
                      Text(
                        'Access Restricted',
                        style: TextStyle(
                          color: Colors.orange[800],
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  IconData _getDocumentIcon(DocumentType type) {
    switch (type) {
      case DocumentType.syllabus:
        return Icons.book;
      case DocumentType.questionnaire:
        return Icons.quiz;
      case DocumentType.exam:
        return Icons.assignment;
      case DocumentType.general:
        return Icons.description;
    }
  }

  Color _getDocumentColor(DocumentType type) {
    switch (type) {
      case DocumentType.syllabus:
        return Colors.blue;
      case DocumentType.questionnaire:
        return Colors.purple;
      case DocumentType.exam:
        return Colors.red;
      case DocumentType.general:
        return Colors.grey;
    }
  }

  Widget _buildStatusChip(PublicationStatus status) {
    Color color;
    IconData icon;
    String label;

    switch (status) {
      case PublicationStatus.draft:
        color = Colors.grey;
        icon = Icons.edit;
        label = 'Draft';
        break;
      case PublicationStatus.published:
        color = Colors.green;
        icon = Icons.publish;
        label = 'Published';
        break;
      case PublicationStatus.archived:
        color = Colors.orange;
        icon = Icons.archive;
        label = 'Archived';
        break;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: color),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: 10,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAccessLevelChip(AccessLevel accessLevel) {
    Color color;
    IconData icon;
    String label;

    switch (accessLevel) {
      case AccessLevel.public:
        color = Colors.green;
        icon = Icons.public;
        label = 'Public';
        break;
      case AccessLevel.restricted:
        color = Colors.orange;
        icon = Icons.lock_outline;
        label = 'Restricted';
        break;
      case AccessLevel.private:
        color = Colors.red;
        icon = Icons.lock;
        label = 'Private';
        break;
      case AccessLevel.premium:
        color = Colors.purple;
        icon = Icons.star;
        label = 'Premium';
        break;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: color),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: 10,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  String _formatDate(DateTime date) {
    final now = DateTime.now();
    final difference = now.difference(date);

    if (difference.inDays == 0) {
      return 'Today';
    } else if (difference.inDays == 1) {
      return 'Yesterday';
    } else if (difference.inDays < 7) {
      return '${difference.inDays} days ago';
    } else {
      return '${date.day}/${date.month}/${date.year}';
    }
  }

  String _formatPayment(double? amount, String? currencyCode) {
    if (amount == null || currencyCode == null) return '';

    final currency = CommonCurrencies.findByCode(currencyCode) ?? CommonCurrencies.usd;
    return '${currency.symbol}${amount.toStringAsFixed(2)}';
  }
}