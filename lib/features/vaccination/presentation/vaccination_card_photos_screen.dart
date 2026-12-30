import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_routes.dart';
import '../../../core/l10n/l10n_extensions.dart';
import '../../../core/theme/app_radii.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/app_date_utils.dart';
import '../../../core/widgets/app_badge.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/app_empty_state.dart';
import '../../../core/widgets/app_error_state.dart';
import '../../../core/widgets/app_loader.dart';
import '../../../core/widgets/app_section_header.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../family/data/models/child_profile.dart';
import '../application/vaccination_card_attachment_controller.dart';
import '../application/vaccination_card_attachment_providers.dart';
import '../data/models/vaccination_card_attachment.dart';
import '../data/vaccination_card_attachment_repository.dart';
import 'vaccination_card_photo_preview_screen.dart';
import 'widgets/vaccination_child_header.dart';
import 'widgets/vaccination_source_note.dart';

/// Child-scoped gallery for documentary vaccination-card photographs.
///
/// The screen only reads and writes through the existing CP7.3 attachment
/// controller and CP7.1/CP7.2 data layers. It never creates attachment rows
/// directly, never calls the picker or storage service from a widget, and never
/// displays another child's photos.
class VaccinationCardPhotosScreen extends ConsumerWidget {
  const VaccinationCardPhotosScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = context.l10n;

    return VaccinationActiveChildScaffold(
      title: l10n.vaccinationCardPhotosTitle,
      fallbackLocation: AppRoutes.vaccination,
      builder: (BuildContext context, WidgetRef ref, state, ChildProfile child) {
        // A new key discards transient state when the active child changes, so
        // feedback or an in-flight action cannot leak across profiles.
        return _VaccinationCardPhotosBody(
          key: ValueKey<int>(child.id),
          child: child,
        );
      },
    );
  }
}

enum _AddAction { camera, gallery }

class _PhotoNotice {
  const _PhotoNotice({
    required this.title,
    required this.message,
    required this.isWarning,
  });

  final String title;
  final String message;
  final bool isWarning;
}

class _VaccinationCardPhotosBody extends ConsumerStatefulWidget {
  const _VaccinationCardPhotosBody({required this.child, super.key});

  final ChildProfile child;

  @override
  ConsumerState<_VaccinationCardPhotosBody> createState() =>
      _VaccinationCardPhotosBodyState();
}

