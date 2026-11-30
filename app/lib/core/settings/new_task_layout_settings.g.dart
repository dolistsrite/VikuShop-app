// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'new_task_layout_settings.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Whether the new task sheet puts the start date, the due date and the
/// priority side by side, each a button that opens its choices, instead
/// of a row of chips for the due date and one for the priority.
/// Device-wide.

@ProviderFor(CompactNewTask)
final compactNewTaskProvider = CompactNewTaskProvider._();

/// Whether the new task sheet puts the start date, the due date and the
/// priority side by side, each a button that opens its choices, instead
/// of a row of chips for the due date and one for the priority.
/// Device-wide.
final class CompactNewTaskProvider
    extends $AsyncNotifierProvider<CompactNewTask, bool> {
  /// Whether the new task sheet puts the start date, the due date and the
  /// priority side by side, each a button that opens its choices, instead
  /// of a row of chips for the due date and one for the priority.
  /// Device-wide.
  CompactNewTaskProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'compactNewTaskProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$compactNewTaskHash();

  @$internal
  @override
  CompactNewTask create() => CompactNewTask();
}

String _$compactNewTaskHash() => r'7d9b9de74e57f22868f309353a9fbbd39c4888c3';

/// Whether the new task sheet puts the start date, the due date and the
/// priority side by side, each a button that opens its choices, instead
/// of a row of chips for the due date and one for the priority.
/// Device-wide.

abstract class _$CompactNewTask extends $AsyncNotifier<bool> {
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
