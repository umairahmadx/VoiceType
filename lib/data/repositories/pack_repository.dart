import 'package:dio/dio.dart';

import '../../domain/tinyasr_catalog.dart';
import '../services/pack_download_service.dart';

/// Repository coordinating TinyASR language pack downloads via **Dio**.
///
/// Enforces:
/// - Only valid catalog `packId`s can be downloaded or removed.
/// - Cancelling/removing a pack aborts its active Dio `CancelToken` so an
///   in-flight transfer can never resurrect a deleted pack.
class PackRepository {
  PackRepository({required this._downloadService});

  final PackDownloadService _downloadService;
  final Map<String, CancelToken> _activeTokens = {};

  Future<bool> downloadPack({
    required String packId,
    required void Function(double progress) onProgress,
    String? modelsDirectory,
  }) async {
    if (TinyAsrCatalog.packByIdOrNull(packId) == null) {
      throw PackDownloadException('Unknown language pack: $packId');
    }
    cancelDownload(packId);
    final token = CancelToken();
    _activeTokens[packId] = token;
    try {
      await _downloadService.downloadPack(
        packId: packId,
        onProgress: onProgress,
        cancelToken: token,
        modelsDirectory: modelsDirectory,
      );
      if (token.isCancelled || _activeTokens[packId] != token) {
        return false;
      }
      return true;
    } finally {
      if (_activeTokens[packId] == token) {
        _activeTokens.remove(packId);
      }
    }
  }

  void cancelDownload(String packId) {
    final token = _activeTokens.remove(packId);
    if (token != null && !token.isCancelled) {
      token.cancel('Cancelled by user');
    }
  }

  bool canRemove(String packId, {bool diskBacked = false}) {
    final pack = TinyAsrCatalog.packByIdOrNull(packId);
    if (pack == null) return false;
    if (diskBacked) return true;
    return !pack.isPreloaded;
  }

  void dispose() {
    for (final token in _activeTokens.values) {
      if (!token.isCancelled) {
        token.cancel('Repository disposed');
      }
    }
    _activeTokens.clear();
  }
}
