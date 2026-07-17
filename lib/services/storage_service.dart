import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../config/app_constants.dart';

class StorageService {
  StorageService(this._client);

  final SupabaseClient _client;

  String get _userId {
    final id = _client.auth.currentUser?.id;
    if (id == null) throw StateError('Not authenticated');
    return id;
  }

  Future<String> uploadReceipt({
    required XFile image,
    required String expenseId,
  }) async {
    final path =
        '$_userId/$expenseId/${DateTime.now().millisecondsSinceEpoch}.jpg';
    final bytes = await image.readAsBytes();
    if (bytes.isEmpty) throw StateError('Image file is empty');
    await _client.storage
        .from(AppConstants.receiptBucket)
        .uploadBinary(
          path,
          bytes,
          fileOptions: const FileOptions(
            contentType: 'image/jpeg',
            upsert: false,
          ),
        );
    return path;
  }

  Future<String> createSignedUrl(String path) => _client.storage
      .from(AppConstants.receiptBucket)
      .createSignedUrl(path, AppConstants.signedUrlLifetime.inSeconds);

  Future<void> deleteReceipt(String? path) async {
    if (path == null || path.isEmpty) return;
    await _client.storage.from(AppConstants.receiptBucket).remove(<String>[
      path,
    ]);
  }
}
