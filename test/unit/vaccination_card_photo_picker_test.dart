import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as p;
import 'package:semaforo_respiratorio/features/vaccination/data/vaccination_card_photo_picker.dart';
import 'package:semaforo_respiratorio/features/vaccination/data/vaccination_card_photo_picker_temp_cleanup.dart';

void main() {
  late _FakeImagePicker fakePicker;
  late ImagePickerVaccinationCardPhotoPicker picker;

  setUp(() {
    fakePicker = _FakeImagePicker();
    picker = ImagePickerVaccinationCardPhotoPicker(imagePicker: fakePicker);
  });

  test('uses approved image defaults', () {
    expect(ImagePickerVaccinationCardPhotoPicker.maxWidth, 1600);
    expect(ImagePickerVaccinationCardPhotoPicker.imageQuality, 85);
    expect(ImagePickerVaccinationCardPhotoPicker.requestFullMetadata, isFalse);
  });

  test('camera capture returns picked path with approved settings', () async {
    fakePicker.imageResult = XFile('/tmp/picker/camera-capture.jpg');

    final String? path = await picker.pickFromCamera();

    expect(path, '/tmp/picker/camera-capture.jpg');
    expect(fakePicker.imageCalls, 1);
    expect(fakePicker.lastImageSource, ImageSource.camera);
    expect(fakePicker.lastMaxWidth, 1600);
    expect(fakePicker.lastMaxHeight, isNull);
    expect(fakePicker.lastImageQuality, 85);
    expect(fakePicker.lastRequestFullMetadata, isFalse);
    expect(fakePicker.multiCalls, 0);
  });

  test('camera cancellation returns null without throwing', () async {
    fakePicker.imageResult = null;

    final String? path = await picker.pickFromCamera();

    expect(path, isNull);
    expect(fakePicker.imageCalls, 1);
  });

  test('gallery supports multiple selection and forwards limit', () async {
    fakePicker.multiResult = <XFile>[
      XFile('/tmp/picker/one.jpg'),
      XFile('/tmp/picker/two.png'),
    ];

    final List<String> paths = await picker.pickFromGallery(limit: 7);

    expect(paths, <String>['/tmp/picker/one.jpg', '/tmp/picker/two.png']);
    expect(fakePicker.multiCalls, 1);
    expect(fakePicker.lastMultiMaxWidth, 1600);
    expect(fakePicker.lastMultiMaxHeight, isNull);
    expect(fakePicker.lastMultiImageQuality, 85);
    expect(fakePicker.lastLimit, 7);
    expect(fakePicker.lastMultiRequestFullMetadata, isFalse);
    expect(fakePicker.imageCalls, 0);
  });

  test('gallery without limit forwards null limit', () async {
    fakePicker.multiResult = <XFile>[XFile('/tmp/picker/one.jpg')];

    final List<String> paths = await picker.pickFromGallery();

    expect(paths, <String>['/tmp/picker/one.jpg']);
    expect(fakePicker.lastLimit, isNull);
  });

  test('gallery cancellation returns an empty list without throwing', () async {
    fakePicker.multiResult = const <XFile>[];

    final List<String> paths = await picker.pickFromGallery(limit: 12);

    expect(paths, isEmpty);
    expect(fakePicker.multiCalls, 1);
  });

  test('gallery accepts a limit of one and validates lower limits', () async {
    fakePicker.multiResult = <XFile>[XFile('/tmp/picker/only.jpg')];

    final List<String> paths = await picker.pickFromGallery(limit: 1);

    expect(paths, <String>['/tmp/picker/only.jpg']);
    expect(fakePicker.lastLimit, 1);

    await expectLater(picker.pickFromGallery(limit: 0), throwsArgumentError);
    await expectLater(picker.pickFromGallery(limit: -1), throwsArgumentError);
    expect(fakePicker.multiCalls, 1);
  });

  test('camera picker exceptions become typed picker errors', () async {
    fakePicker.imageError = PlatformException(
      code: 'camera_access_denied',
      message: 'secret temporary path /tmp/private/photo.jpg',
    );

    await expectLater(
      picker.pickFromCamera(),
      throwsA(
        isA<VaccinationCardPhotoPickerException>()
            .having(
              (VaccinationCardPhotoPickerException e) => e.source,
              'source',
              VaccinationCardPhotoPickSource.camera,
            )
            .having(
              (VaccinationCardPhotoPickerException e) => e.toString(),
              'toString',
              isNot(contains('/tmp/private')),
            ),
      ),
    );
  });

  test('gallery picker exceptions become typed picker errors', () async {
    fakePicker.multiError = StateError('unexpected plugin failure');

    await expectLater(
      picker.pickFromGallery(limit: 4),
      throwsA(
        isA<VaccinationCardPhotoPickerException>().having(
          (VaccinationCardPhotoPickerException e) => e.source,
          'source',
          VaccinationCardPhotoPickSource.gallery,
        ),
      ),
    );
  });

  test('empty picker paths are rejected as picker failures', () async {
    fakePicker.imageResult = XFile('   ');
    await expectLater(
      picker.pickFromCamera(),
      throwsA(isA<VaccinationCardPhotoPickerException>()),
    );

    fakePicker.multiResult = <XFile>[XFile('/tmp/picker/valid.jpg'), XFile('')];
    await expectLater(
      picker.pickFromGallery(limit: 2),
      throwsA(isA<VaccinationCardPhotoPickerException>()),
    );
  });

  test('lost data empty response maps to empty typed response', () async {
    fakePicker.lostDataResult = LostDataResponse.empty();

    final VaccinationCardLostDataResponse response = await picker
        .retrieveLostData();

    expect(fakePicker.lostDataCalls, 1);
    expect(response.isEmpty, isTrue);
    expect(response.paths, isEmpty);
    expect(response.kind, isNull);
    expect(response.hasPluginException, isFalse);
  });

  test('lost data multi-image files map to paths once', () async {
    fakePicker.lostDataResult = LostDataResponse(
      files: <XFile>[
        XFile('/tmp/picker/one.jpg'),
        XFile('/tmp/picker/two.png'),
      ],
      file: XFile('/tmp/picker/two.png'),
      type: RetrieveType.image,
    );

    final VaccinationCardLostDataResponse response = await picker
        .retrieveLostData();

    expect(response.isEmpty, isFalse);
    expect(response.paths, <String>[
      '/tmp/picker/one.jpg',
      '/tmp/picker/two.png',
    ]);
    expect(response.kind, VaccinationCardLostDataKind.image);
    expect(response.hasPluginException, isFalse);
  });

  test('lost data single file falls back when files is null', () async {
    fakePicker.lostDataResult = LostDataResponse(
      file: XFile('  /tmp/picker/single.jpg  '),
      type: RetrieveType.media,
    );

    final VaccinationCardLostDataResponse response = await picker
        .retrieveLostData();

    expect(response.isEmpty, isFalse);
    expect(response.paths, <String>['/tmp/picker/single.jpg']);
    expect(response.kind, VaccinationCardLostDataKind.media);
  });

  test('lost data plugin exception is preserved without paths', () async {
    fakePicker.lostDataResult = LostDataResponse(
      exception: PlatformException(
        code: 'lost_error',
        message: 'secret /tmp/private/path.jpg',
      ),
      type: RetrieveType.image,
    );

    final VaccinationCardLostDataResponse response = await picker
        .retrieveLostData();

    expect(response.isEmpty, isFalse);
    expect(response.paths, isEmpty);
    expect(response.hasPluginException, isTrue);
    expect(response.kind, VaccinationCardLostDataKind.image);
    expect(response.toString(), isNot(contains('/tmp/private')));
  });

  test('lost data video kind maps explicitly', () async {
    fakePicker.lostDataResult = LostDataResponse(
      file: XFile('/tmp/picker/video.mp4'),
      type: RetrieveType.video,
    );

    final VaccinationCardLostDataResponse response = await picker
        .retrieveLostData();

    expect(response.kind, VaccinationCardLostDataKind.video);
    expect(response.paths, <String>['/tmp/picker/video.mp4']);
  });

  test('lost data UnimplementedError maps to empty response', () async {
    fakePicker.lostDataError = UnimplementedError('not Android');

    final VaccinationCardLostDataResponse response = await picker
        .retrieveLostData();

    expect(response.isEmpty, isTrue);
    expect(response.paths, isEmpty);
    expect(fakePicker.lostDataCalls, 1);
  });

  test('lost data retrieval errors become typed without leaking paths', () async {
    fakePicker.lostDataError = PlatformException(
      code: 'retrieve_failed',
      message: 'secret /tmp/private/photo.jpg',
    );

    await expectLater(
      picker.retrieveLostData(),
      throwsA(
        isA<VaccinationCardLostDataPickerException>().having(
          (VaccinationCardLostDataPickerException e) => e.toString(),
          'toString',
          isNot(contains('/tmp/private')),
        ),
      ),
    );
  });

  test(
    'gallery validation failure cleans earlier app-owned temporary picks',
    () async {
      final Directory tempRoot = await Directory.systemTemp.createTemp(
        'semaforo_vcard_picker_selection_',
      );
      addTearDown(() async {
        if (await tempRoot.exists()) {
          await tempRoot.delete(recursive: true);
        }
      });
      final File firstTempFile = File(
        p.join(tempRoot.path, 'first-picked.jpg'),
      );
      await firstTempFile.writeAsBytes(<int>[1, 2, 3], flush: true);
      final VaccinationCardPhotoPickerTempCleanup cleanup =
          VaccinationCardPhotoPickerTempCleanup(
            temporaryDirectoryProvider: () async => tempRoot,
          );
      final ImagePickerVaccinationCardPhotoPicker configuredPicker =
          ImagePickerVaccinationCardPhotoPicker(
            imagePicker: fakePicker,
            tempCleanup: cleanup,
          );
      fakePicker.multiResult = <XFile>[
        XFile(firstTempFile.path),
        XFile('   '),
      ];

      await expectLater(
        configuredPicker.pickFromGallery(limit: 2),
        throwsA(isA<VaccinationCardPhotoPickerException>()),
      );

      expect(await firstTempFile.exists(), isFalse);
    },
  );
}

