import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

// Draws a directional rider marker (colored disc + bike glyph, facing
// north/up) once and caches the PNG bytes. Marker.rotation then turns the
// whole icon to face the rider's actual bearing — a plain default pin can't
// convey direction of travel the way this can.
abstract final class RiderMarkerIcon {
  static BitmapDescriptor? _cached;

  static Future<BitmapDescriptor> get() async => _cached ??= await _build();

  static Future<BitmapDescriptor> _build() async {
    const double size = 96;
    const center = Offset(size / 2, size / 2);

    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder, const Rect.fromLTWH(0, 0, size, size));

    canvas.drawCircle(
      center,
      size / 2 - 4,
      Paint()..color = Colors.white.withValues(alpha: 0.95),
    );
    canvas.drawCircle(
      center,
      size / 2 - 10,
      Paint()..color = const Color(0xFF2F80ED),
    );

    const iconSize = 46.0;
    final iconPainter = TextPainter(textDirection: TextDirection.ltr)
      ..text = TextSpan(
        text: String.fromCharCode(Icons.two_wheeler.codePoint),
        style: TextStyle(
          fontSize: iconSize,
          fontFamily: Icons.two_wheeler.fontFamily,
          package: Icons.two_wheeler.fontPackage,
          color: Colors.white,
        ),
      )
      ..layout();
    iconPainter.paint(
      canvas,
      Offset(center.dx - iconPainter.width / 2, center.dy - iconPainter.height / 2),
    );

    final picture = recorder.endRecording();
    final image = await picture.toImage(size.toInt(), size.toInt());
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);

    return BitmapDescriptor.bytes(
      bytes!.buffer.asUint8List(),
      width: 40,
      height: 40,
    );
  }
}
