import 'package:flutter/material.dart';

/// Bottom sheet común de la app (idioma, tema, sitios, contexto, importar).
///
/// Lleva la manija de Material y un DraggableScrollableSheet: el contenido
/// scrolleable DEBE usar el [ScrollController] que recibe [builder]. Así
/// arrastrar hacia abajo la manija, la cabecera o la lista cuando está arriba
/// del todo cierra el sheet; antes el scroll interno se quedaba el gesto y
/// solo cerraba con "atrás". Fondo y forma salen de `bottomSheetTheme`.
Future<T?> showSenhaSheet<T>(
  BuildContext context, {
  required ScrollableWidgetBuilder builder,
  double initialSize = 0.5,
}) {
  return showModalBottomSheet<T>(
    context:            context,
    isScrollControlled: true,
    useSafeArea:        true, // arriba y laterales
    showDragHandle:     true,
    builder: (ctx) => Padding(
      // Hueco para el teclado en los sheets con inputs
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(ctx).bottom),
      child: SafeArea(
        top: false,
        child: DraggableScrollableSheet(
          expand:           false,
          initialChildSize: initialSize,
          maxChildSize:     0.9,
          builder:          builder,
        ),
      ),
    ),
  );
}

/// Cabecera común de los sheets: título + acciones opcionales y un divisor
/// de borde a borde. El contenido de debajo va con padding (20, 12, 20, 20).
class KfSheetHeader extends StatelessWidget {
  const KfSheetHeader({super.key, required this.title, this.trailing = const []});
  final String       title;
  final List<Widget> trailing; // IconButtons 40×40, icono 20

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 12, 12),
          child: Row(children: [
            Expanded(
              child: Text(title,
                  style: Theme.of(context).textTheme.titleLarge
                      ?.copyWith(fontSize: 19, height: 1.25)),
            ),
            ...trailing,
          ]),
        ),
        Divider(height: 1, thickness: 1, color: Theme.of(context).dividerColor),
      ],
    );
  }
}
