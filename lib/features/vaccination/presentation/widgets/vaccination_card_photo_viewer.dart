import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_spacing.dart';

/// Native full-screen photo viewer used by the vaccination-card preview.
///
/// The viewer validates the current local file before exposing image pixels or
/// zoom controls. Missing files show the missing placeholder; unreadable or
/// corrupt files show the unreadable placeholder with no zoom controls. The
/// Flutter image cache is evicted for the file before/after display so a
/// deleted or replaced photo cannot be served from stale cached pixels.
///
/// Zoom is implemented with [InteractiveViewer] and a
/// [TransformationController]; no image processing, new files, or additional
/// dependencies are involved.
class VaccinationCardPhotoViewer extends StatefulWidget {
  const VaccinationCardPhotoViewer({
    required this.filePath,
    required this.imageSemanticsLabel,
    required this.missingLabel,
    required this.unreadableLabel,
    required this.zoomInLabel,
    required this.zoomOutLabel,
    required this.zoomResetLabel,
    required this.zoomLevelLabel,
    this.revision = 0,
    this.minScale = 1,
    this.maxScale = 4,
    this.zoomStep = 0.5,
    this.doubleTapScale = 2,
    super.key,
  });

  final String filePath;
  final String imageSemanticsLabel;
  final String missingLabel;
  final String unreadableLabel;
  final String zoomInLabel;
  final String zoomOutLabel;
  final String zoomResetLabel;
  final String Function(int percent) zoomLevelLabel;

  /// Changes when a deletion attempt may have changed the file on disk.
  ///
  /// The viewer re-checks the file without resetting the current zoom when the
  /// file is still a valid image, so a failed deletion can refresh its
  /// placeholder or pixels while preserving the user's zoom position.
  final int revision;

  final double minScale;
  final double maxScale;
  final double zoomStep;
  final double doubleTapScale;

  @override
  State<VaccinationCardPhotoViewer> createState() =>
      _VaccinationCardPhotoViewerState();
}

enum _PhotoFileStatus { loading, ready, missing, unreadable }

