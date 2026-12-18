import 'package:material_ui/material_ui.dart';

class AnimalCard extends StatelessWidget {
  final double? height;
  final double? width;
  final List<Color>? customGradientColors;
  final String? cardContent;

  const AnimalCard(
      {Key? key,
      this.height,
      this.width,
      this.customGradientColors,
      this.cardContent})
      : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Card(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        elevation: 10,
        child: Container(
          height: height,
          width: width,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            gradient: LinearGradient(
                colors: customGradientColors ??
                    [
                      const Color.fromARGB(255, 79, 191, 139),
                      const Color.fromARGB(255, 211, 211, 211)
                    ]),
          ),
          child: Center(
            child: Text(cardContent ?? "Insira o Texto Novo"),
          ),
        ));
  }
}
