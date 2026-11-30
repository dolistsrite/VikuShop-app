// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'task_detail_layout_settings.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Whether the sheet with a task's details opens at its full height
/// instead of two thirds of the screen, so that it does not grow while it
/// is used. Device-wide; the sheet is Android's.

@ProviderFor(FullHeightTaskDetail)
final fullHeightTaskDetailProvider = FullHeightTaskDetailProvider._();

/// Whether the sheet with a task's details opens at its full height
/// instead of two thirds of the screen, so that it does not grow while it
/// is used. Device-wide; the sheet is Android's.
final class FullHeightTaskDetailProvider
    extends $AsyncNotifierProvider<FullHeightTaskDetail, bool> {
  /// Whether the sheet with a task's details opens at its full height
  /// instead of two thirds of the screen, so that it does not grow while it
  /// is used. Device-wide; the sheet is Android's.
  FullHeightTaskDetailProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'fullHeightTaskDetailProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$fullHeightTaskDetailHash();

  @$internal
  @override
  FullHeightTaskDetail create() => FullHeightTaskDetail();
}

String _$fullHeightTaskDetailHash() =>
    r'4b80189f081345f8ba9ade455698fd182f984bb5';

/// Whether the sheet with a task's details opens at its full height
/// instead of two thirds of the screen, so that it does not grow while it
/// is used. Device-wide; the sheet is Android's.

abstract class _$FullHeightTaskDetail extends $AsyncNotifier<bool> {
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
