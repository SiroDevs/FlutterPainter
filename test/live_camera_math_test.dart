import 'dart:math' as math;

import 'package:flutter/painting.dart';
import 'package:flutter_painter/domain/models/model3d/points.dart';
import 'package:flutter_painter/domain/models/model3d/view_angle.dart';
import 'package:flutter_painter/domain/models/model3d/view_side.dart';
import 'package:flutter_painter/domain/services/projection/camera/camera_angles.dart';
import 'package:flutter_painter/domain/services/projection/transforms/exports.dart';
import 'package:flutter_painter/feature/editor/widgets/canvas/view_cube/view_cube_geometry.dart';
import 'package:flutter_test/flutter_test.dart';

void expectRowClose(Point3 actual, Point3 expected) {
  expect(actual.dx, closeTo(expected.dx, 1e-9));
  expect(actual.dy, closeTo(expected.dy, 1e-9));
  expect(actual.dz, closeTo(expected.dz, 1e-9));
}

void main() {
  group('standard views', () {
    test('every side ends up looking straight at the viewer', () {
      for (final side in ViewSide.values) {
        final angles = anglesOfEye(side.eye);
        final view = ViewTransform(
          ViewAngle(name: '', yaw: angles.yaw, pitch: angles.pitch),
          Point3.zero,
        );
        expectRowClose(view.turn(side.eye), const Point3(0, 0, -1));
      }
    });

    test('eye and camera angles convert both ways', () {
      for (final yaw in [-3.0, -1.2, 0.0, 0.7, 2.9]) {
        for (final pitch in [-1.4, -0.3, 0.0, 0.5, 1.4]) {
          final angles = anglesOfEye(eyeOf(yaw, pitch));
          expect(wrapAngle(angles.yaw - yaw), closeTo(0, 1e-9));
          expect(angles.pitch, closeTo(pitch, 1e-9));
        }
      }
    });

    test('the isometric corner is front, right and top', () {
      final angles = anglesOfEye(kIsometricEye);
      expect(angles.yaw, closeTo(math.pi / 4, 1e-9));
      expect(angles.pitch, closeTo(math.atan(1 / math.sqrt2), 1e-9));
    });

    test('looking straight down keeps the yaw it was given', () {
      final angles = anglesOfEye(ViewSide.top.eye, yawWhenVertical: 0.4);
      expect(angles.yaw, 0.4);
      expect(angles.pitch, closeTo(math.pi / 2, 1e-9));
    });
  });

  group('matrix to pose', () {
    test('gives back a pose that builds the same turn', () {
      for (final yaw in [-2.5, -0.4, 0.9, 2.2]) {
        for (final pitch in [-1.2, 0.0, 0.8]) {
          for (final roll in [-2.0, 0.3, 1.7]) {
            final original = Matrix3.pose(yaw: yaw, pitch: pitch, roll: roll);
            final back = original.toPose();
            final rebuilt = Matrix3.pose(
              yaw: back.yaw,
              pitch: back.pitch,
              roll: back.roll,
            );
            expectRowClose(rebuilt.top, original.top);
            expectRowClose(rebuilt.middle, original.middle);
            expectRowClose(rebuilt.bottom, original.bottom);
          }
        }
      }
    });
  });

  group('view cube', () {
    final geometry = ViewCubeGeometry(
      const ViewAngle(name: ''),
      const Size.square(88),
    );

    test('the middle of the front face picks the front view', () {
      final cell = geometry.cellAt(geometry.project(const Point3(0, 0, -1)));
      expect(cell, (side: ViewSide.front, across: 0, down: 0));
    });

    test('a face corner picks a corner view between three faces', () {
      final corner = geometry.project(const Point3(0.9, 0.9, -1));
      final cell = geometry.cellAt(corner);
      expect(cell, (side: ViewSide.front, across: 1, down: 1));
      expectRowClose(geometry.lookFrom(cell!), const Point3(1, 1, -1));
    });

    test('a point outside the cube picks nothing', () {
      expect(geometry.cellAt(const Offset(1, 1)), isNull);
    });
  });
}
