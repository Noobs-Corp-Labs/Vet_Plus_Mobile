import 'package:material_ui/material_ui.dart';

class Card extends StatelessWidget {
  final double height;
  final double width;
  final Widget cardComponent;
  final List<Color>? customGradientColors;

  const Card({
    Key? key,
    required this.height,
    required this.width,
    required this.cardComponent,
    this.customGradientColors,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Container(
      height: height,
      width: width,
      decoration: BoxDecoration(
        gradient: LinearGradient(
            colors: customGradientColors ??
                [
                  const Color.fromARGB(255, 79, 191, 139),
                  const Color.fromARGB(255, 211, 211, 211)
                ]),
      ),
      child: Center(
        child: cardComponent,
      ),
    );
  }
}
