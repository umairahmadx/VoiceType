import 'dart:io';

/// Real disk-backed store for TinyASR models (`dart:io`).
///
/// Downloads land as `<dir>/<targetName>.gz.part`, are verified for gzip magic
/// bytes (`0x1F, 0x8B`), decompressed atomically to `<dir>/<targetName>.part`,
/// and renamed into place so TinyASR never sees a half-written model file.
class PackFileStore {
  const PackFileStore();

  bool get supportsDiskStorage => true;

  Future<void> ensureDirectory(String dirPath) async {
    final dir = Directory(dirPath);
    if (!dir.existsSync()) {
      await dir.create(recursive: true);
    }
  }

  Future<bool> hasValidFile(String dirPath, String fileName, int minBytes) async {
    final file = File('$dirPath/$fileName');
    if (!file.existsSync()) return false;
    final stat = await file.stat();
    return stat.size >= minBytes;
  }

  String tempGzPath(String dirPath, String targetFileName) =>
      '$dirPath/$targetFileName.gz.part';

  Future<void> gunzipAndCommit({
    required String gzPartPath,
    required String dirPath,
    required String targetFileName,
  }) async {
    final gzFile = File(gzPartPath);
    if (!gzFile.existsSync()) {
      throw const FileSystemException('Downloaded gzip file is missing');
    }

    final raf = await gzFile.open();
    final List<int> header;
    try {
      header = await raf.read(2);
    } finally {
      await raf.close();
    }
    if (header.length < 2 || header[0] != 0x1F || header[1] != 0x8B) {
      await deleteIfExists(gzPartPath);
      throw const FormatException(
        'Invalid gzip archive (missing 0x1F 0x8B header)',
      );
    }

    final outPartPath = '$dirPath/$targetFileName.part';
    final outFinalPath = '$dirPath/$targetFileName';
    final outPartFile = File(outPartPath);
    final sink = outPartFile.openWrite();
    try {
      await gzFile.openRead().transform(gzip.decoder).pipe(sink);
    } on Object {
      await deleteIfExists(outPartPath);
      await deleteIfExists(gzPartPath);
      rethrow;
    }

    await deleteIfExists(gzPartPath);

    final outFinalFile = File(outFinalPath);
    if (outFinalFile.existsSync()) {
      await outFinalFile.delete();
    }
    await outPartFile.rename(outFinalPath);
  }

  Future<void> deleteIfExists(String path) async {
    final file = File(path);
    if (file.existsSync()) {
      try {
        await file.delete();
      } on FileSystemException {
        // Ignore cleanup races.
      }
    }
  }
}
