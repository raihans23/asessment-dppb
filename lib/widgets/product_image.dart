import 'package:material_ui/material_ui.dart';

/// Gambar produk dari internet (`Image.network`) dengan placeholder,
/// fallback jika gagal dimuat, dan animasi Hero opsional.
class ProductImage extends StatelessWidget {
  const ProductImage({
    super.key,
    required this.imageUrl,
    this.heroTag,
    this.width,
    this.height,
    this.borderRadius = const BorderRadius.all(Radius.circular(12)),
  });

  final String? imageUrl;
  final String? heroTag;
  final double? width;
  final double? height;
  final BorderRadius borderRadius;

  @override
  Widget build(BuildContext context) {
    final placeholder = Container(
      width: width,
      height: height,
      color: const Color(0xFFE8E9F3),
      alignment: Alignment.center,
      child: const Icon(Icons.image_outlined, color: Colors.grey, size: 32),
    );

    final url = imageUrl ?? '';

    Widget image = url.isEmpty
        ? placeholder
        : Image.network(
            url,
            width: width,
            height: height,
            fit: BoxFit.cover,
            loadingBuilder: (context, child, progress) {
              if (progress == null) {
                return child;
              }

              return Container(
                width: width,
                height: height,
                color: const Color(0xFFE8E9F3),
                alignment: Alignment.center,
                child: const SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              );
            },
            errorBuilder: (context, error, stackTrace) => placeholder,
          );

    image = ClipRRect(borderRadius: borderRadius, child: image);

    if (heroTag != null) {
      image = Hero(tag: heroTag!, child: image);
    }

    return image;
  }
}
