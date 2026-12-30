/// Returns the generated appImage template.
String appImageTemplate() => r'''
import 'package:cached_network_image/cached_network_image.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_design.dart';
import '../../../core/utils/extensions.dart';

enum AppImageSize {
  banner(320),
  large(240),
  medium(160),
  small(80),
  thumbnail(48);

  const AppImageSize(this.size);
  final double size;
}

enum AppImageShape { square, rounded, circle }

class AppImage extends StatelessWidget {
  const AppImage({
    super.key,
    this.imageUrl,
    this.assetPath,
    this.width,
    this.height,
    this.size = AppImageSize.medium,
    this.shape = AppImageShape.rounded,
    this.fit = BoxFit.cover,
    this.placeholderAsset,
    this.semanticLabel,
  });

  final String? imageUrl;
  final String? assetPath;
  final double? width;
  final double? height;
  final AppImageSize size;
  final AppImageShape shape;
  final BoxFit fit;

  /// Shown when the picture cannot be; null draws an icon in theme colors.
  final String? placeholderAsset;

  /// What a screen reader announces in place of the picture.
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final double resolvedWidth = width ?? size.size;
    final double resolvedHeight = height ?? size.size;

    final Widget image = SizedBox(
      width: resolvedWidth,
      height: resolvedHeight,
      child: (imageUrl?.isValidUrl() ?? false)
          ? CachedNetworkImage(
              imageUrl: imageUrl!,
              fit: fit,
              placeholder: (context, url) => _placeholder(context),
              errorWidget: (context, url, error) => _fallback(),
            )
          : _localOrFallback(),
    );

    final Widget clipped = switch (shape) {
      AppImageShape.circle => ClipOval(child: image),
      AppImageShape.rounded => ClipRRect(
        borderRadius: AppDesign.borderRadius12,
        child: image,
      ),
      AppImageShape.square => image,
    };

    if (semanticLabel == null) return ExcludeSemantics(child: clipped);

    return Semantics(
      image: true,
      label: semanticLabel,
      child: ExcludeSemantics(child: clipped),
    );
  }

  Widget _placeholder(BuildContext context) => Container(
    color: Theme.of(context).colorScheme.surfaceContainerHighest,
    child: const Center(child: CircularProgressIndicator(strokeWidth: 2)),
  );

  Widget _localOrFallback() {
    final path = assetPath;
    if (path != null && path.isNotEmpty) {
      return Image.asset(
        path,
        fit: fit,
        errorBuilder: (context, error, stackTrace) => _fallback(),
      );
    }
    return _fallback();
  }

  Widget _fallback() {
    final asset = placeholderAsset;
    if (asset == null) return const _MissingImage();
    return Image.asset(
      asset,
      fit: fit,
      errorBuilder: (context, error, stackTrace) => const _MissingImage(),
    );
  }
}

class _MissingImage extends StatelessWidget {
  const _MissingImage();

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: Theme.of(context).colorScheme.surfaceContainerHighest,
    child: Icon(
      Icons.image_not_supported_outlined,
      color: Theme.of(context).colorScheme.onSurfaceVariant,
    ),
  );
}
''';