class _VaccinationCardPhotosBodyState
    extends ConsumerState<_VaccinationCardPhotosBody> {
  _AddAction? _activeAction;
  _PhotoNotice? _notice;

  bool get _isAdding => _activeAction != null;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final AsyncValue<List<VaccinationCardAttachment>> attachmentsAsync = ref
        .watch(vaccinationCardAttachmentsProvider(widget.child.id));

    return attachmentsAsync.when(
      loading: () => AppLoader(message: l10n.vaccinationCardPhotosLoading),
      error: (Object error, StackTrace stackTrace) {
        return AppErrorState(
          title: l10n.vaccinationCardPhotosErrorTitle,
          message: l10n.vaccinationCardPhotosErrorBody,
          retryLabel: l10n.actionRetry,
          onRetry: () {
            ref.invalidate(vaccinationCardAttachmentsProvider(widget.child.id));
          },
        );
      },
      data: (List<VaccinationCardAttachment> attachments) {
        const int max =
            VaccinationCardAttachmentRepository.maxAttachmentsPerChild;
        final int remaining = (max - attachments.length).clamp(0, max);
        final bool canAdd = remaining > 0 && !_isAdding;

        return VaccinationPageBody(
          children: <Widget>[
            VaccinationChildHeader(child: widget.child),
            const SizedBox(height: AppSpacing.md),
            _PhotoSummaryCard(
              count: attachments.length,
              max: max,
              remaining: remaining,
            ),
            if (_notice != null) ...<Widget>[
              const SizedBox(height: AppSpacing.md),
              _PhotoNoticeCard(notice: _notice!),
            ],
            if (remaining == 0) ...<Widget>[
              const SizedBox(height: AppSpacing.md),
              VaccinationSourceNote(
                message: l10n.vaccinationCardPhotosCapacityReached,
                title: l10n.vaccinationCardPhotosLimitBadge,
                icon: Icons.lock_outline_rounded,
              ),
            ],
            const SizedBox(height: AppSpacing.lg),
            if (attachments.isEmpty)
              _EmptyGallery(
                title: l10n.vaccinationCardPhotosEmptyTitle,
                message: l10n.vaccinationCardPhotosEmptyBody,
              )
            else ...<Widget>[
              AppSectionHeader(title: l10n.vaccinationCardPhotosGalleryTitle),
              const SizedBox(height: AppSpacing.sm),
              _PhotoGrid(
                attachments: attachments,
                missingFileLabel: l10n.vaccinationCardPhotosMissingFile,
                documentLabel: l10n.vaccinationCardPhotosDocumentBadge,
                ordinalLabel: l10n.vaccinationCardPhotosOrdinal,
                semanticsLabel: l10n.vaccinationCardPhotosThumbnailSemantics,
                missingSemanticsLabel:
                    l10n.vaccinationCardPhotosMissingFileSemantics,
                openHint: l10n.vaccinationCardPhotosOpenSemantics,
                onOpen: _openPreview,
              ),
            ],
            const SizedBox(height: AppSpacing.lg),
            _AddActions(
              canAdd: canAdd,
              cameraLoading: _activeAction == _AddAction.camera,
              galleryLoading: _activeAction == _AddAction.gallery,
              onCamera: canAdd ? _addFromCamera : null,
              onGallery: canAdd ? _addFromGallery : null,
            ),
            const SizedBox(height: AppSpacing.lg),
            VaccinationSourceNote(
              message: l10n.vaccinationCardPhotosPrivacy,
              icon: Icons.lock_outline_rounded,
            ),
          ],
        );
      },
    );
  }

  Future<void> _addFromCamera() => _runAdd(_AddAction.camera);

  Future<void> _addFromGallery() => _runAdd(_AddAction.gallery);

  Future<void> _runAdd(_AddAction action) async {
    if (_isAdding) {
      return;
    }
    setState(() {
      _activeAction = action;
      _notice = null;
    });

    try {
      final VaccinationCardAttachmentController controller = ref.read(
        vaccinationCardAttachmentControllerProvider,
      );
      final VaccinationCardAttachmentAddResult result = switch (action) {
        _AddAction.camera => await controller.addFromCamera(),
        _AddAction.gallery => await controller.addFromGallery(),
      };
      if (!mounted) {
        return;
      }
      if (result.added.isNotEmpty) {
        ref.invalidate(vaccinationCardAttachmentsProvider(widget.child.id));
      }
      _applyResult(result);
    } catch (_) {
      if (!mounted) {
        return;
      }
      final AppLocalizations l10n = context.l10n;
      final String message = l10n.vaccinationCardPhotosUnexpectedError;
      _showSnackBar(message);
      setState(() {
        _notice = _PhotoNotice(
          title: l10n.vaccinationCardPhotosAddErrorTitle,
          message: message,
          isWarning: false,
        );
      });
    } finally {
      if (mounted) {
        setState(() => _activeAction = null);
      }
    }
  }

  void _applyResult(VaccinationCardAttachmentAddResult result) {
    if (result.isCancelled) {
      return;
    }

    final AppLocalizations l10n = context.l10n;
    final bool pendingCleanup = _hasPendingCleanup(result);
    if (result.isCapacityReached) {
      ref.invalidate(vaccinationCardAttachmentsProvider(widget.child.id));
      _showSnackBar(l10n.vaccinationCardPhotosCapacityReached);
      setState(() {
        _notice = pendingCleanup
            ? _PhotoNotice(
                title: l10n.vaccinationCardPhotosPendingCleanupTitle,
                message: l10n.vaccinationCardPhotosPendingCleanupNotice,
                isWarning: true,
              )
            : null;
      });
      return;
    }

    if (result.added.isNotEmpty) {
      final int total = result.inputCount;
      final String message;
      if (result.failures.isEmpty) {
        message = result.added.length == 1
            ? l10n.vaccinationCardPhotosAddSuccessOne
            : l10n.vaccinationCardPhotosAddSuccessMany(result.added.length);
      } else if (result.added.length == 1) {
        message = l10n.vaccinationCardPhotosPartialOne(total);
      } else {
        message = l10n.vaccinationCardPhotosPartial(result.added.length, total);
      }
      _showSnackBar(message);
      setState(() {
        if (result.failures.isEmpty) {
          _notice = pendingCleanup
              ? _PhotoNotice(
                  title: l10n.vaccinationCardPhotosPendingCleanupTitle,
                  message: l10n.vaccinationCardPhotosPendingCleanupNotice,
                  isWarning: true,
                )
              : null;
        } else {
          _notice = _PhotoNotice(
            title: l10n.vaccinationCardPhotosPartialTitle,
            message: pendingCleanup
                ? l10n.vaccinationCardPhotosPartialPendingNotice
                : l10n.vaccinationCardPhotosPartialNotice,
            isWarning: pendingCleanup,
          );
        }
      });
      return;
    }

    final bool many = result.failures.length > 1;
    final String primaryMessage = _failureMessage(result.failures, many: many);
    final String message = pendingCleanup
        ? '$primaryMessage ${l10n.vaccinationCardPhotosPendingCleanupNotice}'
        : primaryMessage;
    _showSnackBar(message);
    setState(() {
      _notice = _PhotoNotice(
        title: many
            ? l10n.vaccinationCardPhotosAddErrorTitleMany
            : l10n.vaccinationCardPhotosAddErrorTitle,
        message: message,
        isWarning: pendingCleanup,
      );
    });
  }

  bool _hasPendingCleanup(VaccinationCardAttachmentAddResult result) {
    return result.pendingCleanup.any(
      (VaccinationCardAttachmentCleanupPending pending) =>
          pending.kind ==
              VaccinationCardAttachmentCleanupKind.temporaryPickerFile ||
          pending.kind ==
              VaccinationCardAttachmentCleanupKind.copiedStorageFile,
    );
  }

  String _failureMessage(
    List<VaccinationCardAttachmentAddFailure> failures, {
    required bool many,
  }) {
    final AppLocalizations l10n = context.l10n;
    final Set<VaccinationCardAttachmentAddFailureKind> kinds = failures
        .map((VaccinationCardAttachmentAddFailure failure) => failure.kind)
        .toSet();

    if (kinds.contains(VaccinationCardAttachmentAddFailureKind.storage)) {
      return many
          ? l10n.vaccinationCardPhotosStorageErrorMany
          : l10n.vaccinationCardPhotosStorageError;
    }
    if (kinds.contains(VaccinationCardAttachmentAddFailureKind.database)) {
      return many
          ? l10n.vaccinationCardPhotosDatabaseErrorMany
          : l10n.vaccinationCardPhotosDatabaseError;
    }
    if (kinds.contains(VaccinationCardAttachmentAddFailureKind.picker)) {
      return l10n.vaccinationCardPhotosPickerError;
    }
    if (kinds.contains(VaccinationCardAttachmentAddFailureKind.validation)) {
      return l10n.vaccinationCardPhotosValidationError;
    }
    if (kinds.contains(VaccinationCardAttachmentAddFailureKind.childNotFound) ||
        kinds.contains(VaccinationCardAttachmentAddFailureKind.noActiveChild)) {
      return l10n.vaccinationCardPhotosNoActiveChildError;
    }
    if (kinds.contains(VaccinationCardAttachmentAddFailureKind.capacity)) {
      return l10n.vaccinationCardPhotosCapacityReached;
    }
    return many
        ? l10n.vaccinationCardPhotosUnexpectedErrorMany
        : l10n.vaccinationCardPhotosUnexpectedError;
  }

  void _showSnackBar(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _openPreview(VaccinationCardAttachment attachment) async {
    final int childId = widget.child.id;
    final VaccinationCardPhotoPreviewOutcome? outcome = await context
        .push<VaccinationCardPhotoPreviewOutcome>(
          AppRoutes.vaccinationCardPhoto(attachment.id),
        );

    if (!mounted || widget.child.id != childId || outcome == null) {
      return;
    }

    final AppLocalizations l10n = context.l10n;
    switch (outcome) {
      case VaccinationCardPhotoPreviewOutcome.deleted:
        ref.invalidate(vaccinationCardAttachmentsProvider(childId));
        _showSnackBar(l10n.vaccinationCardPhotoPreviewDeleteSuccess);
        break;
      case VaccinationCardPhotoPreviewOutcome.deletedCleanupPending:
        ref.invalidate(vaccinationCardAttachmentsProvider(childId));
        _showSnackBar(l10n.vaccinationCardPhotoPreviewDeleteCleanupPending);
        break;
      case VaccinationCardPhotoPreviewOutcome.notFound:
        ref.invalidate(vaccinationCardAttachmentsProvider(childId));
        _showSnackBar(l10n.vaccinationCardPhotoPreviewDeleteNotFound);
        break;
    }
  }
}

