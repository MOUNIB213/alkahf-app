import 'dart:convert';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart' show ImageProvider, MemoryImage;

import 'errors.dart';

/// ذاكرة لآخر الوسائط المفكوكة: كان كل إعادة بناء تفك الصورة من جديد وتعطي
/// Image.memory بايتات مختلفة، فتُرسم من الصفر وتومض أثناء التمرير.
final _decoded = <String, Uint8List>{};
int _decodedSize = 0;
const _decodedLimit = 24 * 1024 * 1024;

Uint8List? b64Bytes(String? b64) {
  if (b64 == null || b64.isEmpty) return null;
  final hit = _decoded.remove(b64);
  if (hit != null) return _decoded[b64] = hit;
  try {
    final bytes = base64Decode(b64);
    _decoded[b64] = bytes;
    _decodedSize += bytes.length;
    while (_decodedSize > _decodedLimit && _decoded.length > 1) {
      _decodedSize -= _decoded.remove(_decoded.keys.first)!.length;
    }
    return bytes;
  } catch (_) {
    return null;
  }
}

/// صورة العضو صغيرة: تُقرأ مع كل قائمة أعضاء.
Future<String?> pickAvatarB64() async {
  final file = await ImagePicker().pickImage(
    source: ImageSource.gallery,
    maxWidth: 360,
    maxHeight: 360,
    imageQuality: 72,
  );
  return file == null ? null : base64Encode(await file.readAsBytes());
}

ImageProvider? b64Image(String? b64) {
  final bytes = b64Bytes(b64);
  return bytes == null ? null : MemoryImage(bytes);
}

/// اختيار صورة مضغوطة وتحويلها base64 (حد Firestore 1MB للوثيقة).
Future<String?> pickImageB64({bool camera = false}) async {
  final file = await ImagePicker().pickImage(
    source: camera ? ImageSource.camera : ImageSource.gallery,
    maxWidth: 1080,
    maxHeight: 1080,
    imageQuality: 68,
  );
  if (file == null) return null;
  final bytes = await file.readAsBytes();
  if (bytes.length > 480000) {
    throw CaveError.imageTooBig;
  }
  return base64Encode(bytes);
}

/// عدة صور مضغوطة. حد الوثيقة لكل صورة على حدة: كل صورة في وثيقتها.
Future<List<String>> pickImagesB64(int limit) async {
  if (limit == 1) return [?await pickImageB64()];
  final files = await ImagePicker().pickMultiImage(
    maxWidth: 1080,
    maxHeight: 1080,
    imageQuality: 68,
    limit: limit,
  );
  final out = <String>[];
  // بعض أجهزة أندرويد تتجاهل limit.
  for (final file in files.take(limit)) {
    final bytes = await file.readAsBytes();
    if (bytes.length > 480000) {
      throw CaveError.imageTooBig;
    }
    out.add(base64Encode(bytes));
  }
  return out;
}

/// يحفظ ملفًا حيث يختار صاحب الهاتف. false إن ألغى.
Future<bool> saveB64File(String? b64, String name) async {
  final bytes = b64Bytes(b64);
  if (bytes == null) throw CaveError.contentGone;
  return await FilePicker.saveFile(fileName: name, bytes: bytes) != null;
}