class _VaccinationCardPhotoViewerState
    extends State<VaccinationCardPhotoViewer> {
  final TransformationController _transformationController =
      TransformationController();

  _PhotoFileStatus _status = _PhotoFileStatus.loading;
  double _scale = 1;
  int _validatedLength = -1;
  DateTime? _validatedModified;
  DateTime? _validatedChanged;
  bool _decodeFailureScheduled = false;

  @override
  void initState() {
    super.initState();
    _scale = widget.minScale;
    _refreshFileStatus(evictCache: true, notify: false);
  }

  @override
  void didUpdateWidget(VaccinationCardPhotoViewer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.filePath != widget.filePath) {
      _evictImageCache(oldWidget.filePath);
      _resetTransform();
      _refreshFileStatus(evictCache: true, notify: false);
      return;
    }
    if (oldWidget.revision != widget.revision) {
      _refreshFileStatus(evictCache: true, notify: false);
    }
  }

  @override
  void dispose() {
    _evictImageCache(widget.filePath);
    _transformationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    final bool isReady = _status == _PhotoFileStatus.ready;

    return Column(
      children: <Widget>[
        Expanded(
          child: switch (_status) {
            _PhotoFileStatus.loading => ColoredBox(
              color: scheme.surfaceContainer,
              child: const SizedBox.expand(),
            ),
            _PhotoFileStatus.ready => _buildReadyPhoto(theme),
            _PhotoFileStatus.missing => _PhotoPlaceholder(
              icon: Icons.image_not_supported_outlined,
              label: widget.missingLabel,
              scheme: scheme,
            ),
            _PhotoFileStatus.unreadable => _PhotoPlaceholder(
              icon: Icons.broken_image_outlined,
              label: widget.unreadableLabel,
              scheme: scheme,
            ),
          },
        ),
        if (isReady) _buildZoomControls(theme),
      ],
    );
  }

  Widget _buildZoomControls(ThemeData theme) {
    final ColorScheme scheme = theme.colorScheme;
    final double currentScale = _currentScale;
    final int percent = (currentScale * 100).round();

    return Container(
      margin: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.sm,
        AppSpacing.md,
        AppSpacing.sm,
      ),
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.xs,
        vertical: AppSpacing.xxs,
      ),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(AppRadii.pill),
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: Wrap(
        alignment: WrapAlignment.center,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: AppSpacing.xxs,
        runSpacing: AppSpacing.xxs,
        children: <Widget>[
          IconButton(
            onPressed: currentScale > widget.minScale + 0.001 ? _zoomOut : null,
            tooltip: widget.zoomOutLabel,
            icon: const Icon(Icons.zoom_out_rounded),
          ),
          Semantics(
            label: widget.zoomLevelLabel(percent),
            child: ExcludeSemantics(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
                child: Text(
                  '$percent %',
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: scheme.onSurfaceVariant,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ),
          IconButton(
            onPressed: currentScale < widget.maxScale - 0.001 ? _zoomIn : null,
            tooltip: widget.zoomInLabel,
            icon: const Icon(Icons.zoom_in_rounded),
          ),
          IconButton(
            onPressed: currentScale > widget.minScale + 0.001
                ? _resetZoom
                : null,
            tooltip: widget.zoomResetLabel,
            icon: const Icon(Icons.restart_alt_rounded),
          ),
        ],
      ),
    );
  }

  Widget _buildReadyPhoto(ThemeData theme) {
    final File file = File(widget.filePath);

    return GestureDetector(
      onDoubleTap: _handleDoubleTap,
      child: InteractiveViewer(
        transformationController: _transformationController,
        minScale: widget.minScale,
        maxScale: widget.maxScale,
        panEnabled: true,
        scaleEnabled: true,
        clipBehavior: Clip.hardEdge,
        onInteractionUpdate: (_) => _syncScale(),
        onInteractionEnd: (_) => _syncScale(),
        child: SizedBox.expand(
          child: Semantics(
            image: true,
            label: widget.imageSemanticsLabel,
            child: ExcludeSemantics(
              child: Image.file(
                file,
                key: ValueKey<String>(
                  '${widget.filePath}:${widget.revision}',
                ),
                fit: BoxFit.contain,
                filterQuality: FilterQuality.medium,
                gaplessPlayback: false,
                errorBuilder:
                    (
                      BuildContext context,
                      Object error,
                      StackTrace? stackTrace,
                    ) {
                      _scheduleDecodeFailure();
                      return _PhotoPlaceholder(
                        icon: Icons.broken_image_outlined,
                        label: widget.unreadableLabel,
                        scheme: theme.colorScheme,
                      );
                    },
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _scheduleDecodeFailure() {
    if (_decodeFailureScheduled) {
      return;
    }
    _decodeFailureScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _decodeFailureScheduled = false;
      if (!mounted || _status != _PhotoFileStatus.ready) {
        return;
      }
      _evictImageCache(widget.filePath);
      _validatedLength = -1;
      _validatedModified = null;
      _validatedChanged = null;
      _resetTransform();
      setState(() => _status = _PhotoFileStatus.unreadable);
    });
  }

  void _refreshFileStatus({
    required bool evictCache,
    required bool notify,
  }) {
    if (evictCache) {
      _evictImageCache(widget.filePath);
    }

    final File file = File(widget.filePath);
    if (!file.existsSync()) {
      _validatedLength = -1;
      _validatedModified = null;
      _validatedChanged = null;
      _applyStatus(
        _PhotoFileStatus.missing,
        resetZoom: true,
        notify: notify,
      );
      return;
    }

    final _PhotoFileStatus status = _validatePngFile(file);
    if (status != _PhotoFileStatus.ready) {
      _validatedLength = -1;
      _validatedModified = null;
      _validatedChanged = null;
      if (evictCache) {
        _evictImageCache(widget.filePath);
      }
      _applyStatus(status, resetZoom: true, notify: notify);
      return;
    }

    _applyStatus(_PhotoFileStatus.ready, resetZoom: false, notify: notify);
  }

  _PhotoFileStatus _validatePngFile(File file) {
    try {
      final FileStat stat = file.statSync();
      if (stat.type != FileSystemEntityType.file || stat.size <= 0) {
        return _PhotoFileStatus.unreadable;
      }
      final Uint8List bytes = file.readAsBytesSync();
      if (bytes.length != stat.size || !_isValidPng(bytes)) {
        return _PhotoFileStatus.unreadable;
      }
      _validatedLength = stat.size;
      _validatedModified = stat.modified;
      _validatedChanged = stat.changed;
      return _PhotoFileStatus.ready;
    } on FileSystemException {
      return _PhotoFileStatus.unreadable;
    } catch (_) {
      return _PhotoFileStatus.unreadable;
    }
  }

  void _applyStatus(
    _PhotoFileStatus next, {
    required bool resetZoom,
    required bool notify,
  }) {
    if (resetZoom) {
      _resetTransform();
    }
    if (_status == next && !resetZoom) {
      return;
    }
    if (!notify || !mounted) {
      _status = next;
      return;
    }
    setState(() => _status = next);
  }

  void _resetTransform() {
    _transformationController.value = Matrix4.identity();
    _scale = widget.minScale;
  }

  void _evictImageCache(String path) {
    try {
      PaintingBinding.instance.imageCache.evict(FileImage(File(path)));
    } catch (_) {
      // Cache eviction is best-effort; the file validation still prevents a
      // missing or invalid file from rendering.
    }
  }

  void _syncScale() {
    if (_status != _PhotoFileStatus.ready) {
      return;
    }
    final double next = _currentScale;
    if ((next - _scale).abs() <= 0.001) {
      return;
    }
    setState(() => _scale = next);
  }

  void _setScale(double target) {
    if (_status != _PhotoFileStatus.ready) {
      return;
    }
    final double clamped = target.clamp(widget.minScale, widget.maxScale);
    _transformationController.value = Matrix4.diagonal3Values(
      clamped,
      clamped,
      1,
    );
    setState(() => _scale = clamped);
  }

  bool _verifyReadyBeforeZoom() {
    if (_status != _PhotoFileStatus.ready) {
      return false;
    }
    final File file = File(widget.filePath);
    try {
      if (!file.existsSync()) {
        _refreshFileStatus(evictCache: true, notify: true);
        return false;
      }
      final FileStat stat = file.statSync();
      if (stat.type == FileSystemEntityType.file &&
          stat.size == _validatedLength &&
          stat.size > 0 &&
          stat.modified == _validatedModified &&
          stat.changed == _validatedChanged) {
        return true;
      }
    } catch (_) {
      // Fall through to a full refresh, which reports a safe placeholder.
    }
    _refreshFileStatus(evictCache: true, notify: true);
    return _status == _PhotoFileStatus.ready;
  }

  void _zoomIn() {
    if (!_verifyReadyBeforeZoom()) {
      return;
    }
    _setScale(_currentScale + widget.zoomStep);
  }

  void _zoomOut() {
    if (!_verifyReadyBeforeZoom()) {
      return;
    }
    _setScale(_currentScale - widget.zoomStep);
  }

  void _resetZoom() {
    if (!_verifyReadyBeforeZoom()) {
      return;
    }
    _setScale(widget.minScale);
  }

  void _handleDoubleTap() {
    if (!_verifyReadyBeforeZoom()) {
      return;
    }
    if (_currentScale > widget.minScale + 0.01) {
      _setScale(widget.minScale);
    } else {
      _setScale(widget.doubleTapScale);
    }
  }

  double get _currentScale => _transformationController.value
      .getMaxScaleOnAxis()
      .clamp(widget.minScale, widget.maxScale);
}

class _PhotoPlaceholder extends StatelessWidget {
  const _PhotoPlaceholder({
    required this.icon,
    required this.label,
    required this.scheme,
  });

  final IconData icon;
  final String label;
  final ColorScheme scheme;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: scheme.surfaceContainer,
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Icon(icon, size: 44, color: scheme.onSurfaceVariant),
              const SizedBox(height: AppSpacing.sm),
              Text(
                label,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

bool _isValidPng(Uint8List bytes) {
  const List<int> signature = <int>[
    0x89,
    0x50,
    0x4E,
    0x47,
    0x0D,
    0x0A,
    0x1A,
    0x0A,
  ];
  if (bytes.length < 8 + 12 + 13 + 4 || !_matchesAt(bytes, 0, signature)) {
    return false;
  }

  int offset = 8;
  bool seenHeader = false;
  bool seenPalette = false;
  bool seenData = false;
  bool dataEnded = false;
  bool seenEnd = false;
  int width = 0;
  int height = 0;
  int bitDepth = 0;
  int colorType = 0;
  int interlace = 0;
  int paletteEntries = 0;
  final BytesBuilder compressed = BytesBuilder(copy: false);

  while (offset + 12 <= bytes.length) {
    final int length = _readUint32(bytes, offset);
    if (length < 0 || length > 0x7FFFFFFF) {
      return false;
    }
    final int typeStart = offset + 4;
    final int dataStart = offset + 8;
    final int dataEnd = dataStart + length;
    final int crcEnd = dataEnd + 4;
    if (crcEnd > bytes.length) {
      return false;
    }
    final String type = String.fromCharCodes(bytes, typeStart, dataStart);
    if (!_isChunkType(type)) {
      return false;
    }
    final int expectedCrc = _readUint32(bytes, dataEnd);
    final int actualCrc = _crc32(bytes, typeStart, dataEnd);
    if (expectedCrc != actualCrc) {
      return false;
    }

    if (!seenHeader) {
      if (type != 'IHDR' || length != 13) {
        return false;
      }
      width = _readUint32(bytes, dataStart);
      height = _readUint32(bytes, dataStart + 4);
      bitDepth = bytes[dataStart + 8];
      colorType = bytes[dataStart + 9];
      final int compression = bytes[dataStart + 10];
      final int filter = bytes[dataStart + 11];
      interlace = bytes[dataStart + 12];
      if (width <= 0 ||
          height <= 0 ||
          width > 0x7FFFFFFF ||
          height > 0x7FFFFFFF ||
          compression != 0 ||
          filter != 0 ||
          (interlace != 0 && interlace != 1) ||
          !_isValidBitDepth(colorType, bitDepth)) {
        return false;
      }
      seenHeader = true;
    } else if (type == 'IHDR') {
      return false;
    } else if (type == 'PLTE') {
      if (seenData || length == 0 || length % 3 != 0 || length > 768) {
        return false;
      }
      seenPalette = true;
      paletteEntries = length ~/ 3;
    } else if (type == 'IDAT') {
      if (dataEnded || length == 0) {
        return false;
      }
      if (colorType == 3 && !seenPalette) {
        return false;
      }
      compressed.add(Uint8List.sublistView(bytes, dataStart, dataEnd));
      seenData = true;
    } else if (type == 'IEND') {
      if (length != 0 || !seenData) {
        return false;
      }
      seenEnd = true;
      offset = crcEnd;
      break;
    } else if (seenData) {
      dataEnded = true;
    }
    offset = crcEnd;
  }

  if (!seenHeader ||
      !seenData ||
      !seenEnd ||
      offset != bytes.length ||
      (colorType == 3 &&
          (!seenPalette || paletteEntries > (1 << bitDepth)))) {
    return false;
  }

  final int bitsPerPixel = _samplesPerPixel(colorType) * bitDepth;
  final int expectedLength = _expectedScanlineBytes(
    width: width,
    height: height,
    bitsPerPixel: bitsPerPixel,
    interlace: interlace,
  );
  if (expectedLength < 0 || expectedLength > 128 * 1024 * 1024) {
    return false;
  }

  final List<int> inflated;
  try {
    inflated = ZLibDecoder().convert(compressed.takeBytes());
  } catch (_) {
    return false;
  }
  if (inflated.length != expectedLength) {
    return false;
  }
  return _hasValidFilterBytes(
    inflated,
    width: width,
    height: height,
    bitsPerPixel: bitsPerPixel,
    interlace: interlace,
  );
}

bool _matchesAt(Uint8List bytes, int start, List<int> pattern) {
  if (start < 0 || start + pattern.length > bytes.length) {
    return false;
  }
  for (int i = 0; i < pattern.length; i++) {
    if (bytes[start + i] != pattern[i]) {
      return false;
    }
  }
  return true;
}

bool _isChunkType(String type) {
  if (type.length != 4) {
    return false;
  }
  for (final int code in type.codeUnits) {
    final bool upper = code >= 0x41 && code <= 0x5A;
    final bool lower = code >= 0x61 && code <= 0x7A;
    if (!upper && !lower) {
      return false;
    }
  }
  return true;
}

bool _isValidBitDepth(int colorType, int bitDepth) {
  switch (colorType) {
    case 0:
      return bitDepth == 1 ||
          bitDepth == 2 ||
          bitDepth == 4 ||
          bitDepth == 8 ||
          bitDepth == 16;
    case 2:
      return bitDepth == 8 || bitDepth == 16;
    case 3:
      return bitDepth == 1 ||
          bitDepth == 2 ||
          bitDepth == 4 ||
          bitDepth == 8;
    case 4:
      return bitDepth == 8 || bitDepth == 16;
    case 6:
      return bitDepth == 8 || bitDepth == 16;
    default:
      return false;
  }
}

int _samplesPerPixel(int colorType) {
  switch (colorType) {
    case 0:
    case 3:
      return 1;
    case 2:
      return 3;
    case 4:
      return 2;
    case 6:
      return 4;
    default:
      return 0;
  }
}

const List<int> _adam7XStart = <int>[0, 4, 0, 2, 0, 1, 0];
const List<int> _adam7YStart = <int>[0, 0, 4, 0, 2, 0, 1];
const List<int> _adam7XStep = <int>[8, 8, 4, 4, 2, 2, 1];
const List<int> _adam7YStep = <int>[8, 8, 8, 4, 4, 2, 2];

int _expectedScanlineBytes({
  required int width,
  required int height,
  required int bitsPerPixel,
  required int interlace,
}) {
  int total = 0;
  if (interlace == 0) {
    final int rowBytes = (width * bitsPerPixel + 7) >> 3;
    return height * (1 + rowBytes);
  }
  for (int pass = 0; pass < 7; pass++) {
    final int passWidth = width > _adam7XStart[pass]
        ? (width - _adam7XStart[pass] + _adam7XStep[pass] - 1) ~/
              _adam7XStep[pass]
        : 0;
    final int passHeight = height > _adam7YStart[pass]
        ? (height - _adam7YStart[pass] + _adam7YStep[pass] - 1) ~/
              _adam7YStep[pass]
        : 0;
    if (passWidth == 0 || passHeight == 0) {
      continue;
    }
    final int rowBytes = (passWidth * bitsPerPixel + 7) >> 3;
    total += passHeight * (1 + rowBytes);
  }
  return total;
}

bool _hasValidFilterBytes(
  List<int> inflated, {
  required int width,
  required int height,
  required int bitsPerPixel,
  required int interlace,
}) {
  int offset = 0;
  if (interlace == 0) {
    final int rowBytes = (width * bitsPerPixel + 7) >> 3;
    for (int row = 0; row < height; row++) {
      if (inflated[offset] > 4) {
        return false;
      }
      offset += 1 + rowBytes;
    }
    return offset == inflated.length;
  }
  for (int pass = 0; pass < 7; pass++) {
    final int passWidth = width > _adam7XStart[pass]
        ? (width - _adam7XStart[pass] + _adam7XStep[pass] - 1) ~/
              _adam7XStep[pass]
        : 0;
    final int passHeight = height > _adam7YStart[pass]
        ? (height - _adam7YStart[pass] + _adam7YStep[pass] - 1) ~/
              _adam7YStep[pass]
        : 0;
    if (passWidth == 0 || passHeight == 0) {
      continue;
    }
    final int rowBytes = (passWidth * bitsPerPixel + 7) >> 3;
    for (int row = 0; row < passHeight; row++) {
      if (inflated[offset] > 4) {
        return false;
      }
      offset += 1 + rowBytes;
    }
  }
  return offset == inflated.length;
}

int _readUint32(Uint8List bytes, int offset) {
  return (bytes[offset] << 24) |
      (bytes[offset + 1] << 16) |
      (bytes[offset + 2] << 8) |
      bytes[offset + 3];
}

final List<int> _crcTable = List<int>.generate(256, (int n) {
  int c = n;
  for (int k = 0; k < 8; k++) {
    if ((c & 1) != 0) {
      c = 0xEDB88320 ^ (c >>> 1);
    } else {
      c = c >>> 1;
    }
  }
  return c & 0xFFFFFFFF;
}, growable: false);

int _crc32(Uint8List bytes, int start, int end) {
  int crc = 0xFFFFFFFF;
  for (int i = start; i < end; i++) {
    crc = _crcTable[(crc ^ bytes[i]) & 0xFF] ^ (crc >>> 8);
  }
  return (crc ^ 0xFFFFFFFF) & 0xFFFFFFFF;
}
