import 'dart:io';

import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:flutter_application_1/core/error/failures.dart';
import 'package:flutter_application_1/core/network/api_client.dart';
import 'package:flutter_application_1/core/usecase/usecase.dart';

/// Downloads backend-generated `application/pdf` files with Bearer auth and opens or shares them.
class PdfDownloadService {
  const PdfDownloadService(this._apiClient);

  final ApiClient _apiClient;

  Future<Result<File>> fetchPdf({
    required String path,
    required String fileName,
    Map<String, dynamic>? queryParameters,
  }) async {
    try {
      final bytes = await _apiClient.getBytes(
        path,
        queryParameters: queryParameters,
      );
      final dir = await getTemporaryDirectory();
      final sanitized = fileName.replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_');
      final finalName = sanitized.endsWith('.pdf') ? sanitized : '$sanitized.pdf';
      final file = File('${dir.path}${Platform.pathSeparator}$finalName');
      await file.writeAsBytes(bytes, flush: true);
      return Success(file);
    } catch (e) {
      return FailureResult(mapExceptionToFailure(e));
    }
  }

  Future<Result<String>> openRemotePdf({
    required String path,
    required String fileName,
    Map<String, dynamic>? queryParameters,
    bool share = false,
  }) async {
    final res = await fetchPdf(
      path: path,
      fileName: fileName,
      queryParameters: queryParameters,
    );
    return res.fold(
      onFailure: (f) => FailureResult(f),
      onSuccess: (file) async {
        try {
          if (share) {
            await SharePlus.instance.share(
              ShareParams(files: [XFile(file.path)]),
            );
          } else {
            final result = await OpenFilex.open(file.path);
            if (result.type != ResultType.done &&
                result.type != ResultType.noAppToOpen) {
              return FailureResult(
                CacheFailure(result.message),
              );
            }
            if (result.type == ResultType.noAppToOpen) {
              await SharePlus.instance.share(
                ShareParams(files: [XFile(file.path)]),
              );
            }
          }
          return Success(file.path);
        } catch (e) {
          return FailureResult(CacheFailure('Unable to open PDF: $e'));
        }
      },
    );
  }
}
