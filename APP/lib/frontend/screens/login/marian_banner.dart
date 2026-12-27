import 'package:material_ui/material_ui.dart';

class MarianBanner extends StatelessWidget {
  const MarianBanner({super.key});

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: 226 / 146,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final scale = constraints.maxWidth / 226;
          return ClipRRect(
            borderRadius: BorderRadius.circular(16 * scale),
            child: Stack(
              fit: StackFit.expand,
              children: [
                Image.asset(
                  'assets/marian_students.jpg',
                  fit: BoxFit.cover,
                  excludeFromSemantics: true,
                ),
                Padding(
                  padding: EdgeInsets.fromLTRB(
                    13 * scale,
                    19 * scale,
                    13 * scale,
                    14 * scale,
                  ),
                  child: MediaQuery.withNoTextScaling(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 18 * scale,
                          height: 2.5 * scale,
                          decoration: BoxDecoration(
                            color: const Color(0xFFFFC52F),
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                        SizedBox(height: 12 * scale),
                        Text(
                          'Learn.\nConnect.\nBelong.',
                          style: TextStyle(
                            fontSize: 17 * scale,
                            height: 1.37,
                            letterSpacing: -.4 * scale,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                        const Spacer(),
                        Text(
                          'THE MARIAN WAY',
                          style: TextStyle(
                            fontSize: 5.7 * scale,
                            fontWeight: FontWeight.w700,
                            letterSpacing: .85 * scale,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
