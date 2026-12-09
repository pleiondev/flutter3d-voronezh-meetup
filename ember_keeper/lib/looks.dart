/// Как выглядит аркада: свет, ловец и шары — меши и материалы.
library;

import 'package:flutter3d/flutter3d.dart';

/// Солнце сбоку и сверху: около 14 500 лк, пасмурный полдень.
LightNode arcadeLight() =>
    LightNode(intensity: 14476.0)..setLocalForward(Vector3(-0.3, -0.6, -1.0));

/// Ловец: голубая плашка.
MeshNode catcherNode(GraphicsDevice device) => MeshNode(
  DeviceMesh.upload(device, CuboidShape(size: Vector3(1.8, 0.3, 0.8)).build()),
  RenderMaterial(
    name: 'catcher',
    baseColor: LinearColor.fromSrgb(0.3, 0.6, 0.95, 1.0),
    roughness: 0.4,
  ),
);

/// Шары: один меш и один материал на все, каждый шар — узел, рисующий их.
final class OrbLook {
  /// Меш и материал шара на [device].
  OrbLook(GraphicsDevice device)
    : mesh = DeviceMesh.upload(device, const SphereShape(radius: 0.3).build()),
      material = RenderMaterial(
        name: 'orb',
        baseColor: LinearColor.fromSrgb(1.0, 0.62, 0.2, 1.0),
        metallic: 0.2,
        roughness: 0.3,
      );

  final DeviceMesh mesh;
  final RenderMaterial material;

  /// Узел ещё одного шара.
  MeshNode node() => MeshNode(mesh, material);
}
