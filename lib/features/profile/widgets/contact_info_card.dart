import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../core/models/teacher_profile.dart';
import '../../../core/models/teacher_with_profile.dart';

class ContactInfoCard extends StatelessWidget {
  final TeacherWithProfile? teacherWithProfile;
  final TeacherProfile? profile; // Keep for backward compatibility
  final bool showPrivateInfo;

  const ContactInfoCard({
    super.key,
    this.teacherWithProfile,
    this.profile,
    this.showPrivateInfo = false,
  }) : assert(teacherWithProfile != null || profile != null, 'Either teacherWithProfile or profile must be provided');

  Contact get contact {
    if (teacherWithProfile != null) {
      return teacherWithProfile!.contact;
    }
    return profile!.contact;
  }

  bool get showContactInfo {
    if (teacherWithProfile != null) {
      return teacherWithProfile!.showContactInfo;
    }
    return profile!.showContactInfo;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final contactData = contact;

    final contactItems = <ContactItem>[];

    // Add email information
    if (contactData.workEmail?.isNotEmpty == true) {
      contactItems.add(ContactItem(
        icon: Icons.email_outlined,
        label: 'Email professionnel',
        value: contactData.workEmail!,
        type: ContactType.email,
        isPublic: showContactInfo,
      ));
    }

    if (showPrivateInfo && contactData.personalEmail?.isNotEmpty == true &&
        contactData.personalEmail != contactData.workEmail) {
      contactItems.add(ContactItem(
        icon: Icons.email,
        label: 'Email personnel',
        value: contactData.personalEmail!,
        type: ContactType.email,
        isPublic: false,
      ));
    }

    // Add phone information
    if (contactData.workPhone?.isNotEmpty == true) {
      contactItems.add(ContactItem(
        icon: Icons.phone_outlined,
        label: 'Téléphone professionnel',
        value: contactData.workPhone!,
        type: ContactType.phone,
        isPublic: showContactInfo,
      ));
    }

    if (showPrivateInfo && contactData.primaryPhone?.isNotEmpty == true &&
        contactData.primaryPhone != contactData.workPhone) {
      contactItems.add(ContactItem(
        icon: Icons.phone,
        label: 'Téléphone principal',
        value: contactData.primaryPhone!,
        type: ContactType.phone,
        isPublic: false,
      ));
    }

    if (showPrivateInfo && contactData.secondaryPhone?.isNotEmpty == true) {
      contactItems.add(ContactItem(
        icon: Icons.phone_android,
        label: 'Téléphone secondaire',
        value: contactData.secondaryPhone!,
        type: ContactType.phone,
        isPublic: false,
      ));
    }

    // Add professional profiles
    if (contactData.linkedinProfile?.isNotEmpty == true) {
      contactItems.add(ContactItem(
        icon: Icons.business_center,
        label: 'LinkedIn',
        value: contactData.linkedinProfile!,
        type: ContactType.url,
        isPublic: showContactInfo,
      ));
    }

    if (contactData.academicProfile?.isNotEmpty == true) {
      contactItems.add(ContactItem(
        icon: Icons.school,
        label: 'Profil académique',
        value: contactData.academicProfile!,
        type: ContactType.url,
        isPublic: showContactInfo,
      ));
    }

    if (contactData.researchGateProfile?.isNotEmpty == true) {
      contactItems.add(ContactItem(
        icon: Icons.science,
        label: 'ResearchGate',
        value: contactData.researchGateProfile!,
        type: ContactType.url,
        isPublic: showContactInfo,
      ));
    }

    if (contactData.orcidId?.isNotEmpty == true) {
      contactItems.add(ContactItem(
        icon: Icons.fingerprint,
        label: 'ORCID',
        value: contactData.orcidId!,
        type: ContactType.text,
        isPublic: showContactInfo,
      ));
    }

    if (contactItems.isEmpty) {
      return Card(
        elevation: 0,
        color: theme.colorScheme.surfaceContainerHighest,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(
            color: theme.colorScheme.outline.withValues(alpha: 0.2),
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              Icon(
                Icons.contact_page_outlined,
                size: 48,
                color: theme.colorScheme.onSurfaceVariant,
              ),
              const SizedBox(height: 12),
              Text(
                'Aucune information de contact',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Card(
      elevation: 0,
      color: theme.colorScheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: theme.colorScheme.outline.withValues(alpha: 0.2),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.primary.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(
                    Icons.contact_page,
                    color: theme.colorScheme.primary,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                Text(
                  'Contact',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            ...contactItems.map((item) => _buildContactItem(item, theme)),
          ],
        ),
      ),
    );
  }

  Widget _buildContactItem(ContactItem item, ThemeData theme) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          Icon(
            item.icon,
            color: item.isPublic
                ? theme.colorScheme.primary
                : theme.colorScheme.onSurfaceVariant,
            size: 20,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.label,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  item.value,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: item.isPublic
                        ? theme.colorScheme.onSurface
                        : theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (!item.isPublic)
                Icon(
                  Icons.lock,
                  size: 16,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              const SizedBox(width: 8),
              InkWell(
                onTap: () => _copyToClipboard(item.value),
                borderRadius: BorderRadius.circular(20),
                child: Padding(
                  padding: const EdgeInsets.all(8),
                  child: Icon(
                    Icons.copy,
                    size: 16,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _copyToClipboard(String text) {
    Clipboard.setData(ClipboardData(text: text));
  }
}

class ContactItem {
  final IconData icon;
  final String label;
  final String value;
  final ContactType type;
  final bool isPublic;

  const ContactItem({
    required this.icon,
    required this.label,
    required this.value,
    required this.type,
    required this.isPublic,
  });
}

enum ContactType {
  email,
  phone,
  url,
  text,
}