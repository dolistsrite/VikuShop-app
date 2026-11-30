// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'subtask_display_settings.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The device-wide place for subtasks, the list unless another was picked.

@ProviderFor(SubtaskDisplayChoice)
final subtaskDisplayChoiceProvider = SubtaskDisplayChoiceProvider._();

/// The device-wide place for subtasks, the list unless another was picked.
final class SubtaskDisplayChoiceProvider
    extends $AsyncNotifierProvider<SubtaskDisplayChoice, SubtaskDisplay> {
  /// The device-wide place for subtasks, the list unless another was picked.
  SubtaskDisplayChoiceProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'subtaskDisplayChoiceProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$subtaskDisplayChoiceHash();

  @$internal
  @override
  SubtaskDisplayChoice create() => SubtaskDisplayChoice();
}

String _$subtaskDisplayChoiceHash() =>
    r'f0fa06e854a49c19584ae4115f8d18895d6cabd9';

/// The device-wide place for subtasks, the list unless another was picked.

abstract class _$SubtaskDisplayChoice extends $AsyncNotifier<SubtaskDisplay> {
  FutureOr<SubtaskDisplay> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<AsyncValue<SubtaskDisplay>, SubtaskDisplay>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<SubtaskDisplay>, SubtaskDisplay>,
              AsyncValue<SubtaskDisplay>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
