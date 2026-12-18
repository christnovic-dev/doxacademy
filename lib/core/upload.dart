import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Ouvre le sélecteur d'image, l'envoie dans Supabase Storage
/// et renvoie l'URL publique (ou null si annulé).
Future<String?> pickAndUploadImage({String bucket = 'posters'}) async {
  final file = await ImagePicker().pickImage(
    source: ImageSource.gallery,
    maxWidth: 1600,
    imageQuality: 85,
  );
  if (file == null) return null;

  final bytes = await file.readAsBytes();
  final name = file.name.toLowerCase();
  final ext = name.contains('.') ? name.split('.').last : 'jpg';
  final mime = switch (ext) {
    'png' => 'image/png',
    'webp' => 'image/webp',
    'gif' => 'image/gif',
    _ => 'image/jpeg',
  };

  final path = '${DateTime.now().millisecondsSinceEpoch}.$ext';
  final storage = Supabase.instance.client.storage.from(bucket);
  await storage.uploadBinary(
    path,
    bytes,
    fileOptions: FileOptions(contentType: mime),
  );
  return storage.getPublicUrl(path);
}
