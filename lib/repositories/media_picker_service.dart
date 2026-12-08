import 'package:image_picker/image_picker.dart';

/// Abstraksi pengambilan banyak foto dari galeri dengan kompresi sisi terpanjang 1600px.
abstract interface class MediaPickerService {
  Future<List<String>> pickGalleryImages();
}

class ImagePickerMediaService implements MediaPickerService {
  ImagePickerMediaService({ImagePicker? picker})
      : _picker = picker ?? ImagePicker();

  final ImagePicker _picker;

  @override
  Future<List<String>> pickGalleryImages() async {
    final picked = await _picker.pickMultiImage(
      maxWidth: 1600,
      maxHeight: 1600,
      imageQuality: 85,
    );
    return picked.map((x) => x.path).toList();
  }
}
