import 'package:image_picker/image_picker.dart';

import 'vaccination_card_photo_picker_temp_cleanup.dart';

/// Origin of one vaccination-card photo selection.
enum VaccinationCardPhotoPickSource { camera, gallery }

/// Kind of media reported by the image-picker lost-data API.
enum VaccinationCardLostDataKind { image, video, media }

/// Typed wrapper around the installed `image_picker` lost-data response.
///
/// The plugin's response is mapped explicitly so callers never depend on
/// `image_picker` types directly and never embed temporary paths in errors.
class VaccinationCardLostDataResponse {
  VaccinationCardLostDataResponse({
    List<String> paths = const <String>[],
    this.kind,
    this.pluginException,
    this.isEmpty = false,
  }) : paths = List<String>.unmodifiable(paths);

  const VaccinationCardLostDataResponse.empty()
    : paths = const <String>[],
      kind = null,
      pluginException = null,
      isEmpty = true;

  /// Temporary paths returned by a lost picker result. These are not yet
  /// validated or imported.
  final List<String> paths;

  /// Media kind reported by the plugin, when available.
  final VaccinationCardLostDataKind? kind;

  /// Error reported by the plugin inside the lost-data response. Diagnostics
  /// only; never display its message directly.
  final Object? pluginException;

  /// Whether the plugin had no lost data at all.
  final bool isEmpty;

  bool get hasPluginException => pluginException != null;
}

/// Result surface for vaccination-card photo picking.
///
/// Cancellation is represented by `null` for camera capture and an empty list
/// for gallery selection; it is not an error. Picker/plugin failures are
/// surfaced as [VaccinationCardPhotoPickerException] without embedding
/// temporary file paths in error text.
abstract interface class VaccinationCardPhotoPicker {
  /// Captures one photo with the system camera UI.
  ///
  /// Returns `null` when the user cancels.
  Future<String?> pickFromCamera();

  /// Selects one or more photos from the system gallery UI.
  ///
  /// Returns an empty list when the user cancels. [limit], when provided,
  /// is forwarded to the picker where the platform supports it. Callers that
  /// enforce the attachment count should pass the remaining capacity computed
  /// from the CP7.1 attachment repository.
  Future<List<String>> pickFromGallery({int? limit});

  /// Retrieves one-time lost data left behind when Android destroyed the
  /// activity while the system picker UI was open.
  ///
  /// Implementations must not throw on platforms that do not support lost
  /// data; they return [VaccinationCardLostDataResponse.empty] there.
  Future<VaccinationCardLostDataResponse> retrieveLostData();
}

