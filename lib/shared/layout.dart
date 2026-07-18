import 'package:flutter/material.dart';

/// Ancho máximo para el contenido principal.
/// En móvil estrecho usa todo el ancho; en pantallas anchas centra y limita.
const double kContentMaxWidth = 480.0;
const double kContentPadding  = 20.0;

/// Envuelve cualquier pantalla con ancho máximo centrado.
class KfConstrainedPage extends StatelessWidget {
  const KfConstrainedPage({super.key, required this.child, this.padding});
  final Widget child;
  final EdgeInsets? padding;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: kContentMaxWidth),
        child: padding != null ? Padding(padding: padding!, child: child) : child,
      ),
    );
  }
}
