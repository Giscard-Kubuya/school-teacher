import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../core/models/message.dart';
import '../../../core/services/realtime_message_service.dart';

class EnhancedMessageBubble extends StatefulWidget {
  final Message message;
  final String currentUserId;
  final bool showAvatar;
  final VoidCallback onReply;
  final Function(String) onReact;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;
  final VoidCallback? onForward;

  const EnhancedMessageBubble({
    super.key,
    required this.message,
    required this.currentUserId,
    this.showAvatar = true,
    required this.onReply,
    required this.onReact,
    this.onEdit,
    this.onDelete,
    this.onForward,
  });

  @override
  State<EnhancedMessageBubble> createState() => _EnhancedMessageBubbleState();
}

class _EnhancedMessageBubbleState extends State<EnhancedMessageBubble>
    with TickerProviderStateMixin {
  bool _showReactions = false;
  late AnimationController _reactionAnimationController;
  late Animation<double> _reactionAnimation;

  final RealtimeMessageService _realtimeService = RealtimeMessageService.instance;

  @override
  void initState() {
    super.initState();
    _reactionAnimationController = AnimationController(
      duration: const Duration(milliseconds: 200),
      vsync: this,
    );
    _reactionAnimation = CurvedAnimation(
      parent: _reactionAnimationController,
      curve: Curves.easeInOut,
    );
  }

  @override
  void dispose() {
    _reactionAnimationController.dispose();
    super.dispose();
  }

  bool get isFromCurrentUser => widget.message.senderId == widget.currentUserId;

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
                  if (!isFromCurrentUser && widget.showAvatar)
                    _buildSenderName(theme),
                  _buildMessageContainer(theme),
                  if (widget.message.hasReactions) _buildReactions(theme),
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
    if (!widget.showAvatar) {
      return const SizedBox(width: 32);
    }

    return GestureDetector(
      onTap: () => _showUserProfile(),
      child: CircleAvatar(
        radius: 16,
        backgroundColor: _getSenderColor().withValues(alpha: 0.1),
        child: Text(
          widget.message.senderName.isNotEmpty
              ? widget.message.senderName[0].toUpperCase()
              : '?',
          style: theme.textTheme.bodySmall?.copyWith(
            color: _getSenderColor(),
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }

  Widget _buildSenderName(ThemeData theme) {
    return Padding(
      padding: const EdgeInsets.only(left: 12, bottom: 4),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            widget.message.senderName,
            style: theme.textTheme.bodySmall?.copyWith(
              color: _getSenderColor(),
              fontWeight: FontWeight.w600,
            ),
          ),
          if (widget.message.senderRole == 'teacher') ...[
            const SizedBox(width: 4),
            Icon(
              Icons.verified,
              size: 12,
              color: theme.colorScheme.primary,
            ),
          ],
          // Online status indicator
          _buildOnlineIndicator(),
        ],
      ),
    );
  }

  Widget _buildOnlineIndicator() {
    final presence = _realtimeService.getUserPresence(widget.message.senderId);
    if (presence?.isOnline != true) return const SizedBox.shrink();

    final theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsets.only(left: 4),
      child: Container(
        width: 6,
        height: 6,
        decoration: BoxDecoration(
          color: theme.colorScheme.primary,
          shape: BoxShape.circle,
        ),
      ),
    );
  }

  Widget _buildMessageContainer(ThemeData theme) {
    return GestureDetector(
      onLongPress: () => _showMessageOptions(theme),
      onDoubleTap: () => _quickReact('❤️'),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: _getMessageColor(theme),
          borderRadius: BorderRadius.circular(18).copyWith(
            bottomLeft: Radius.circular(isFromCurrentUser ? 18 : 4),
            bottomRight: Radius.circular(isFromCurrentUser ? 4 : 18),
          ),
          border: _getBorder(theme),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.05),
              blurRadius: 4,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (widget.message.isReply) _buildReplyHeader(theme),
            _buildMessageContent(theme),
            if (widget.message.type != MessageType.text)
              _buildMessageTypeIndicator(theme),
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
    switch (widget.message.type) {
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
    return SelectableText(
      widget.message.content,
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
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: Container(
            height: 200,
            width: double.infinity,
            decoration: BoxDecoration(
              color: theme.colorScheme.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.image, size: 48, color: theme.colorScheme.onSurfaceVariant),
                  const SizedBox(height: 8),
                  Text('Aperçu d\'image bientôt disponible', style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  )),
                ],
              ),
            ),
          ),
        ),
        if (widget.message.content.isNotEmpty) ...[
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
                if (widget.message.content.isNotEmpty)
                  Text(
                    widget.message.content,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: isFromCurrentUser
                          ? theme.colorScheme.onPrimary.withValues(alpha: 0.8)
                          : theme.colorScheme.onSurface.withValues(alpha: 0.8),
                    ),
                  ),
              ],
            ),
          ),
          IconButton(
            icon: Icon(
              Icons.download,
              color: isFromCurrentUser
                  ? theme.colorScheme.onPrimary
                  : theme.colorScheme.onSurface,
            ),
            onPressed: () {
              // TODO: Implement file download
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Téléchargement de fichier bientôt disponible')),
              );
            },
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
            widget.message.content,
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
            widget.message.type.icon,
            size: 12,
            color: (isFromCurrentUser
                    ? theme.colorScheme.onPrimary
                    : theme.colorScheme.onSurface)
                .withValues(alpha: 0.7),
          ),
          const SizedBox(width: 4),
          Text(
            widget.message.type.displayName,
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
    if (widget.message.reactions.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Wrap(
        spacing: 4,
        children: widget.message.reactions.map((reaction) {
          return GestureDetector(
            onTap: () => _quickReact(reaction),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: theme.colorScheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: theme.colorScheme.outline.withValues(alpha: 0.3),
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    reaction,
                    style: const TextStyle(fontSize: 14),
                  ),
                  const SizedBox(width: 4),
                  Text(
                    '1', // TODO: Show actual reaction count
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                      fontSize: 10,
                    ),
                  ),
                ],
              ),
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
            _formatTime(widget.message.createdAt),
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
              fontSize: 10,
            ),
          ),
          if (widget.message.isEdited) ...[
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
            _buildMessageStatusIcon(theme),
          ],
        ],
      ),
    );
  }

  Widget _buildMessageStatusIcon(ThemeData theme) {
    final status = _realtimeService.getMessageStatus(widget.message.id) ??
                   widget.message.status;

    return Icon(
      status.icon,
      size: 12,
      color: status.color,
    );
  }

  Border? _getBorder(ThemeData theme) {
    if (widget.message.priority == MessagePriority.high ||
        widget.message.priority == MessagePriority.urgent) {
      return Border.all(
        color: widget.message.priority.color,
        width: 2,
      );
    }
    return null;
  }

  Color _getMessageColor(ThemeData theme) {
    if (widget.message.type == MessageType.system) {
      return theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.5);
    }

    return isFromCurrentUser
        ? theme.colorScheme.primary
        : theme.colorScheme.surfaceContainerHighest;
  }

  Color _getSenderColor() {
    final hash = widget.message.senderName.hashCode;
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
    HapticFeedback.lightImpact();

    showModalBottomSheet(
      context: context,
      builder: (context) => _buildMessageOptionsSheet(theme),
    );
  }

  Widget _buildMessageOptionsSheet(ThemeData theme) {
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
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _buildQuickReaction('👍'),
              _buildQuickReaction('❤️'),
              _buildQuickReaction('😂'),
              _buildQuickReaction('😮'),
              _buildQuickReaction('😢'),
              _buildQuickReaction('😡'),
              IconButton(
                icon: const Icon(Icons.add_reaction),
                onPressed: () {
                  Navigator.pop(context);
                  _showEmojiPicker();
                },
              ),
            ],
          ),
          const SizedBox(height: 16),
          _buildActionTile(Icons.reply, 'Répondre', widget.onReply),
          if (isFromCurrentUser && widget.onEdit != null)
            _buildActionTile(Icons.edit, 'Modifier', widget.onEdit!),
          _buildActionTile(Icons.copy, 'Copier', () => _copyMessage()),
          if (widget.onForward != null)
            _buildActionTile(Icons.forward, 'Transférer', widget.onForward!),
          if (isFromCurrentUser && widget.onDelete != null)
            _buildActionTile(
              Icons.delete,
              'Supprimer',
              widget.onDelete!,
              color: Colors.red,
            ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }

  Widget _buildQuickReaction(String emoji) {
    final theme = Theme.of(context);

    return GestureDetector(
      onTap: () {
        Navigator.pop(context);
        _quickReact(emoji);
      },
      child: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: theme.colorScheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          emoji,
          style: const TextStyle(fontSize: 24),
        ),
      ),
    );
  }

  Widget _buildActionTile(IconData icon, String label, VoidCallback onTap, {Color? color}) {
    return ListTile(
      leading: Icon(icon, color: color),
      title: Text(label, style: TextStyle(color: color)),
      onTap: () {
        Navigator.pop(context);
        onTap();
      },
    );
  }

  void _quickReact(String emoji) {
    HapticFeedback.lightImpact();
    widget.onReact(emoji);
    _realtimeService.addReaction(widget.message.id, emoji);
  }

  void _copyMessage() {
    Clipboard.setData(ClipboardData(text: widget.message.content));
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Message copié dans le presse-papiers')),
    );
  }

  void _showUserProfile() {
    // TODO: Implement user profile view
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Profil utilisateur bientôt disponible')),
    );
  }

  void _showEmojiPicker() {
    // TODO: Implement emoji picker
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Sélecteur d\'emojis bientôt disponible')),
    );
  }
}