/// Image-picker-backed implementation using only the locked `image_picker`
/// dependency and its default system picker behavior.
///
/// The approved image settings are always applied: `maxWidth: 1600` and
/// `imageQuality: 85`. Full metadata requests are disabled; stored copies are
/// still decoded and re-encoded locally by the vaccination-card photo storage
/// service before persistence.
class ImagePickerVaccinationCardPhotoPicker
    implements VaccinationCardPhotoPicker {
  ImagePickerVaccinationCardPhotoPicker({
    ImagePicker? imagePicker,
    VaccinationCardPhotoPickerTempCleanup? tempCleanup,
  }) : _imagePicker = imagePicker ?? ImagePicker(),
       _tempCleanup = tempCleanup ?? VaccinationCardPhotoPickerTempCleanup();

  static const double maxWidth = 1600;
  static const int imageQuality = 85;
  static const bool requestFullMetadata = false;

  final ImagePicker _imagePicker;
  final VaccinationCardPhotoPickerTempCleanup _tempCleanup;

  @override
  Future<String?> pickFromCamera() async {
    try {
      final XFile? picked = await _imagePicker.pickImage(
        source: ImageSource.camera,
        maxWidth: maxWidth,
        imageQuality: imageQuality,
        requestFullMetadata: requestFullMetadata,
      );
      if (picked == null) {
        return null;
      }
      return _requireNonEmptyPath(
        picked,
        VaccinationCardPhotoPickSource.camera,
      );
    } on VaccinationCardPhotoPickerException {
      rethrow;
    } catch (error) {
      throw VaccinationCardPhotoPickerException(
        source: VaccinationCardPhotoPickSource.camera,
        cause: error,
      );
    }
  }

  @override
  Future<List<String>> pickFromGallery({int? limit}) async {
    if (limit != null && limit < 1) {
      throw ArgumentError.value(limit, 'limit', 'cannot be lower than 1');
    }
    final List<String> paths = <String>[];
    try {
      final List<XFile> picked = await _imagePicker.pickMultiImage(
        maxWidth: maxWidth,
        imageQuality: imageQuality,
        limit: limit,
        requestFullMetadata: requestFullMetadata,
      );
      if (picked.isEmpty) {
        return const <String>[];
      }
      for (final XFile file in picked) {
        paths.add(
          _requireNonEmptyPath(file, VaccinationCardPhotoPickSource.gallery),
        );
      }
      return List<String>.unmodifiable(paths);
    } on VaccinationCardPhotoPickerException {
      await _discardUnreturnedPaths(paths);
      rethrow;
    } catch (error) {
      await _discardUnreturnedPaths(paths);
      throw VaccinationCardPhotoPickerException(
        source: VaccinationCardPhotoPickSource.gallery,
        cause: error,
      );
    }
  }

  @override
  Future<VaccinationCardLostDataResponse> retrieveLostData() async {
    final LostDataResponse response;
    try {
      response = await _imagePicker.retrieveLostData();
    } on UnimplementedError {
      // The installed image_picker documents that retrieveLostData throws
      // UnimplementedError on non-Android platforms.
      return const VaccinationCardLostDataResponse.empty();
    } catch (error) {
      throw VaccinationCardLostDataPickerException(cause: error);
    }

    if (response.isEmpty) {
      return const VaccinationCardLostDataResponse.empty();
    }

    final List<String> paths = <String>[];
    final List<XFile>? multiFiles = response.files;
    if (multiFiles != null) {
      for (final XFile file in multiFiles) {
        paths.add(file.path.trim());
      }
    }
    if (paths.isEmpty && response.file != null) {
      paths.add(response.file!.path.trim());
    }

    return VaccinationCardLostDataResponse(
      paths: paths,
      kind: _mapKind(response.type),
      pluginException: response.exception,
    );
  }

  VaccinationCardLostDataKind? _mapKind(RetrieveType? type) {
    if (type == null) {
      return null;
    }
    return switch (type) {
      RetrieveType.image => VaccinationCardLostDataKind.image,
      RetrieveType.video => VaccinationCardLostDataKind.video,
      RetrieveType.media => VaccinationCardLostDataKind.media,
    };
  }

  Future<void> _discardUnreturnedPaths(List<String> paths) async {
    for (final String path in paths) {
      try {
        await _tempCleanup.deleteTemporaryFile(path);
      } catch (_) {
        // Cleanup failure must not replace the typed picker error.
      }
    }
  }

  String _requireNonEmptyPath(
    XFile file,
    VaccinationCardPhotoPickSource source,
  ) {
    final String path = file.path.trim();
    if (path.isEmpty) {
      throw VaccinationCardPhotoPickerException(source: source);
    }
    return path;
  }
}

/// Picker failure wrapper. Cancellation never uses this exception.
class VaccinationCardPhotoPickerException implements Exception {
  const VaccinationCardPhotoPickerException({required this.source, this.cause});

  final VaccinationCardPhotoPickSource source;
  final Object? cause;

  @override
  String toString() =>
      'VaccinationCardPhotoPickerException(source: ${source.name})';
}

/// Failure raised when the plugin cannot retrieve lost data at all.
///
/// Diagnostics intentionally omit plugin error text and temporary paths.
class VaccinationCardLostDataPickerException implements Exception {
  const VaccinationCardLostDataPickerException({this.cause});

  final Object? cause;

  @override
  String toString() => 'VaccinationCardLostDataPickerException';
}
