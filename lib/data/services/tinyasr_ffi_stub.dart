/// Stub implementation for platforms without `dart:ffi` (e.g. Web).
class TinyAsrNativeBindings {
  TinyAsrNativeBindings._();

  static String? get lastLoadError => 'Native FFI is unavailable on this platform.';

  static TinyAsrNativeBindings? tryLoad() => null;

  bool get isAvailable => false;

  int version() => 0;

  String? loadModelInfo({
    required String modelPath,
    required String vadPath,
    String? paraPath,
    int threads = 2,
  }) {
    return lastLoadError;
  }
}
