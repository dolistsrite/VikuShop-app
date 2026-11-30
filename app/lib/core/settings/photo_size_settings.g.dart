// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'photo_size_settings.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Whether photos from the camera and the photo picker shrink before they
/// are attached, device-wide, to spare the server's storage.

@ProviderFor(ShrinkPhotos)
final shrinkPhotosProvider = ShrinkPhotosProvider._();

/// Whether photos from the camera and the photo picker shrink before they
/// are attached, device-wide, to spare the server's storage.
final class ShrinkPhotosProvider
    extends $AsyncNotifierProvider<ShrinkPhotos, bool> {
  /// Whether photos from the camera and the photo picker shrink before they
  /// are attached, device-wide, to spare the server's storage.
  ShrinkPhotosProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'shrinkPhotosProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$shrinkPhotosHash();

  @$internal
  @override
  ShrinkPhotos create() => ShrinkPhotos();
}

String _$shrinkPhotosHash() => r'b81effae9cacc95938e5adc010d4e014ad8ed83e';

/// Whether photos from the camera and the photo picker shrink before they
/// are attached, device-wide, to spare the server's storage.

abstract class _$ShrinkPhotos extends $AsyncNotifier<bool> {
  FutureOr<bool> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<AsyncValue<bool>, bool>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<bool>, bool>,
              AsyncValue<bool>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
