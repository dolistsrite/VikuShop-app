// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'start_screen_settings.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The device-wide start screen, the overview unless another was picked.

@ProviderFor(StartScreenChoice)
final startScreenChoiceProvider = StartScreenChoiceProvider._();

/// The device-wide start screen, the overview unless another was picked.
final class StartScreenChoiceProvider
    extends $AsyncNotifierProvider<StartScreenChoice, StartScreen> {
  /// The device-wide start screen, the overview unless another was picked.
  StartScreenChoiceProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'startScreenChoiceProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$startScreenChoiceHash();

  @$internal
  @override
  StartScreenChoice create() => StartScreenChoice();
}

String _$startScreenChoiceHash() => r'685765a6fe68d9ac28f7385fa9e005fba7d4a5ad';

/// The device-wide start screen, the overview unless another was picked.

abstract class _$StartScreenChoice extends $AsyncNotifier<StartScreen> {
  FutureOr<StartScreen> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<AsyncValue<StartScreen>, StartScreen>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<StartScreen>, StartScreen>,
              AsyncValue<StartScreen>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
