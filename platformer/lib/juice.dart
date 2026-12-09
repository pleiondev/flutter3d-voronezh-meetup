/// What the run looks like when something happens in it: a burst of
/// particles where a coin was, dust under a landing, the camera kicked by a
/// spring and shaken by a death, and a ring across the picture for a coin.
///
/// Deciding is a table ([juiceTable]) a test can ask with no device; showing
/// is [Juice.perform], once a frame, from what the view's [ReactionsPlugin]
/// heard on the bus.
library;

import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:flutter3d_game/flutter3d_game.dart'
    show Flutter3dEngine, Flutter3dPlugin, LinearColor;
import 'package:flutter3d_game_kit/reactions.dart';
import 'package:flutter3d_game_platformer/flutter3d_game_platformer.dart';
import 'package:flutter3d_particles/flutter3d_particles.dart';
import 'package:flutter3d_post/distortion.dart';
import 'package:vector_math/vector_math.dart';

/// The particle recipes this game throws. Colours are linear and go above one
/// on purpose: the bloom picks up what is brighter than white.
abstract final class Bursts {
  /// The puff a landing raises.
  static final ParticleEffect dust = ParticleEffect(
    count: 14,
    lifetime: const Range(0.25, 0.55),
    size: const Range(0.14, 0.34),
    color: LinearColor(0.72, 0.68, 0.60, 0.9),
    emitter: const SphereEmitter(
      radius: Range(0.15, 0.35),
      speed: Range(1.2, 2.6),
    ),
    affectors: <ParticleAffector>[
      const ParticleGravity(acceleration: -2.2),
      const ParticleDrag(3.4),
      const ParticleSizeOverLife(from: 0.7, to: 1.6),
      const ParticleFade(startsAt: 0.35),
    ],
  );

  /// The flash a coin leaves where it was.
  static final ParticleEffect coin = ParticleEffect(
    count: 18,
    lifetime: const Range(0.25, 0.5),
    size: const Range(0.08, 0.2),
    color: LinearColor(2.4, 1.8, 0.45, 1.0),
    emitter: const SphereEmitter(
      radius: Range(0.05, 0.15),
      speed: Range(1.6, 3.4),
    ),
    affectors: <ParticleAffector>[
      const ParticleGravity(acceleration: -3.5),
      const ParticleDrag(2.2),
      const ParticleFade(),
    ],
  );

  /// The puff a spring makes when it throws somebody.
  static final ParticleEffect spring = ParticleEffect(
    count: 24,
    lifetime: const Range(0.2, 0.45),
    size: const Range(0.12, 0.26),
    color: LinearColor(1.4, 1.1, 0.5, 1.0),
    emitter: const ConeEmitter(
      halfAngle: 26.0 * math.pi / 180.0,
      speed: Range(3.0, 6.0),
    ),
    affectors: <ParticleAffector>[
      const ParticleGravity(acceleration: -4.0),
      const ParticleDrag(2.0),
      const ParticleFade(),
    ],
  );

  /// The flare a checkpoint gives when it becomes yours.
  static final ParticleEffect checkpoint = ParticleEffect(
    count: 30,
    lifetime: const Range(0.5, 1.0),
    size: const Range(0.10, 0.22),
    color: LinearColor(0.45, 1.8, 0.75, 1.0),
    emitter: const ConeEmitter(
      halfAngle: 16.0 * math.pi / 180.0,
      speed: Range(2.0, 4.5),
    ),
    affectors: <ParticleAffector>[
      const ParticleGravity(acceleration: -1.2),
      const ParticleDrag(1.6),
      const ParticleFade(),
    ],
  );

  /// What a death throws out.
  static final ParticleEffect death = ParticleEffect(
    count: 40,
    lifetime: const Range(0.4, 0.9),
    size: const Range(0.14, 0.30),
    color: LinearColor(1.6, 0.5, 0.35, 1.0),
    emitter: const SphereEmitter(
      radius: Range(0.15, 0.4),
      speed: Range(2.5, 7.0),
    ),
    affectors: <ParticleAffector>[
      const ParticleGravity(acceleration: -6.0),
      const ParticleDrag(1.4),
      const ParticleFade(),
    ],
  );
}

