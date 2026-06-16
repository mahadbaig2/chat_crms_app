import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';

class AppAvatar extends StatelessWidget {
  final String? url;
  final String name;
  final double size;
  final bool isOnline;
  final bool showBadge;

  const AppAvatar({
    super.key,
    this.url,
    required this.name,
    this.size = 40,
    this.isOnline = false,
    this.showBadge = false,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.primary.withOpacity(0.1),
            shape: BoxShape.circle,
          ),
          clipBehavior: Clip.antiAlias,
          child: url != null && url!.isNotEmpty
              ? CachedNetworkImage(
                  imageUrl: url!,
                  fit: BoxFit.cover,
                  placeholder: (context, url) => _Placeholder(name: name, size: size),
                  errorWidget: (context, url, error) => _Placeholder(name: name, size: size),
                )
              : _Placeholder(name: name, size: size),
        ),
        if (showBadge || isOnline)
          Positioned(
            right: 0,
            bottom: 0,
            child: Container(
              width: size * 0.25,
              height: size * 0.25,
              decoration: BoxDecoration(
                color: isOnline ? Colors.green : Colors.grey,
                shape: BoxShape.circle,
                border: Border.all(
                  color: Theme.of(context).scaffoldBackgroundColor,
                  width: 2,
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _Placeholder extends StatelessWidget {
  final String name;
  final double size;

  const _Placeholder({required this.name, required this.size});

  @override
  Widget build(BuildContext context) {
    final colors = [
      const Color(0xFF128C7E),
      const Color(0xFF075E54),
      const Color(0xFF34B7F1),
      const Color(0xFF25D366),
      const Color(0xFFDCF8C6),
    ];
    final color = colors[name.length % colors.length];

    return Center(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: color.withOpacity(0.2),
          shape: BoxShape.circle,
        ),
        child: Center(
          child: Text(
            name.isNotEmpty ? name[0].toUpperCase() : '?',
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.bold,
              fontSize: size * 0.4,
            ),
          ),
        ),
      ),
    );
  }
}
