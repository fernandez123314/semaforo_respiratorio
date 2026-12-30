import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_routes.dart';
import '../../../core/l10n/l10n_extensions.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/app_date_utils.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/app_dialog.dart';
import '../../../core/widgets/app_empty_state.dart';
import '../../../core/widgets/app_error_state.dart';
import '../../../core/widgets/app_loader.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../family/application/family_controller.dart';
import '../../family/data/models/child_profile.dart';
import '../application/vaccination_card_attachment_controller.dart';
import '../application/vaccination_card_attachment_providers.dart';
import '../data/models/vaccination_card_attachment.dart';
import 'widgets/vaccination_card_photo_viewer.dart';

/// Result returned to the gallery when the preview closes after a
/// controller-confirmed deletion outcome.
enum VaccinationCardPhotoPreviewOutcome {
  deleted,
  deletedCleanupPending,
  notFound,
}

/// Single-flight guard shared by every preview instance.
///
/// The CP7.3 controller does not serialize concurrent calls. The preview keeps
/// one guard alive for the whole app session so rapid taps, repeated dialog
/// callbacks, or a second preview cannot start overlapping deletions.
class VaccinationCardAttachmentDeleteGuard {
  final ValueNotifier<bool> busy = ValueNotifier<bool>(false);

  bool _disposed = false;

  bool tryBegin() {
    if (_disposed || busy.value) {
      return false;
    }
    busy.value = true;
    return true;
  }

  void end() {
    if (_disposed) {
      return;
    }
    if (busy.value) {
      busy.value = false;
    }
  }

  void dispose() {
    _disposed = true;
    busy.dispose();
  }
}

final Provider<VaccinationCardAttachmentDeleteGuard>
vaccinationCardAttachmentDeleteGuardProvider =
    Provider<VaccinationCardAttachmentDeleteGuard>((ref) {
      final VaccinationCardAttachmentDeleteGuard guard =
          VaccinationCardAttachmentDeleteGuard();
      ref.keepAlive();
      ref.onDispose(guard.dispose);
      return guard;
    });

/// Full-screen, child-scoped preview for one vaccination-card photograph.
///
/// The route accepts only an attachment id. The active child is resolved from
/// the existing family state, and the attachment is resolved only through that
/// child's provider. No child id is accepted from route input or extras.
class VaccinationCardPhotoPreviewScreen extends ConsumerWidget {
  const VaccinationCardPhotoPreviewScreen({
    required this.attachmentId,
    super.key,
  });

  final int attachmentId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = context.l10n;

    void close() {
      if (context.canPop()) {
        context.pop();
      } else {
        context.go(AppRoutes.vaccinationCardPhotos);
      }
    }

    return Theme(
      data: AppTheme.dark,
      child: Scaffold(
        appBar: AppBar(
          systemOverlayStyle: SystemUiOverlayStyle.light,
          leading: IconButton(
            onPressed: close,
            tooltip: l10n.actionClose,
            icon: const Icon(Icons.close_rounded),
          ),
          title: Text(
            l10n.vaccinationCardPhotoPreviewTitle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        body: ref
            .watch(familyControllerProvider)
            .when(
              loading: () =>
                  AppLoader(message: l10n.vaccinationCardPhotoPreviewLoading),
              error: (Object error, StackTrace stackTrace) {
                return AppErrorState(
                  title: l10n.vaccinationCardPhotoPreviewErrorTitle,
                  message: l10n.vaccinationCardPhotoPreviewErrorBody,
                  retryLabel: l10n.actionRetry,
                  onRetry: () {
                    ref.read(familyControllerProvider.notifier).refresh();
                  },
                );
              },
              data: (family) {
                final ChildProfile? child = family.activeChild;
                if (child == null) {
                  return _PreviewUnavailable(onClose: close);
                }

                return ref
                    .watch(vaccinationCardAttachmentsProvider(child.id))
                    .when(
                      loading: () => AppLoader(
                        message: l10n.vaccinationCardPhotoPreviewLoading,
                      ),
                      error: (Object error, StackTrace stackTrace) {
                        return AppErrorState(
                          title: l10n.vaccinationCardPhotoPreviewErrorTitle,
                          message: l10n.vaccinationCardPhotoPreviewErrorBody,
                          retryLabel: l10n.actionRetry,
                          onRetry: () {
                            ref.invalidate(
                              vaccinationCardAttachmentsProvider(child.id),
                            );
                          },
                        );
                      },
                      data: (List<VaccinationCardAttachment> attachments) {
                        VaccinationCardAttachment? attachment;
                        for (final VaccinationCardAttachment candidate
                            in attachments) {
                          if (candidate.id == attachmentId &&
                              candidate.childId == child.id) {
                            attachment = candidate;
                            break;
                          }
                        }
                        if (attachment == null) {
                          return _PreviewUnavailable(onClose: close);
                        }
                        return _VaccinationCardPhotoPreviewBody(
                          key: ValueKey<String>(
                            '${child.id}:${attachment.id}',
                          ),
                          child: child,
                          attachment: attachment,
                        );
                      },
                    );
              },
            ),
      ),
    );
  }
}

class _PreviewUnavailable extends StatelessWidget {
  const _PreviewUnavailable({required this.onClose});

  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;