class _PhotoSummaryCard extends StatelessWidget {
  const _PhotoSummaryCard({
    required this.count,
    required this.max,
    required this.remaining,
  });

  final int count;
  final int max;
  final int remaining;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    final AppLocalizations l10n = context.l10n;

    return AppCard(
      color: scheme.surfaceContainerLow,
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: scheme.primaryContainer,
                  borderRadius: BorderRadius.circular(AppRadii.md),
                ),
                child: Icon(
                  Icons.photo_library_outlined,
                  size: 21,
                  color: scheme.onPrimaryContainer,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      l10n.vaccinationCardPhotosIntroTitle,
                      style: theme.textTheme.titleSmall,
                    ),
                    const SizedBox(height: AppSpacing.xxs),
                    Text(
                      l10n.vaccinationCardPhotosIntroBody,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                        height: 1.5,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Wrap(
            spacing: AppSpacing.xs,
            runSpacing: AppSpacing.xs,
            children: <Widget>[
              AppBadge(
                label: l10n.vaccinationCardPhotosCount(count, max),
                icon: Icons.photo_outlined,
                tone: AppBadgeTone.primary,
              ),
              if (remaining > 0)
                AppBadge(
                  label: l10n.vaccinationCardPhotosRemaining(remaining),
                  icon: Icons.add_photo_alternate_outlined,
                  tone: AppBadgeTone.neutral,
                )
              else
                AppBadge(
                  label: l10n.vaccinationCardPhotosLimitBadge,
                  icon: Icons.lock_outline_rounded,
                  tone: AppBadgeTone.warning,
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _PhotoNoticeCard extends StatelessWidget {
  const _PhotoNoticeCard({required this.notice});

  final _PhotoNotice notice;

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;

    return AppCard(
      color: notice.isWarning
          ? scheme.tertiaryContainer.withValues(alpha: 0.55)
          : scheme.errorContainer.withValues(alpha: 0.55),
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Icon(
            notice.isWarning
                ? Icons.warning_amber_rounded
                : Icons.error_outline_rounded,
            size: 21,
            color: notice.isWarning
                ? scheme.onTertiaryContainer
                : scheme.onErrorContainer,
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  notice.title,
                  style: Theme.of(context).textTheme.titleSmall,
                ),
                const SizedBox(height: AppSpacing.xxs),
                Text(
                  notice.message,
                  style: Theme.of(context).textTheme.bodySmall
                      ?.copyWith(color: scheme.onSurfaceVariant, height: 1.5),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyGallery extends StatelessWidget {
  const _EmptyGallery({required this.title, required this.message});

  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
      child: AppEmptyState(
        icon: Icons.add_a_photo_outlined,
        title: title,
        message: message,
      ),
    );
  }
}

class _AddActions extends StatelessWidget {
  const _AddActions({
    required this.canAdd,
    required this.cameraLoading,
    required this.galleryLoading,
    required this.onCamera,
    required this.onGallery,
  });

  final bool canAdd;
  final bool cameraLoading;
  final bool galleryLoading;
  final VoidCallback? onCamera;
  final VoidCallback? onGallery;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        AppButton(
          label: l10n.vaccinationCardPhotosTakePhoto,
          icon: Icons.photo_camera_outlined,
          isLoading: cameraLoading,
          onPressed: onCamera,
          expand: true,
        ),
        const SizedBox(height: AppSpacing.xs),
        AppButton(
          label: l10n.vaccinationCardPhotosPickGallery,
          icon: Icons.photo_library_outlined,
          variant: AppButtonVariant.secondary,
          isLoading: galleryLoading,
          onPressed: onGallery,
          expand: true,
        ),
      ],
    );
  }
}

class _PhotoGrid extends StatelessWidget {
  const _PhotoGrid({
    required this.attachments,
    required this.missingFileLabel,
    required this.documentLabel,
    required this.ordinalLabel,
    required this.semanticsLabel,
    required this.missingSemanticsLabel,
    required this.openHint,
    required this.onOpen,
  });

  final List<VaccinationCardAttachment> attachments;
  final String missingFileLabel;
  final String documentLabel;
  final String Function(int number) ordinalLabel;
  final String Function(int number, String date) semanticsLabel;
  final String Function(int number, String date) missingSemanticsLabel;
  final String openHint;
  final ValueChanged<VaccinationCardAttachment> onOpen;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final int columns = constraints.maxWidth >= 560 ? 3 : 2;
        const double spacing = AppSpacing.sm;
        final double tileWidth =
            (constraints.maxWidth - spacing * (columns - 1)) / columns;

        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children: List<Widget>.generate(attachments.length, (int index) {
            final VaccinationCardAttachment attachment = attachments[index];
            final String date = AppDateUtils.formatShortDate(
              attachment.createdAt.toLocal(),
            );
            final bool fileExists = File(attachment.filePath).existsSync();
            return SizedBox(
              width: tileWidth,
              child: _PhotoTile(
                attachment: attachment,
                missingFileLabel: missingFileLabel,
                documentLabel: documentLabel,
                ordinalLabel: ordinalLabel(index + 1),
                semanticsLabel: fileExists
                    ? semanticsLabel(index + 1, date)
                    : missingSemanticsLabel(index + 1, date),
                openHint: openHint,
                onTap: () => onOpen(attachment),
              ),
            );
          }),
        );
      },
    );
  }
}

