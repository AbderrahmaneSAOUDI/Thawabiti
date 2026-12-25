import 'dart:convert';
import 'dart:math' as math;

import 'package:app/core/time/logical_calendar.dart';
import 'package:cryptography/cryptography.dart';

import '../models/mod_backup.dart';

/// Canonical encoding, conservative chunking, SHA-256 verification and
/// authenticated AES-256-GCM + Argon2id export/import (`IMP-08C`).
final class BackupCodec {
  BackupCodec({math.Random? random}) : _random = random ?? math.Random.secure();

  final math.Random _random;
  static final _sha256 = Sha256();
  static final _aesGcm = AesGcm.with256bits();

  /// Approved filename format in fixed logical UTC+01:00 time.
  static String exportFilename(int utcMs) {
    final date = LogicalCalendar.logicalDate(utcMs);
    final shifted = DateTime.fromMillisecondsSinceEpoch(
      utcMs + Duration.millisecondsPerHour,
      isUtc: true,
    );
    final hh = shifted.hour.toString().padLeft(2, '0');
    final mm = shifted.minute.toString().padLeft(2, '0');
    return 'thawabiti-$date-$hh$mm.thawabiti';
  }

  static Future<String> sha256Hex(List<int> bytes) async {
    final digest = await _sha256.hash(bytes);
    return [
      for (final byte in digest.bytes) byte.toRadixString(16).padLeft(2, '0'),
    ].join();
  }

  static List<int> encodeSnapshot(BackupSnapshot snapshot) =>
      utf8.encode(jsonEncode(snapshot.toJson()));

  static BackupSnapshot decodeSnapshot(List<int> bytes) {
    try {
      final decoded = jsonDecode(utf8.decode(bytes));
      if (decoded is! Map<String, dynamic>) {
        throw BackupFailure.invalidSnapshotData;
      }
      return BackupSnapshot.fromJson(decoded);
    } on FormatException {
      throw BackupFailure.invalidSnapshotData;
    }
  }

  /// Splits raw bytes into chunks <= 256 KiB so Firestore base64 stays < 1 MiB.
  static Future<List<BackupChunk>> chunkBytes(
    List<int> raw, {
    int maxBytes = backupChunkMaxBytes,
  }) async {
    if (maxBytes <= 0 || maxBytes > backupChunkMaxBytes) {
      throw BackupFailure.invalidInput;
    }
    if (raw.isEmpty) {
      return [
        BackupChunk(
          chunkIndex: 0,
          data: '',
          byteLength: 0,
          checksum: await sha256Hex(const []),
        ),
      ];
    }
    final chunks = <BackupChunk>[];
    for (var offset = 0; offset < raw.length; offset += maxBytes) {
      final end = math.min(offset + maxBytes, raw.length);
      final slice = raw.sublist(offset, end);
      chunks.add(
        BackupChunk(
          chunkIndex: chunks.length,
          data: base64Encode(slice),
          byteLength: slice.length,
          checksum: await sha256Hex(slice),
        ),
      );
    }
    return chunks;
  }

  /// Reassembles chunks and fails on any missing index, size or checksum error.
  static Future<List<int>> reassembleChunks(
    List<BackupChunk> chunks,
    BackupManifest manifest,
  ) async {
    if (chunks.length != manifest.chunkCount) {
      throw BackupFailure.missingChunks;
    }
    final ordered = [...chunks]
      ..sort((a, b) => a.chunkIndex.compareTo(b.chunkIndex));
    final buffer = <int>[];
    for (var i = 0; i < ordered.length; i++) {
      final chunk = ordered[i];
      if (chunk.chunkIndex != i) throw BackupFailure.missingChunks;
      final List<int> bytes;
      try {
        bytes = base64Decode(chunk.data);
      } on FormatException {
        throw BackupFailure.checksumMismatch;
      }
      if (bytes.length != chunk.byteLength ||
          bytes.length > backupChunkMaxBytes) {
        throw BackupFailure.checksumMismatch;
      }
      if (await sha256Hex(bytes) != chunk.checksum) {
        throw BackupFailure.checksumMismatch;
      }
      buffer.addAll(bytes);
    }
    if (buffer.length != manifest.totalBytes ||
        await sha256Hex(buffer) != manifest.checksum) {
      throw BackupFailure.checksumMismatch;
    }
    return buffer;
  }

