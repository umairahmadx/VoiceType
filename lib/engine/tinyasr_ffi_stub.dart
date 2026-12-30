/// Stub implementation for platforms without `dart:ffi` (e.g. Web).
///
/// On Web, TinyASR runs via WebAssembly (`dkaraush.github.io/tinyasr/web/`).
class TinyAsrNativeBindings {
  TinyAsrNativeBindings._();

  static TinyAsrNativeBindings? tryLoad() => null;

  bool get isAvailable => false;

  int version() => 0;

  String? loadModelInfo({
    required String modelPath,
    required String vadPath,
    String? paraPath,
    int threads = 2,
  }) {
    return 'Native FFI is unavailable on this platform (use WebAssembly or Demo mode).';
  }
}
