// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'start_location.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Where the splash leads once the account is synced and the notification
/// setup is behind it: the start screen picked on this device, for the last
/// list the active account's project opened last, else the overview. Kept
/// alive, so that bootstrap's read before the first frame is the router's.

@ProviderFor(startLocation)
final startLocationProvider = StartLocationProvider._();

/// Where the splash leads once the account is synced and the notification
/// setup is behind it: the start screen picked on this device, for the last
/// list the active account's project opened last, else the overview. Kept
/// alive, so that bootstrap's read before the first frame is the router's.

final class StartLocationProvider
    extends $FunctionalProvider<AsyncValue<String>, String, FutureOr<String>>
    with $FutureModifier<String>, $FutureProvider<String> {
  /// Where the splash leads once the account is synced and the notification
  /// setup is behind it: the start screen picked on this device, for the last
  /// list the active account's project opened last, else the overview. Kept
  /// alive, so that bootstrap's read before the first frame is the router's.
  StartLocationProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'startLocationProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$startLocationHash();

  @$internal
  @override
  $FutureProviderElement<String> $createElement($ProviderPointer pointer) =>
      $FutureProviderElement(pointer);

  @override
  FutureOr<String> create(Ref ref) {
    return startLocation(ref);
  }
}

String _$startLocationHash() => r'fb9f5a04469d052384b630acce6f693c89e4ef10';
