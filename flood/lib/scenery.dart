/// How the run is lit and what surrounds it: a sky with a sun where the
/// level's sun is, fog that thickens with distance and thins with height,
/// soft shadows, ambient occlusion in the corners and bloom on what glows;
/// then light as a film has it: a halo and lens ghosts round the sun,
/// contact shadows and smoothed edges; and for the
/// water, caustics on the pond's floor.
library;

import 'package:flutter3d_game/flutter3d_game.dart';

/// The picture settings of every level in this game.
final RenderSettings scenery = RenderSettings(
  sky: SkySettings(
    enabled: true,
    zenith: const LinearColor(0.12, 0.30, 0.70),
    horizon: const LinearColor(0.62, 0.74, 0.90),
    nadir: const LinearColor(0.30, 0.34, 0.40),
    directionToSun: Vector3(0.35, 0.85, -0.40)..normalize(),
    sunIntensity: 4.0,
    glowStrength: 0.45,
  ),
  fog: const FogSettings(
    color: LinearColor(0.60, 0.71, 0.86),
    density: 0.005,
    heightFalloff: 0.12,
    skyBlend: 0.4,
    sunInScatter: 0.15,
  ),
  // The sun's apparent radius is in radians: 0.04 is about eight suns wide,
  // a penumbra of 8 cm a metre off the ground. Far more (0.8 was here) hits
  // the shader's cap of 16 texels, which is 15 cm in the near cascade and
  // 38 cm in the next, and the shadow broke off in a straight line where
  // one cascade meets the other.
  shadows: const ShadowSettings(
    resolution: 2048,
    directionalLightRadius: 0.04,
    // Lamps are bulbs of 5 cm: their shadows sharpen where they touch.
    pointLightRadius: 0.05,
    // Light through water: the ripples drawn as bright lines on the floor.
    translucentCasters: true,
    caustics: true,
  ),
  ambientOcclusion: const AmbientOcclusionSettings(
    enabled: true,
    radius: 0.6,
    strength: 0.5,
  ),
  // A thin dark line where the frog's feet touch the ground.
  contactShadows: const ContactShadowSettings(enabled: true),
  // Glow on what is brighter than white, and two faint lens ghosts when the
  // sun is in view: with six at full strength and the ring round it, every
  // bright edge threw a chain of rings across the screen.
  bloom: const BloomSettings(
    intensity: 0.08,
    threshold: 0.9,
    halation: 0.6,
    lensFlare: LensFlareSettings(
      enabled: true,
      intensity: 0.3,
      ghosts: 2,
      halo: 0.0,
    ),
  ),
  // Edges smoothed in the frame itself: no crawling stairs on the rails.
  // Not the temporal resolve: it cost a dropped frame in four while running,
  // and the volumetric fog with its rays a third of the frame on a Retina
  // screen, so neither is on here.
  antiAlias: const AntiAliasSettings(enabled: true),
);
