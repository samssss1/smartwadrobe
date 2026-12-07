import 'package:flutter/material.dart';
import '../core/theme.dart';

class Avatar extends StatelessWidget {
  final String name;
  final String? url;
  final double size;
  final double radius;

  const Avatar({
    super.key,
    required this.name,
    required this.url,
    required this.size,
    required this.radius,
  });

  String get _initials {
    final parts =
        name.trim().split(RegExp(r'\s+')).where((e) => e.isNotEmpty).toList();
    if (parts.isEmpty) return 'SC';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return (parts[0][0] + parts[1][0]).toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final initials = Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: p.card,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: p.border),
      ),
      alignment: Alignment.center,
      child: Text(
        _initials,
        style: TextStyle(
          color: p.text,
          fontSize: size * 0.38,
          fontWeight: FontWeight.w600,
        ),
      ),
    );

    final u = url;
    if (u == null) return initials;

    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: Image.network(
        u,
        width: size,
        height: size,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => initials,
      ),
    );
  }
}
