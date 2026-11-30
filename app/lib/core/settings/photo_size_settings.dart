import 'package:logging/logging.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:vikunja_mobile/core/auth/auth_providers.dart';

part 'photo_size_settings.g.dart';

final _log = Logger('PhotoSize');

const shrinkPhotosKey = 'photos.shrink';

/// Whether photos shrink before upload where nothing was picked on this
/// device yet.
const shrinkPhotosByDefault = false;

/// The longest side a shrunk photo keeps, in pixels: enough to tell a
/// product on a shelf, a small part of a phone camera's.
const shrunkPhotoMaxSide = 1600.0;

/// The JPEG quality a shrunk photo is stored with, out of 100.
const shrunkPhotoQuality = 80;

/// Whether photos from the camera and the photo picker shrink before they
/// are attached, device-wide, to spare the server's storage.
@Riverpod(keepAlive: true)
class ShrinkPhotos extends _$ShrinkPhotos {
  @override
  Future<bool> build() async {
    final stored = await ref
        .watch(preferencesStoreProvider)
        .getString(shrinkPhotosKey);
    return switch (stored) {
      'true' => true,
      'false' => false,
      _ => shrinkPhotosByDefault,
    };
  }

  Future<void> set({required bool enabled}) async {
    state = AsyncData(enabled);
    try {
      await ref
          .read(preferencesStoreProvider)
          .setString(shrinkPhotosKey, '$enabled');
    } on Object catch (error) {
      _log.warning('Could not store the photo size: ${error.runtimeType}');
    }
  }
}
