import 'package:flutter/material.dart';

class CustomChart extends StatelessWidget {
  const CustomChart({super.key});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 220,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: Column(
              children: [
                Expanded(
                  child: Stack(
                    children: [
                      // Grid lines
                      Column(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: List.generate(
                          5,
                          (_) => const Divider(color: Color(0xFFF3F4F6), height: 1, thickness: 1),
                        ),
                      ),
                      // Chart curve
                      Positioned.fill(
                        child: CustomPaint(
                          painter: SimpleChartPainter(),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                // X axis labels
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: const [
                    Text("10:00", style: TextStyle(color: Color(0xFF9CA3AF), fontSize: 11, fontWeight: FontWeight.w500)),
                    Text("11:00", style: TextStyle(color: Color(0xFF9CA3AF), fontSize: 11, fontWeight: FontWeight.w500)),
                    Text("12:00", style: TextStyle(color: Color(0xFF9CA3AF), fontSize: 11, fontWeight: FontWeight.w500)),
                    Text("13:00", style: TextStyle(color: Color(0xFF9CA3AF), fontSize: 11, fontWeight: FontWeight.w500)),
                    Text("14:00", style: TextStyle(color: Color(0xFF9CA3AF), fontSize: 11, fontWeight: FontWeight.w500)),
                    Text("15:00", style: TextStyle(color: Color(0xFF9CA3AF), fontSize: 11, fontWeight: FontWeight.w500)),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          // Y axis labels
          Column(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: const [
              Text("150.5", style: TextStyle(color: Color(0xFF9CA3AF), fontSize: 11, fontWeight: FontWeight.w500)),
              Text("150.0", style: TextStyle(color: Color(0xFF9CA3AF), fontSize: 11, fontWeight: FontWeight.w500)),
              Text("149.5", style: TextStyle(color: Color(0xFF9CA3AF), fontSize: 11, fontWeight: FontWeight.w500)),
              Text("149.0", style: TextStyle(color: Color(0xFF9CA3AF), fontSize: 11, fontWeight: FontWeight.w500)),
              Text("148.5", style: TextStyle(color: Color(0xFF9CA3AF), fontSize: 11, fontWeight: FontWeight.w500)),
            ],
          ),
        ],
      ),
    );
  }
}

class SimpleChartPainter extends CustomPainter {
  // Mock curve matching the visual path
  final List<double> data = [148.7, 149.3, 148.9, 150.0, 149.8, 150.5, 150.3];
  
  @override
  void paint(Canvas canvas, Size size) {
    if (data.isEmpty) return;
    double min = data.reduce((a, b) => a < b ? a : b) - 0.2;
    double max = data.reduce((a, b) => a > b ? a : b) + 0.2;
    double range = max - min;
    
    Paint linePaint = Paint()
      ..color = const Color(0xFF2563EB)
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
      
    Path path = Path();
    double stepX = size.width / (data.length - 1);
    
    for (int i = 0; i < data.length; i++) {
      double x = i * stepX;
      double y = size.height - ((data[i] - min) / range) * size.height;
      
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        double prevX = (i - 1) * stepX;
        double prevY = size.height - ((data[i - 1] - min) / range) * size.height;
        // Cubic bezier logic for smooth lines
        double controlPointX1 = prevX + (x - prevX) / 2;
        double controlPointY1 = prevY;
        double controlPointX2 = prevX + (x - prevX) / 2;
        double controlPointY2 = y;
        path.cubicTo(controlPointX1, controlPointY1, controlPointX2, controlPointY2, x, y);
      }
    }
    
    Path fillPath = Path.from(path)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
      
    Paint fillPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          const Color(0xFF2563EB).withOpacity(0.12), 
          Colors.white.withOpacity(0.0)
        ],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height))
      ..style = PaintingStyle.fill;
      
    canvas.drawPath(fillPath, fillPaint);
    canvas.drawPath(path, linePaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
