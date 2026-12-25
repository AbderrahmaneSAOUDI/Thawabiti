import 'dart:convert';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';

const int maxExternalBackupBytes = 32 * 1024 * 1024;

enum FilePickStatus { success, cancelled, failed }

enum FilePickError { platformError, tooLarge, invalidEncoding, emptyFile }

final class ExportPickResult {
  const ExportPickResult({required this.status, this.uri, this.error});
  final FilePickStatus status;
  final Uri? uri;
  final FilePickError? error;
}

final class ImportPickResult {
  const ImportPickResult({required this.status, this.content, this.error});
  final FilePickStatus status;
  final String? content;
  final FilePickError? error;
}

/// Narrow testable boundary around platform file pickers for `.thawabiti` files.
abstract interface class BackupFilePicker {
  Future<ExportPickResult> saveEncryptedExport({
    required String fileName,
    required String envelopeJson,
  });

  Future<ImportPickResult> pickEncryptedImport();
}

/// Free cross-platform SAF/native implementation backed by `file_picker`.
final class DeviceBackupFilePicker implements BackupFilePicker {
  const DeviceBackupFilePicker();

  @override
  Future<ExportPickResult> saveEncryptedExport({
    required String fileName,
    required String envelopeJson,
  }) async {
    try {
      final bytes = Uint8List.fromList(utf8.encode(envelopeJson));
      final savedUri = await FilePicker.saveFile(
        fileName: fileName,
        bytes: bytes,
        mimeType: 'application/octet-stream',
      );
      if (savedUri == null) {
        return const ExportPickResult(status: FilePickStatus.cancelled);
      }
      return ExportPickResult(status: FilePickStatus.success, uri: savedUri);
    } catch (_) {
      return const ExportPickResult(
        status: FilePickStatus.failed,
        error: FilePickError.platformError,
      );
    }
  }

  @override
  Future<ImportPickResult> pickEncryptedImport() async {
    try {
      final files = await FilePicker.pickFiles(type: FileType.any);
      if (files.isEmpty) {
        return const ImportPickResult(status: FilePickStatus.cancelled);
      }
      final file = files.first;
      final knownSize = await file.length();
      if (knownSize != null && knownSize > maxExternalBackupBytes) {
        return const ImportPickResult(
          status: FilePickStatus.failed,
          error: FilePickError.tooLarge,
        );
      }
      final bytes = await file.readAsBytes();
      if (bytes.isEmpty) {
        return const ImportPickResult(
          status: FilePickStatus.failed,
          error: FilePickError.emptyFile,
        );
      }
      if (bytes.length > maxExternalBackupBytes) {
        return const ImportPickResult(
          status: FilePickStatus.failed,
          error: FilePickError.tooLarge,
        );
      }
      final String text;
      try {
        text = utf8.decode(bytes);
      } on FormatException {
        return const ImportPickResult(
          status: FilePickStatus.failed,
          error: FilePickError.invalidEncoding,
        );
      }
      return ImportPickResult(status: FilePickStatus.success, content: text);
    } catch (_) {
      return const ImportPickResult(
        status: FilePickStatus.failed,
        error: FilePickError.platformError,
      );
    }
  }
}