    return SafeArea(
      top: false,
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: AppEmptyState(
            icon: Icons.photo_outlined,
            title: l10n.vaccinationCardPhotoPreviewUnavailableTitle,
            message: l10n.vaccinationCardPhotoPreviewUnavailableBody,
            action: AppButton(
              label: l10n.actionClose,
              icon: Icons.arrow_back_rounded,
              variant: AppButtonVariant.secondary,
              onPressed: onClose,
            ),
          ),
        ),
      ),
    );
  }
}

class _VaccinationCardPhotoPreviewBody extends ConsumerStatefulWidget {
  const _VaccinationCardPhotoPreviewBody({
    required this.child,
    required this.attachment,
    super.key,
  });

  final ChildProfile child;
  final VaccinationCardAttachment attachment;

  @override
  ConsumerState<_VaccinationCardPhotoPreviewBody> createState() =>
      _VaccinationCardPhotoPreviewBodyState();
}

class _VaccinationCardPhotoPreviewBodyState
    extends ConsumerState<_VaccinationCardPhotoPreviewBody> {
  bool _deleteFlowActive = false;
  bool _deleting = false;
  bool _recoveryPending = false;
  bool _closing = false;
  int _fileRevision = 0;
  _PreviewNotice? _notice;

  int? get _activeChildId =>
      ref.read(familyControllerProvider).value?.activeChildId;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    final AppLocalizations l10n = context.l10n;
    final String date = AppDateUtils.formatShortDate(
      widget.attachment.createdAt.toLocal(),
    );
    final VaccinationCardAttachmentDeleteGuard guard = ref.watch(
      vaccinationCardAttachmentDeleteGuardProvider,
    );

    return SafeArea(
      top: false,
      child: Column(
        children: <Widget>[
          Expanded(
            child: VaccinationCardPhotoViewer(
              filePath: widget.attachment.filePath,
              revision: _fileRevision,
              imageSemanticsLabel:
                  l10n.vaccinationCardPhotoPreviewImageSemantics(
                    widget.child.fullName,
                    date,
                  ),
              missingLabel: l10n.vaccinationCardPhotoPreviewMissingFile,
              unreadableLabel: l10n.vaccinationCardPhotoPreviewUnreadable,
              zoomInLabel: l10n.vaccinationCardPhotoPreviewZoomIn,
              zoomOutLabel: l10n.vaccinationCardPhotoPreviewZoomOut,
              zoomResetLabel: l10n.vaccinationCardPhotoPreviewZoomReset,
              zoomLevelLabel: l10n.vaccinationCardPhotoPreviewZoomLevel,
            ),
          ),
          ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.sizeOf(context).height * 0.45,
            ),
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.md,
                0,
                AppSpacing.md,
                AppSpacing.md,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  if (_notice != null) ...<Widget>[
                    _PreviewNoticeCard(notice: _notice!),
                    const SizedBox(height: AppSpacing.sm),
                  ],
                  Row(
                    children: <Widget>[
                      Icon(
                        Icons.child_care_rounded,
                        size: 18,
                        color: scheme.onSurfaceVariant,
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      Expanded(
                        child: Text(
                          l10n.vaccinationCardPhotoPreviewMeta(
                            widget.child.fullName,
                            date,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  ValueListenableBuilder<bool>(
                    valueListenable: guard.busy,
                    builder: (BuildContext context, bool busy, Widget? child) {
                      final bool blocked =
                          busy || _deleting || _recoveryPending;
                      return AppButton(
                        label: _deleting
                            ? l10n.vaccinationCardPhotoPreviewDeleting
                            : l10n.vaccinationCardPhotoPreviewDelete,
                        icon: Icons.delete_outline_rounded,
                        variant: AppButtonVariant.danger,
                        isLoading: _deleting,
                        onPressed: blocked ? null : _confirmDelete,
                        expand: true,
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmDelete() async {
    if (_deleteFlowActive || _deleting || _recoveryPending) {
      return;
    }

    final VaccinationCardAttachmentDeleteGuard guard = ref.read(
      vaccinationCardAttachmentDeleteGuardProvider,
    );
    if (!guard.tryBegin()) {
      return;
    }

    _deleteFlowActive = true;
    final int childId = widget.child.id;
    final int attachmentId = widget.attachment.id;

    try {
      if (_activeChildId != childId) {
        return;
      }

      final AppLocalizations l10n = context.l10n;
      final bool confirmed =
          await AppDialog.show(
            context,
            title: l10n.vaccinationCardPhotoPreviewDeleteTitle,
            message: l10n.vaccinationCardPhotoPreviewDeleteBody(
              widget.child.fullName,
            ),
            confirmLabel: l10n.vaccinationCardPhotoPreviewDeleteConfirm,
            cancelLabel: l10n.actionCancel,
            isDestructive: true,
          ) ??
          false;
      if (!mounted || !confirmed) {
        return;
      }
      if (_activeChildId != childId) {
        return;
      }

      setState(() {
        _deleting = true;
        _notice = null;
      });

      final VaccinationCardAttachmentDeleteResult result = await ref
          .read(vaccinationCardAttachmentControllerProvider)
          .deleteAttachment(childId: childId, attachmentId: attachmentId);
      if (!mounted) {
        return;
      }
      if (_activeChildId != childId) {
        // The operation finished only for the captured child/attachment. It is
        // never retargeted, and its feedback is never shown in another child's
        // profile.
        return;
      }
      _applyDeleteResult(result);
    } catch (_) {
      if (!mounted) {
        return;
      }
      if (_activeChildId != childId) {
        return;
      }
      final AppLocalizations l10n = context.l10n;
      setState(() {
        _fileRevision++;
        _notice = _PreviewNotice(
          title: l10n.vaccinationCardPhotoPreviewDeleteErrorTitle,
          message: l10n.vaccinationCardPhotoPreviewUnexpectedError,
          isWarning: false,
        );
      });
    } finally {
      guard.end();
      _deleteFlowActive = false;
      if (!_closing && mounted && _deleting) {
        setState(() => _deleting = false);
      }
    }
  }

  void _applyDeleteResult(VaccinationCardAttachmentDeleteResult result) {
    final AppLocalizations l10n = context.l10n;

    switch (result.status) {
      case VaccinationCardAttachmentDeleteStatus.deleted:
        _closeWithOutcome(VaccinationCardPhotoPreviewOutcome.deleted);
        break;
      case VaccinationCardAttachmentDeleteStatus.deletedCleanupPending:
        _closeWithOutcome(
          VaccinationCardPhotoPreviewOutcome.deletedCleanupPending,
        );
        break;
      case VaccinationCardAttachmentDeleteStatus.notFound:
        _closeWithOutcome(VaccinationCardPhotoPreviewOutcome.notFound);
        break;
      case VaccinationCardAttachmentDeleteStatus.ownershipMismatch:
        _showFailure(l10n.vaccinationCardPhotoPreviewOwnershipError);
        break;
      case VaccinationCardAttachmentDeleteStatus.invalidStoragePath:
        _showFailure(l10n.vaccinationCardPhotoPreviewInvalidPathError);
        break;
      case VaccinationCardAttachmentDeleteStatus.storageFailure:
        _showFailure(l10n.vaccinationCardPhotoPreviewStorageError);
        break;
      case VaccinationCardAttachmentDeleteStatus.databaseFailure:
        _showFailure(l10n.vaccinationCardPhotoPreviewDatabaseError);
        break;
      case VaccinationCardAttachmentDeleteStatus.databaseFailureRecoveryPending:
        setState(() {
          _fileRevision++;
          _recoveryPending = true;
          _notice = _PreviewNotice(
            title: l10n.vaccinationCardPhotoPreviewRecoveryPendingTitle,
            message: l10n.vaccinationCardPhotoPreviewRecoveryPendingBody,
            isWarning: true,
          );
        });
        break;
      case VaccinationCardAttachmentDeleteStatus.unexpectedFailure:
        _showFailure(l10n.vaccinationCardPhotoPreviewUnexpectedError);
        break;
    }
  }

  void _showFailure(String message) {
    setState(() {
      _fileRevision++;
      _notice = _PreviewNotice(
        title: context.l10n.vaccinationCardPhotoPreviewDeleteErrorTitle,
        message: message,
        isWarning: false,
      );
    });
  }

  void _closeWithOutcome(VaccinationCardPhotoPreviewOutcome outcome) {
    _closing = true;
    _deleteFlowActive = false;
    if (!mounted) {
      return;
    }
    if (context.canPop()) {
      context.pop<VaccinationCardPhotoPreviewOutcome>(outcome);
    } else {
      context.go(AppRoutes.vaccinationCardPhotos);
    }
  }
}

class _PreviewNotice {
  const _PreviewNotice({
    required this.title,
    required this.message,
    required this.isWarning,
  });

  final String title;
  final String message;
  final bool isWarning;
}

class _PreviewNoticeCard extends StatelessWidget {
  const _PreviewNoticeCard({required this.notice});

  final _PreviewNotice notice;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    final Color background = notice.isWarning
        ? scheme.tertiaryContainer
        : scheme.errorContainer;
    final Color foreground = notice.isWarning
        ? scheme.onTertiaryContainer
        : scheme.onErrorContainer;

    return AppCard(
      color: background,
      borderColor: foreground.withValues(alpha: 0.2),
      padding: const EdgeInsets.all(AppSpacing.sm),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Icon(
            notice.isWarning
                ? Icons.warning_amber_rounded
                : Icons.error_outline_rounded,
            size: 20,
            color: foreground,
          ),
          const SizedBox(width: AppSpacing.xs),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  notice.title,
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: foreground,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  notice.message,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: foreground,
                    height: 1.45,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
