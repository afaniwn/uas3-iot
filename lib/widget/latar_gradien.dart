import 'package:flutter/material.dart';

/// Latar lembut dengan gradasi biru muda yang dipakai seluruh halaman.
class LatarGradien extends StatelessWidget {
  const LatarGradien({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: <Color>[
            Color(0xFFF0F3FE),
            Color(0xFFFAFBFF),
            Color(0xFFE9EDFB),
          ],
          stops: <double>[0, 0.55, 1],
        ),
      ),
      child: child,
    );
  }
}
