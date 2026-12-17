import 'package:flutter/material.dart';

import '../../core/format.dart';
import '../../core/theme.dart';
import 'community_data.dart';

class UserAvatar extends StatelessWidget {
  final Author author;
  final double radius;
  const UserAvatar({super.key, required this.author, this.radius = 20});

  @override
  Widget build(BuildContext context) => CircleAvatar(
    radius: radius,
    backgroundColor: AppColors.primary.withValues(alpha: 0.15),
    foregroundImage: author.avatarUrl != null
        ? NetworkImage(author.avatarUrl!)
        : null,
    child: Text(
      author.name[0].toUpperCase(),
      style: const TextStyle(
        color: AppColors.primary,
        fontWeight: FontWeight.w700,
      ),
    ),
  );
}

class AuthorLine extends StatelessWidget {
  final Author author;
  final DateTime date;
  const AuthorLine({super.key, required this.author, required this.date});

  @override
  Widget build(BuildContext context) {
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;
    return Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 8,
      children: [
        Text(author.name, style: const TextStyle(fontWeight: FontWeight.w700)),
        if (author.isAdmin)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            decoration: BoxDecoration(
              gradient: AppColors.gradient,
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Text(
              'Admin',
              style: TextStyle(
                color: Colors.white,
                fontSize: 11,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        Text(timeAgo(date), style: TextStyle(color: muted, fontSize: 12.5)),
      ],
    );
  }
}

class StatusBadge extends StatelessWidget {
  final String text;
  final Color color;
  const StatusBadge({super.key, required this.text, required this.color});

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
    decoration: BoxDecoration(
      color: color.withValues(alpha: 0.14),
      borderRadius: BorderRadius.circular(20),
    ),
    child: Text(
      text,
      style: TextStyle(color: color, fontWeight: FontWeight.w700, fontSize: 12),
    ),
  );
}
