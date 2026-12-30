/// Returns the generated appAvatar template.
String appAvatarTemplate() => r'''
import 'package:cached_network_image/cached_network_image.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_design.dart';
import '../../../core/utils/extensions.dart';
import '../app_variants.dart';

export '../app_variants.dart';

enum AppAvatarSize {
  profile(160),
  call(180),
  detail(80),
  card(38),
  chat(36);

  const AppAvatarSize(this.diameter);
  final double diameter;
}

class AppAvatar extends StatelessWidget {
  const AppAvatar({
    super.key,
    this.avatar,
    this.name,
    this.size = AppAvatarSize.card,
    this.shape = AppShape.pill,
  });

  final String? avatar;
  final String? name;
  final AppAvatarSize size;

  /// [AppShape.pill] is the round avatar.
  final AppShape shape;

  String _initial() {
    final trimmed = name?.trim() ?? '';
    if (trimmed.isEmpty) return '?';
    return trimmed[0].toUpperCase();
  }

  Color _backgroundColor() {
    final trimmed = name?.trim() ?? '';
    if (trimmed.isEmpty) return AppDesign.avatarPalette.last;
    final index = trimmed.codeUnitAt(0) % AppDesign.avatarPalette.length;
    return AppDesign.avatarPalette[index];
  }

  @override
  Widget build(BuildContext context) {
    final double dimension = size.diameter;
    final Widget image = SizedBox.square(
      dimension: dimension,
      child: (avatar?.isValidUrl() ?? false)
          ? CachedNetworkImage(
              imageUrl: avatar!,
              fit: BoxFit.cover,
              placeholder: (context, url) => _placeholder(context),
              errorWidget: (context, url, error) => _fallback(),
            )
          : _fallback(),
    );

    final Widget clipped = shape == AppShape.pill
        ? ClipOval(child: image)
        : ClipRRect(borderRadius: shape.radius(), child: image);

    // Without this a screen reader announces only the fallback letter.
    return Semantics(
      image: true,
      label: name?.trim().isNotEmpty ?? false ? name!.trim() : null,
      child: ExcludeSemantics(child: clipped),
    );
  }

  Widget _placeholder(BuildContext context) => Container(
    color: Theme.of(context).colorScheme.surfaceContainerHighest,
    child: const Center(child: CircularProgressIndicator(strokeWidth: 2)),
  );

  Widget _fallback() {
    final background = _backgroundColor();
    return Container(
      color: background,
      alignment: Alignment.center,
      child: Text(
        _initial(),
        style: TextStyle(
          // 0.179 is where black and white contrast cross; Flutter's brightness estimate puts white where black reads better.
          color: background.computeLuminance() > 0.179
              ? Colors.black
              : Colors.white,
          fontWeight: FontWeight.bold,
          fontSize: size.diameter * 0.4,
        ),
      ),
    );
  }
}
''';
