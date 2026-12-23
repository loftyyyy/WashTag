import 'package:flutter/material.dart';

import '../../app/theme.dart';

class QrCodeIcon extends StatelessWidget {
  const QrCodeIcon({
    super.key,
    this.size = 64,
    this.color = AppColors.accent,
  });

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: size,
      child: CustomPaint(painter: _QrCodePainter(color)),
    );
  }
}

class _QrCodePainter extends CustomPainter {
  const _QrCodePainter(this.color);

  final Color color;

  // Material Symbols Outlined `qr_code_2`, drawn as vector geometry.
  static final Path _path = _parseSvgPath(
    'M520-120v-80h80v80h-80Zm-80-80v-200h80v200h-80Zm320-120v-160h80v160h-80Zm-80-160v-80h80v80h-80Zm-480 80v-80h80v80h-80Zm-80-80v-80h80v80h-80Zm360-280v-80h80v80h-80ZM180-660h120v-120H180v120Zm-60 60v-240h240v240H120Zm60 420h120v-120H180v120Zm-60 60v-240h240v240H120Zm540-540h120v-120H660v120Zm-60 60v-240h240v240H600Zm80 480v-120h-80v-80h160v120h80v80H680ZM520-400v-80h160v80H520Zm-160 0v-80h-80v-80h240v80h-80v80h-80Zm40-200v-160h80v80h80v80H400Zm-190-90v-60h60v60h-60Zm0 480v-60h60v60h-60Zm480-480v-60h60v60h-60Z',
  );

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 960);
    canvas.translate(0, 960);
    canvas.drawPath(_path, Paint()..color = color);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_QrCodePainter oldDelegate) => oldDelegate.color != color;
}

Path _parseSvgPath(String d) {
  final tokens = RegExp(r'[A-Za-z]|-?\d+(?:\.\d+)?')
      .allMatches(d)
      .map((match) => match.group(0)!)
      .toList();
  final path = Path();
  var i = 0;
  var command = '';
  var x = 0.0;
  var y = 0.0;
  var startX = 0.0;
  var startY = 0.0;
  while (i < tokens.length) {
    final token = tokens[i];
    if (RegExp(r'^[A-Za-z]$').hasMatch(token)) {
      command = token;
      i++;
      if (command == 'Z' || command == 'z') {
        path.close();
        x = startX;
        y = startY;
        continue;
      }
    }
    switch (command) {
      case 'M':
      case 'm':
        final dx = double.parse(tokens[i++]);
        final dy = double.parse(tokens[i++]);
        if (command == 'm') {
          x += dx;
          y += dy;
        } else {
          x = dx;
          y = dy;
        }
        startX = x;
        startY = y;
        path.moveTo(x, y);
        command = command == 'm' ? 'l' : 'L';
      case 'L':
      case 'l':
        final dx = double.parse(tokens[i++]);
        final dy = double.parse(tokens[i++]);
        if (command == 'l') {
          x += dx;
          y += dy;
        } else {
          x = dx;
          y = dy;
        }
        path.lineTo(x, y);
      case 'H':
        x = double.parse(tokens[i++]);
        path.lineTo(x, y);
      case 'V':
        y = double.parse(tokens[i++]);
        path.lineTo(x, y);
      case 'h':
        x += double.parse(tokens[i++]);
        path.lineTo(x, y);
      case 'v':
        y += double.parse(tokens[i++]);
        path.lineTo(x, y);
      default:
        throw FormatException('Unsupported SVG path command: $command');
    }
  }
  return path;
}
