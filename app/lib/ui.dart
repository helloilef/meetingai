import 'package:flutter/material.dart';

import 'strings.dart';

/// Small helpers shared by the screens (colours, names, formatting).

const List<Color> _ownerPalette = [
  Color(0xFF7C5CFC), // violet
  Color(0xFFFF7AA8), // pink
  Color(0xFF2EC4B6), // teal
  Color(0xFFFFA94D), // orange
  Color(0xFF4DABF7), // blue
  Color(0xFF69DB7C), // green
];

/// Same name -> same colour (sum of the characters, so it is stable).
Color ownerColor(String name) {
  if (name.isEmpty) return const Color(0xFF9AA0A6);
  var sum = 0;
  for (final c in name.codeUnits) {
    sum += c;
  }
  return _ownerPalette[sum % _ownerPalette.length];
}

String ownerLabel(String name) => name.isEmpty ? L.t('unassigned') : name;

String ownerInitial(String name) =>
    name.isEmpty ? '?' : String.fromCharCode(name.runes.first).toUpperCase();

String two(int n) => n.toString().padLeft(2, '0');

String formatDate(DateTime d) {
  final l = d.toLocal();
  return '${two(l.day)}/${two(l.month)}/${l.year} · ${two(l.hour)}:${two(l.minute)}';
}

String plural(int n, String one, String many) => n == 1 ? one : many;

/// A small rounded "pill" with an icon and a text.
class Pill extends StatelessWidget {
  final IconData icon;
  final String text;
  final Color? color;
  const Pill({super.key, required this.icon, required this.text, this.color});

  @override
  Widget build(BuildContext context) {
    final c = color ?? Theme.of(context).colorScheme.primary;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: c.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: c),
          const SizedBox(width: 5),
          Text(text,
              style: TextStyle(
                  fontSize: 12, fontWeight: FontWeight.w600, color: c)),
        ],
      ),
    );
  }
}

/// A coloured circle with the first letter of a name.
class OwnerAvatar extends StatelessWidget {
  final String name;
  final double radius;
  const OwnerAvatar({super.key, required this.name, this.radius = 20});

  @override
  Widget build(BuildContext context) {
    return CircleAvatar(
      radius: radius,
      backgroundColor: ownerColor(name),
      child: Text(
        ownerInitial(name),
        style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: radius * 0.9),
      ),
    );
  }
}
