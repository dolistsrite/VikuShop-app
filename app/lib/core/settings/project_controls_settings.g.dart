// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'project_controls_settings.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Whether a project's screen shows its views as a "Views" chip at the
/// end of the chips above the tasks instead of as tabs, and the sort chip
/// says "Sort" instead of the current sort. Device-wide.

@ProviderFor(CompactViewControls)
final compactViewControlsProvider = CompactViewControlsProvider._();

/// Whether a project's screen shows its views as a "Views" chip at the
/// end of the chips above the tasks instead of as tabs, and the sort chip
/// says "Sort" instead of the current sort. Device-wide.
final class CompactViewControlsProvider
    extends $AsyncNotifierProvider<CompactViewControls, bool> {
  /// Whether a project's screen shows its views as a "Views" chip at the
  /// end of the chips above the tasks instead of as tabs, and the sort chip
  /// says "Sort" instead of the current sort. Device-wide.
  CompactViewControlsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'compactViewControlsProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$compactViewControlsHash();

  @$internal
  @override
  CompactViewControls create() => CompactViewControls();
}

String _$compactViewControlsHash() =>
    r'78f92c41562b6d973e2f918ff940136c876a9af0';

/// Whether a project's screen shows its views as a "Views" chip at the
/// end of the chips above the tasks instead of as tabs, and the sort chip
/// says "Sort" instead of the current sort. Device-wide.

abstract class _$CompactViewControls extends $AsyncNotifier<bool> {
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
