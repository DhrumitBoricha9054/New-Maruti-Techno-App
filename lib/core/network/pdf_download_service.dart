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

  Future<Result<File>> fetchFile({
    required String path,
    required String fileName,
    String defaultExtension = '.pdf',
    Map<String, dynamic>? queryParameters,
  }) async {
    try {
      final bytes = await _apiClient.getBytes(
        path,
        queryParameters: queryParameters,
      );
      final dir = await getTemporaryDirectory();
      final sanitized = fileName.replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_');
      final hasExt = sanitized.contains('.') &&
          !sanitized.endsWith('.');
      final finalName = hasExt ? sanitized : '$sanitized$defaultExtension';
      final file = File('${dir.path}${Platform.pathSeparator}$finalName');
      await file.writeAsBytes(bytes, flush: true);
      return Success(file);
    } catch (e) {
      return FailureResult(mapExceptionToFailure(e));
    }
  }

  Future<Result<File>> fetchPdf({
    required String path,
    required String fileName,
    Map<String, dynamic>? queryParameters,
  }) {
    return fetchFile(
      path: path,
      fileName: fileName,
      defaultExtension: '.pdf',
      queryParameters: queryParameters,
    );
  }

  Future<Result<String>> openRemoteFile({
    required String path,
    required String fileName,
    String defaultExtension = '.pdf',
    Map<String, dynamic>? queryParameters,
    bool share = false,
  }) async {
    final res = await fetchFile(
      path: path,
      fileName: fileName,
      defaultExtension: defaultExtension,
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
          return FailureResult(CacheFailure('Unable to open file: $e'));
        }
      },
    );
  }

  Future<Result<String>> openRemotePdf({
    required String path,
    required String fileName,
    Map<String, dynamic>? queryParameters,
    bool share = false,
  }) {
    return openRemoteFile(
      path: path,
      fileName: fileName,
      defaultExtension: '.pdf',
      queryParameters: queryParameters,
      share: share,
    );
  }

  /// Creates an opaque permanent `/s/<token>` PDF share link via
  /// `POST /api/share/pdf` and opens the native share sheet for WhatsApp/apps.
  Future<Result<String>> createAndSharePdfLink({
    required String pdfType,
    int? outwardId,
    int? piId,
    int? employeeId,
    int? customerId,
    Map<String, dynamic>? extra,
    String? shareSubject,
  }) async {
    try {
      final body = <String, dynamic>{
        'pdfType': pdfType,
        'outwardId': ?outwardId,
        'piId': ?piId,
        'employeeId': ?employeeId,
        'customerId': ?customerId,
        ...?extra,
      };
      final json = await _apiClient.post('/api/share/pdf', data: body);
      final rawUrl =
          (json['url'] ?? json['shareUrl'] ?? json['path'] ?? '').toString().trim();
      final token = (json['token'] ?? '').toString().trim();

      String resolvedUrl = rawUrl.isNotEmpty
          ? rawUrl
          : (token.isNotEmpty ? '/s/$token' : '');
      if (resolvedUrl.isEmpty) {
        return const FailureResult(
          ServerFailure('Server did not return a share link.'),
        );
      }
      if (resolvedUrl.startsWith('/')) {
        final base = _apiClient.baseUrl.replaceFirst(RegExp(r'/+$'), '');
        resolvedUrl = '$base$resolvedUrl';
      }

      await SharePlus.instance.share(
        ShareParams(
          text: shareSubject != null && shareSubject.trim().isNotEmpty
              ? '$shareSubject\n$resolvedUrl'
              : resolvedUrl,
          subject: shareSubject,
        ),
      );
      return Success(resolvedUrl);
    } catch (e) {
      return FailureResult(mapExceptionToFailure(e));
    }
  }
}
