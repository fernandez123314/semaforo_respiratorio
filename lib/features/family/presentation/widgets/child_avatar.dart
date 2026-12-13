import 'dart:io';

import 'package:flutter/material.dart';

import '../../../../core/l10n/l10n_extensions.dart';
import '../../data/models/child_profile.dart';

/// Circular child photo with a polished initials fallback.
///
/// A missing or unreadable file never throws; the fallback keeps the profile
/// usable when a photo was removed outside the application.
class ChildAvatar extends StatelessWidget {
  const ChildAvatar({required this.child, this.size = 56, super.key});

  final ChildProfile child;
  final double size;

  @override
  Widget build(BuildContext context) {
    return ChildPhoto(
      photoPath: child.photoPath,
      initials: child.initials,
      semanticLabel: context.l10n.familyAvatarSemantics(child.fullName),
      size: size,
    );
  }
}

class ChildPhoto extends StatelessWidget {
  const ChildPhoto({
    required this.photoPath,
    required this.initials,
    required this.semanticLabel,
    this.size = 56,
    super.key,
  });

  final String? photoPath;
  final String initials;
  final String semanticLabel;
  final double size;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;

    final Widget fallback = Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[scheme.primaryContainer, scheme.surfaceContainerHigh],
        ),
      ),
      alignment: Alignment.center,
      child: initials.isEmpty
          ? Icon(
              Icons.child_care_rounded,
              size: size * 0.42,
              color: scheme.onPrimaryContainer,
            )
          : Text(
              initials,
              style: theme.textTheme.titleMedium?.copyWith(
                color: scheme.onPrimaryContainer,
                fontSize: size * 0.34,
                fontWeight: FontWeight.w700,
              ),
            ),
    );

    Widget content = fallback;
    if (photoPath != null && photoPath!.isNotEmpty) {
      content = Image.file(
        File(photoPath!),
        width: size,
        height: size,
        fit: BoxFit.cover,
        errorBuilder:
            (BuildContext context, Object error, StackTrace? stackTrace) {
              return fallback;
            },
      );
    }

    return Semantics(
      image: true,
      label: semanticLabel,
      child: ExcludeSemantics(
        child: Container(
          width: size + 4,
          height: size + 4,
          padding: const EdgeInsets.all(2),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: scheme.surfaceContainerLowest,
            border: Border.all(color: scheme.outlineVariant),
          ),
          child: ClipOval(child: content),
        ),
      ),
    );
  }
}

class GuardianAvatar extends StatelessWidget {
  const GuardianAvatar({
    required this.initials,
    required this.semanticLabel,
    this.size = 52,
    super.key,
  });

  final String initials;
  final String semanticLabel;
  final double size;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;

    return Semantics(
      image: true,
      label: semanticLabel,
      child: ExcludeSemantics(
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            color: scheme.primaryContainer,
            shape: BoxShape.circle,
            border: Border.all(color: scheme.outlineVariant),
          ),
          alignment: Alignment.center,
          child: Text(
            initials,
            style: theme.textTheme.titleMedium?.copyWith(
              color: scheme.onPrimaryContainer,
              fontWeight: FontWeight.w700,
              fontSize: size * 0.34,
            ),
          ),
        ),
      ),
    );
  }
}