final Vector3 _up = Vector3(0.0, 1.0, 0.0);

/// What each event of the genre looks like. [runnerAt] is where the runner
/// is, for the events that do not say where they happened; [landingSpeed]
/// how hard the last landing was, in metres a second.
///
/// A coin sets [Reaction.flash], which this game shows as a shockwave.
ReactionTable juiceTable({
  required Vector3 Function() runnerAt,
  required double Function() landingSpeed,
}) => ReactionTable()
  ..on<CollectibleTaken>((rule) {
    rule.out.bursts.add(Shown(Bursts.coin, rule.event.collectible.origin));
    rule.out.flash = true;
  })
  ..on<SpringFired>((rule) {
    rule.out.bursts.add(Shown(Bursts.spring, rule.event.at, direction: _up));
    rule.out.jolts.add(Felt.kick(Vector3(0.0, 0.10, 0.0)));
  })
  ..on<CheckpointReached>(
    (rule) => rule.out.bursts.add(
      Shown(Bursts.checkpoint, rule.event.checkpoint.at, direction: _up),
    ),
  )
  ..on<Landed>((rule) {
    final speed = landingSpeed();
    // A step off a kerb shows nothing: a camera that dips at every hop is a
    // camera nobody can look at.
    if (speed < 6.0) return;
    rule.out.bursts.add(Shown(Bursts.dust, runnerAt()));
    final hardness = (speed / 20.0).clamp(0.0, 1.0);
    rule.out.jolts.add(Felt.kick(Vector3(0.0, -0.18 * hardness, 0.0)));
  })
  ..on<RunnerDied>((rule) {
    rule.out.bursts.add(Shown(Bursts.death, runnerAt()));
    rule.out.jolts.add(const Felt.shake(0.5, seconds: 0.4));
  });

/// The game's effects: one particle pool, the reactions heard from the bus,
/// the shockwave, and whether motion is wanted at all.
final class Juice {
  /// Effects for the runner [runnerAt] says, landing as hard as
  /// [landingSpeed] says.
  Juice({
    required Vector3 Function() runnerAt,
    required double Function() landingSpeed,
  }) : table = juiceTable(runnerAt: runnerAt, landingSpeed: landingSpeed);

  /// What each event looks like.
  final ReactionTable table;

  /// Every particle this game draws: one pool, one draw call.
  final ParticleSystem particles = ParticleSystem(capacity: 2000);

  /// The table, heard on the bus's frame channel.
  late final ReactionsPlugin reactions = ReactionsPlugin(
    table,
    id: 'parkour.juice',
  );

  /// The rings a coin sends across the picture.
  final ShockwaveAddon shockwaves = ShockwaveAddon();

  /// Off when the system asks for less motion: no shake, no kick, no ring.
  /// The particles stay.
  bool reducedMotion = false;

  /// What goes into the view's plugins.
  List<Flutter3dPlugin> get plugins => <Flutter3dPlugin>[
    reactions,
    shockwaves,
  ];

  /// Puts [particles] into [engine]'s scene pass, where the bloom sees them.
  void attach(Flutter3dEngine engine) => engine.renderer.renderSteps
      .addContributor(ParticleContributor(particles));

  /// Reads the system's "reduce motion" from [context].
  void readMotion(BuildContext context) =>
      reducedMotion = MediaQuery.disableAnimationsOf(context);

  /// Shows [reaction]: bursts always; jolts and the ring unless
  /// [reducedMotion].
  void perform(Reaction reaction, FollowCamera? camera) {
    reaction.showIn(particles);
    camera?.motion = reducedMotion ? 0.0 : 1.0;
    if (reducedMotion) return;
    reaction.feel(camera?.rig, haptic: false);
    if (reaction.flash) {
      shockwaves.spawn(const Shockwave(x: 0.5, y: 0.55, strength: 0.025));
    }
  }

  /// Once a frame, in the animate phase: what the steps decided, shown, and
  /// the particles moved on by [dt].
  void frame(double dt, FollowCamera? camera) {
    perform(reactions.drain(), camera);
    particles.update(dt);
  }
}