class _FakeImagePicker extends ImagePicker {
  XFile? imageResult;
  List<XFile> multiResult = const <XFile>[];
  Object? imageError;
  Object? multiError;
  LostDataResponse lostDataResult = LostDataResponse.empty();
  Object? lostDataError;

  int imageCalls = 0;
  int multiCalls = 0;
  int lostDataCalls = 0;
  ImageSource? lastImageSource;
  double? lastMaxWidth;
  double? lastMaxHeight;
  int? lastImageQuality;
  bool? lastRequestFullMetadata;
  double? lastMultiMaxWidth;
  double? lastMultiMaxHeight;
  int? lastMultiImageQuality;
  int? lastLimit;
  bool? lastMultiRequestFullMetadata;

  @override
  Future<XFile?> pickImage({
    required ImageSource source,
    double? maxWidth,
    double? maxHeight,
    int? imageQuality,
    CameraDevice preferredCameraDevice = CameraDevice.rear,
    bool requestFullMetadata = true,
  }) async {
    imageCalls++;
    lastImageSource = source;
    lastMaxWidth = maxWidth;
    lastMaxHeight = maxHeight;
    lastImageQuality = imageQuality;
    lastRequestFullMetadata = requestFullMetadata;
    if (imageError != null) {
      throw imageError!;
    }
    return imageResult;
  }

  @override
  Future<List<XFile>> pickMultiImage({
    double? maxWidth,
    double? maxHeight,
    int? imageQuality,
    int? limit,
    bool requestFullMetadata = true,
  }) async {
    multiCalls++;
    lastMultiMaxWidth = maxWidth;
    lastMultiMaxHeight = maxHeight;
    lastMultiImageQuality = imageQuality;
    lastLimit = limit;
    lastMultiRequestFullMetadata = requestFullMetadata;
    if (multiError != null) {
      throw multiError!;
    }
    return multiResult;
  }

  @override
  Future<LostDataResponse> retrieveLostData() async {
    lostDataCalls++;
    if (lostDataError != null) {
      throw lostDataError!;
    }
    return lostDataResult;
  }
}