class _PhotoTile extends StatelessWidget {
  const _PhotoTile({
    required this.attachment,
    required this.missingFileLabel,
    required this.documentLabel,
    required this.ordinalLabel,
    required this.semanticsLabel,
    required this.openHint,
    required this.onTap,
  });

  final VaccinationCardAttachment attachment;
  final String missingFileLabel;
  final String documentLabel;
  final String ordinalLabel;
  final String semanticsLabel;
  final String openHint;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    final String date = AppDateUtils.formatShortDate(
      attachment.createdAt.toLocal(),
    );

    return Semantics(
      container: true,
      image: true,
      button: true,
      label: semanticsLabel,
      hint: openHint,
      child: ExcludeSemantics(
        child: AppCard(
          padding: EdgeInsets.zero,
          borderRadius: BorderRadius.circular(AppRadii.md),
          onTap: onTap,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              AspectRatio(
                aspectRatio: 4 / 3,
                child: ClipRRect(
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(AppRadii.md),
                  ),
                  child: Stack(
                    fit: StackFit.expand,
                    children: <Widget>[
                      _PhotoPreview(
                        filePath: attachment.filePath,
                        missingFileLabel: missingFileLabel,
                      ),
                      Positioned(
                        top: AppSpacing.xs,
                        right: AppSpacing.xs,
                        child: _DocumentChip(label: documentLabel),
                      ),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(AppSpacing.sm),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(ordinalLabel, style: theme.textTheme.titleSmall),
                    const SizedBox(height: 2),
                    Text(
                      date,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PhotoPreview extends StatelessWidget {
  const _PhotoPreview({required this.filePath, required this.missingFileLabel});

  final String filePath;
  final String missingFileLabel;

  @override
  Widget build(BuildContext context) {
    final File file = File(filePath);
    if (!file.existsSync()) {
      return _MissingPhoto(label: missingFileLabel);
    }

    return Image.file(
      file,
      fit: BoxFit.cover,
      filterQuality: FilterQuality.medium,
      errorBuilder:
          (BuildContext context, Object error, StackTrace? stackTrace) {
            return _MissingPhoto(label: missingFileLabel);
          },
    );
  }
}

class _MissingPhoto extends StatelessWidget {
  const _MissingPhoto({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;

    return ColoredBox(
      color: scheme.surfaceContainer,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: <Widget>[
          Icon(
            Icons.image_not_supported_outlined,
            size: 28,
            color: scheme.onSurfaceVariant,
          ),
          const SizedBox(height: AppSpacing.xxs),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
            child: Text(
              label,
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.labelSmall?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DocumentChip extends StatelessWidget {
  const _DocumentChip({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.xs,
        vertical: 3,
      ),
      decoration: BoxDecoration(
        color: scheme.primary.withValues(alpha: 0.92),
        borderRadius: BorderRadius.circular(AppRadii.pill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(Icons.vaccines_rounded, size: 12, color: scheme.onPrimary),
          const SizedBox(width: 3),
          Text(
            label,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: scheme.onPrimary,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