  List<int> _randomBytes(int length) => [
    for (var i = 0; i < length; i++) _random.nextInt(256),
  ];

  /// Encrypts a snapshot with AES-256-GCM and a key derived via Argon2id.
  /// Never writes the passphrase or derived key into the envelope.
  Future<String> encryptExternalExport({
    required BackupSnapshot snapshot,
    required String passphrase,
    Argon2Params kdfParams = const Argon2Params.production(),
  }) async {
    if (passphrase.isEmpty) throw BackupFailure.emptyPassphrase;
    final plaintext = encodeSnapshot(snapshot);
    final payloadChecksum = await sha256Hex(plaintext);
    final salt = _randomBytes(16);
    final nonce = _randomBytes(12);
    final kdf = Argon2id(
      memory: kdfParams.memoryKiB,
      iterations: kdfParams.iterations,
      parallelism: kdfParams.parallelism,
      hashLength: 32,
    );
    final secretKey = await kdf.deriveKeyFromPassword(
      password: passphrase,
      nonce: salt,
    );
    final box = await _aesGcm.encrypt(
      plaintext,
      secretKey: secretKey,
      nonce: nonce,
    );
    return jsonEncode({
      'format_version': backupFormatVersion,
      'cipher': 'AES-256-GCM',
      'kdf': 'Argon2id',
      'kdf_params': kdfParams.toJson(),
      'salt_b64': base64Encode(salt),
      'nonce_b64': base64Encode(nonce),
      'mac_b64': base64Encode(box.mac.bytes),
      'ciphertext_b64': base64Encode(box.cipherText),
      'payload_checksum': payloadChecksum,
      'created_at': snapshot.createdAt,
      'schema_version': snapshot.schemaVersion,
      'specification_version': snapshot.specificationVersion,
    });
  }

  /// Authenticates and decrypts a `.thawabiti` export envelope.
  Future<BackupSnapshot> decryptExternalExport({
    required String envelopeJson,
    required String passphrase,
  }) async {
    if (passphrase.isEmpty) throw BackupFailure.emptyPassphrase;
    final Map<String, dynamic> envelope;
    try {
      final decoded = jsonDecode(envelopeJson);
      if (decoded is! Map<String, dynamic>) {
        throw BackupFailure.wrongPassphraseOrCorrupt;
      }
      envelope = decoded;
    } on FormatException {
      throw BackupFailure.wrongPassphraseOrCorrupt;
    }
    if (envelope['format_version'] != backupFormatVersion ||
        envelope['cipher'] != 'AES-256-GCM' ||
        envelope['kdf'] != 'Argon2id') {
      throw BackupFailure.incompatibleVersion;
    }
    try {
      final kdfParams = Argon2Params.fromJson(
        envelope['kdf_params'] as Map<String, dynamic>,
      );
      final salt = base64Decode(envelope['salt_b64'] as String);
      final nonce = base64Decode(envelope['nonce_b64'] as String);
      final mac = base64Decode(envelope['mac_b64'] as String);
      final ciphertext = base64Decode(envelope['ciphertext_b64'] as String);
      final expectedChecksum = envelope['payload_checksum'] as String;
      if (salt.length != 16 || nonce.length != 12 || mac.length != 16) {
        throw BackupFailure.wrongPassphraseOrCorrupt;
      }
      final kdf = Argon2id(
        memory: kdfParams.memoryKiB,
        iterations: kdfParams.iterations,
        parallelism: kdfParams.parallelism,
        hashLength: 32,
      );
      final secretKey = await kdf.deriveKeyFromPassword(
        password: passphrase,
        nonce: salt,
      );
      final plaintext = await _aesGcm.decrypt(
        SecretBox(ciphertext, nonce: nonce, mac: Mac(mac)),
        secretKey: secretKey,
      );
      if (await sha256Hex(plaintext) != expectedChecksum) {
        throw BackupFailure.checksumMismatch;
      }
      return decodeSnapshot(plaintext);
    } on BackupFailure {
      rethrow;
    } catch (_) {
      throw BackupFailure.wrongPassphraseOrCorrupt;
    }
  }
}
