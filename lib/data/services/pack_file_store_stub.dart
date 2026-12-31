/// Web/non-IO stub where direct filesystem persistence is unavailable.
class PackFileStore {
  const PackFileStore();

  bool get supportsDiskStorage => false;

  Future<void> ensureDirectory(String dirPath) async {}

  Future<bool> hasValidFile(
    String dirPath,
    String fileName,
    int minBytes,
  ) async =>
      false;

  String tempGzPath(String dirPath, String targetFileName) =>
      '$dirPath/$targetFileName.gz.part';

  Future<void> gunzipAndCommit({
    required String gzPartPath,
    required String dirPath,
    required String targetFileName,
  }) async {}

  Future<void> deleteIfExists(String path) async {}
}
