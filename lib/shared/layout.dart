import 'package:flutter/material.dart';

/// Ancho máximo para el contenido principal.
/// En móvil estrecho usa todo el ancho; en pantallas anchas centra y limita.
const double kContentMaxWidth = 480.0;

/// Ancho mínimo "de diseño". Por debajo de este valor el contenido deja de
/// encogerse y simplemente se recorta (útil en window managers tiling como
/// Hyprland, donde la ventana puede deformarse a cualquier tamaño).
const double kContentMinWidth = 300.0;
const double kContentPadding  = 20.0;

/// Alto aproximado del contenido de Senha (sin contraseña generada).
/// Vault lo usa como alto mínimo de su bloque para que, en ventanas altas,
/// ambas pantallas se centren igual y su encabezado quede a la misma altura.
const double kPageReferenceHeight = 694.0;

/// Envuelve cualquier pantalla con ancho máximo centrado y un piso de ancho.
/// - Entre [kContentMinWidth] y [kContentMaxWidth]: el contenido se adapta.
/// - Por debajo del mínimo: se mantiene el mínimo y el sobrante se recorta
///   (sin franjas de overflow ni layout roto).
class KfConstrainedPage extends StatelessWidget {
  const KfConstrainedPage({super.key, required this.child, this.padding});
  final Widget child;
  final EdgeInsets? padding;

  @override
  Widget build(BuildContext context) {
    final content = padding != null ? Padding(padding: padding!, child: child) : child;
    return LayoutBuilder(builder: (context, c) {
      final narrow = c.maxWidth < kContentMinWidth;
      return Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: kContentMaxWidth),
          child: narrow
              ? ClipRect(
                  child: OverflowBox(
                    alignment: Alignment.topLeft,
                    minWidth: kContentMinWidth,
                    maxWidth: kContentMinWidth,
                    child: content,
                  ),
                )
              : content,
        ),
      );
    });
  }
}