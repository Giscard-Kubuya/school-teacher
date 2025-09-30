import 'package:flutter/material.dart';
import '../../../core/models/message.dart';

class MessageBubble extends StatelessWidget {
  final Message message;
  final String currentUserId;
  final bool showAvatar;
  final VoidCallback onReply;
  final Function(String) onReact;

  const MessageBubble({
    super.key,
    required this.message,
    required this.currentUserId,
    this.showAvatar = true,
    required this.onReply,
    required this.onReact,
  });

  bool get isFromCurrentUser => message.senderId == currentUserId;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        mainAxisAlignment: isFromCurrentUser
            ? MainAxisAlignment.end
            : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (!isFromCurrentUser) ...[
            _buildAvatar(theme),
            const SizedBox(width: 8),
          ],
          Flexible(
            child: Container(
              constraints: BoxConstraints(
                maxWidth: MediaQuery.of(context).size.width * 0.7,
              ),
              child: Column(
                crossAxisAlignment: isFromCurrentUser
                    ? CrossAxisAlignment.end
                    : CrossAxisAlignment.start,
                children: [
                  if (!isFromCurrentUser && showAvatar)
                    Padding(
                      padding: const EdgeInsets.only(left: 12, bottom: 4),
                      child: Text(
                        message.senderName,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: _getSenderColor(),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  _buildMessageContainer(theme),
                  if (message.hasReactions) _buildReactions(theme),
                  _buildMessageInfo(theme),
                ],
              ),
            ),
          ),
          if (isFromCurrentUser) ...[
            const SizedBox(width: 8),
            _buildAvatar(theme),
          ],
        ],
      ),
    );
  }

  Widget _buildAvatar(ThemeData theme) {
    if (!showAvatar) {
      return const SizedBox(width: 32);
    }

    return CircleAvatar(
      radius: 16,
      backgroundColor: _getSenderColor().withValues(alpha: 0.1),
      child: Text(
        message.senderName.isNotEmpty
            ? message.senderName[0].toUpperCase()
            : '?',
        style: theme.textTheme.bodySmall?.copyWith(
          color: _getSenderColor(),
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  Widget _buildMessageContainer(ThemeData theme) {
    return GestureDetector(
      onLongPress: () => _showMessageOptions(theme),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: _getMessageColor(theme),
          borderRadius: BorderRadius.circular(18).copyWith(
            bottomLeft: Radius.circular(isFromCurrentUser ? 18 : 4),
            bottomRight: Radius.circular(isFromCurrentUser ? 4 : 18),
          ),
          border: message.priority == MessagePriority.high || message.priority == MessagePriority.urgent
              ? Border.all(color: message.priority.color, width: 2)
              : null,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (message.isReply) _buildReplyHeader(theme),
            _buildMessageContent(theme),
            if (message.type != MessageType.text) _buildMessageTypeIndicator(theme),
          ],
        ),
      ),
    );
  }

  Widget _buildReplyHeader(ThemeData theme) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: (isFromCurrentUser
                ? theme.colorScheme.onPrimary
                : theme.colorScheme.surface)
            .withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(8),
        border: Border(
          left: BorderSide(
            color: theme.colorScheme.primary,
            width: 3,
          ),
        ),
      ),
      child: Text(
        'Répondre au message', // TODO: Show actual reply content
        style: theme.textTheme.bodySmall?.copyWith(
          color: isFromCurrentUser
              ? theme.colorScheme.onPrimary
              : theme.colorScheme.onSurface,
          fontStyle: FontStyle.italic,
        ),
      ),
    );
  }

  Widget _buildMessageContent(ThemeData theme) {
    switch (message.type) {
      case MessageType.text:
        return _buildTextContent(theme);
      case MessageType.image:
        return _buildImageContent(theme);
      case MessageType.file:
        return _buildFileContent(theme);
      case MessageType.announcement:
        return _buildAnnouncementContent(theme);
      case MessageType.poll:
        return _buildPollContent(theme);
      case MessageType.system:
        return _buildSystemContent(theme);
      default:
        return _buildTextContent(theme);
    }
  }

  Widget _buildTextContent(ThemeData theme) {
    return Text(
      message.content,
      style: theme.textTheme.bodyMedium?.copyWith(
        color: isFromCurrentUser
            ? theme.colorScheme.onPrimary
            : theme.colorScheme.onSurface,
      ),
    );
  }

  Widget _buildImageContent(ThemeData theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          height: 200,
          width: double.infinity,
          decoration: BoxDecoration(
            color: theme.colorScheme.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(8),
          ),
          child: const Icon(Icons.image, size: 48),
        ),
        if (message.content.isNotEmpty) ...[
          const SizedBox(height: 8),
          _buildTextContent(theme),
        ],
      ],
    );
  }

  Widget _buildFileContent(ThemeData theme) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: (isFromCurrentUser
                ? theme.colorScheme.onPrimary
                : theme.colorScheme.surface)
            .withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          Icon(
            Icons.attach_file,
            color: isFromCurrentUser
                ? theme.colorScheme.onPrimary
                : theme.colorScheme.onSurface,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Pièce jointe',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: isFromCurrentUser
                        ? theme.colorScheme.onPrimary
                        : theme.colorScheme.onSurface,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                if (message.content.isNotEmpty)
                  Text(
                    message.content,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: isFromCurrentUser
                          ? theme.colorScheme.onPrimary.withValues(alpha: 0.8)
                          : theme.colorScheme.onSurface.withValues(alpha: 0.8),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAnnouncementContent(ThemeData theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(
              Icons.campaign,
              color: theme.colorScheme.primary,
              size: 16,
            ),
            const SizedBox(width: 8),
            Text(
              'ANNONCE',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.primary,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.5,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        _buildTextContent(theme),
      ],
    );
  }

  Widget _buildPollContent(ThemeData theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(
              Icons.poll,
              color: theme.colorScheme.primary,
              size: 16,
            ),
            const SizedBox(width: 8),
            Text(
              'SONDAGE',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.primary,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.5,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        _buildTextContent(theme),
        const SizedBox(height: 8),
        // TODO: Add poll options
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(
            'Les options du sondage seraient affichées ici',
            style: theme.textTheme.bodySmall?.copyWith(
              fontStyle: FontStyle.italic,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSystemContent(ThemeData theme) {
    return Row(
      children: [
        Icon(
          Icons.info,
          color: theme.colorScheme.onSurfaceVariant,
          size: 16,
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            message.content,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
              fontStyle: FontStyle.italic,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildMessageTypeIndicator(ThemeData theme) {
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            message.type.icon,
            size: 12,
            color: (isFromCurrentUser
                    ? theme.colorScheme.onPrimary
                    : theme.colorScheme.onSurface)
                .withValues(alpha: 0.7),
          ),
          const SizedBox(width: 4),
          Text(
            message.type.displayName,
            style: theme.textTheme.bodySmall?.copyWith(
              color: (isFromCurrentUser
                      ? theme.colorScheme.onPrimary
                      : theme.colorScheme.onSurface)
                  .withValues(alpha: 0.7),
              fontSize: 10,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildReactions(ThemeData theme) {
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Wrap(
        spacing: 4,
        children: message.reactions.map((reaction) {
          return Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(
              color: theme.colorScheme.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              reaction,
              style: const TextStyle(fontSize: 12),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildMessageInfo(ThemeData theme) {
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            _formatTime(message.createdAt),
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
              fontSize: 10,
            ),
          ),
          if (message.isEdited) ...[
            const SizedBox(width: 4),
            Text(
              '(modifié)',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
                fontSize: 10,
                fontStyle: FontStyle.italic,
              ),
            ),
          ],
          if (isFromCurrentUser) ...[
            const SizedBox(width: 4),
            Icon(
              message.status.icon,
              size: 12,
              color: message.status.color,
            ),
          ],
        ],
      ),
    );
  }

  Color _getMessageColor(ThemeData theme) {
    if (message.type == MessageType.system) {
      return theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.5);
    }

    return isFromCurrentUser
        ? theme.colorScheme.primary
        : theme.colorScheme.surfaceContainerHighest;
  }

  Color _getSenderColor() {
    // Generate a consistent color based on sender name
    final hash = message.senderName.hashCode;
    final colors = [
      const Color(0xFFE57373), // Light Red
      const Color(0xFF64B5F6), // Light Blue
      const Color(0xFF81C784), // Light Green
      const Color(0xFFFFB74D), // Light Orange
      const Color(0xFFBA68C8), // Light Purple
      const Color(0xFF4DB6AC), // Light Teal
      const Color(0xFF7986CB), // Light Indigo
      const Color(0xFFF06292), // Light Pink
    ];
    return colors[hash.abs() % colors.length];
  }

  String _formatTime(DateTime time) {
    final hour = time.hour;
    final minute = time.minute.toString().padLeft(2, '0');
    final period = hour >= 12 ? 'PM' : 'AM';
    final displayHour = hour > 12 ? hour - 12 : (hour == 0 ? 12 : hour);

    return '$displayHour:$minute $period';
  }

  void _showMessageOptions(ThemeData theme) {
    // TODO: Implement message options (reply, react, etc.)
  }
}