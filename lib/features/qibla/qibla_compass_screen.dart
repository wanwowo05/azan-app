import 'dart:async';
import 'dart:math' as math;

import 'package:azan_app/core/calculations/qibla_calculator.dart';
import 'package:azan_app/core/theme/app_theme.dart';
import 'package:azan_app/core/theme/design_tokens.dart';
import 'package:azan_app/state/app_providers.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sensors_plus/sensors_plus.dart';
import 'package:url_launcher/url_launcher.dart';

enum _QiblaViewMode {
  compass,
  mapLine,
}

/// Dual Qibla View:
/// 1) Editorial precision compass dial using magnetometer + accelerometer,
///    circular smoothing, magnetic interference banner, and Figure-8 calibration.
/// 2) Interactive Street & Building Qibla Bearing Vector Map for hotels/airports
///    with metal interference, plus one-tap Google Maps handoff.
class QiblaCompassScreen extends ConsumerStatefulWidget {
  const QiblaCompassScreen({super.key});

  @override
  ConsumerState<QiblaCompassScreen> createState() =>
      _QiblaCompassScreenState();
}

class _QiblaCompassScreenState extends ConsumerState<QiblaCompassScreen> {
  final CircularAngleSmoother _smoother = CircularAngleSmoother(alpha: 0.22);
  StreamSubscription<MagnetometerEvent>? _magSub;
  StreamSubscription<AccelerometerEvent>? _accSub;

  double _ax = 0.0;
  double _ay = 0.0;
  double _az = 9.81;
  double? _headingDeg;
  double _fieldStrengthUt = 45.0;
  MagneticFieldHealth _fieldHealth = MagneticFieldHealth.normal;
  bool _sensorMissing = false;
  bool _wasAligned = false;

  _QiblaViewMode _viewMode = _QiblaViewMode.compass;
  double _streetAxisDeg = 0.0; // Facing axis in Map Line view (0 = True North)

  @override
  void initState() {
    super.initState();
    _startSensors();
  }

  void _startSensors() {
    try {
      _accSub = accelerometerEventStream().listen(
        (event) {
          _ax = event.x;
          _ay = event.y;
          _az = event.z;
        },
        onError: (_) {},
      );

      _magSub = magnetometerEventStream().listen(
        (event) {
          final loc = ref.read(appSettingsProvider).location;
          final decl = QiblaCalculator.estimateDeclinationDegrees(
            latitude: loc.latitude,
            longitude: loc.longitude,
          );
          final rawHeading = QiblaCalculator.tiltCompensatedHeading(
            mx: event.x,
            my: event.y,
            mz: event.z,
            ax: _ax,
            ay: _ay,
            az: _az,
            declinationDeg: decl,
          );
          final smoothed = _smoother.update(rawHeading);
          final magUt =
              QiblaCalculator.fieldMagnitude(event.x, event.y, event.z);
          final health = QiblaCalculator.classifyMagneticHealth(magUt);

          final qibla = QiblaCalculator.qiblaBearingDegrees(
            latitude: loc.latitude,
            longitude: loc.longitude,
          );
          final delta = QiblaCalculator.shortestDeltaDegrees(
            currentHeading: smoothed,
            qiblaBearing: qibla,
          ).abs();
          final aligned = delta <= 2.5;
          if (aligned && !_wasAligned && _viewMode == _QiblaViewMode.compass) {
            HapticFeedback.mediumImpact();
          }
          _wasAligned = aligned;

          if (mounted) {
            setState(() {
              _headingDeg = smoothed;
              _fieldStrengthUt = magUt;
              _fieldHealth = health;
            });
          }
        },
        onError: (_) {
          if (mounted) setState(() => _sensorMissing = true);
        },
      );
    } catch (_) {
      _sensorMissing = true;
    }
  }

  @override
  void dispose() {
    _magSub?.cancel();
    _accSub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final loc = ref.watch(appSettingsProvider).location;
    final colors = context.imanColors;
    final qiblaBearing = QiblaCalculator.qiblaBearingDegrees(
      latitude: loc.latitude,
      longitude: loc.longitude,
    );
    final distanceKm = QiblaCalculator.distanceToKaabaKm(
      latitude: loc.latitude,
      longitude: loc.longitude,
    );
    final decl = QiblaCalculator.estimateDeclinationDegrees(
      latitude: loc.latitude,
      longitude: loc.longitude,
    );
    final qiblaCardinal = _cardinal16(qiblaBearing);

    final heading = _headingDeg ?? 0.0;
    final delta = _headingDeg == null
        ? null
        : QiblaCalculator.shortestDeltaDegrees(
            currentHeading: heading,
            qiblaBearing: qiblaBearing,
          );
    final isAligned = delta != null && delta.abs() <= 2.5;

    final mapTurnDelta = QiblaCalculator.shortestDeltaDegrees(
      currentHeading: _streetAxisDeg,
      qiblaBearing: qiblaBearing,
    );

    return Scaffold(
      appBar: AppBar(
        title: const Text('Qibla Finder'),
        actions: [
          IconButton(
            tooltip: 'Calibration Guide',
            icon: const Icon(Icons.help_outline_rounded),
            onPressed: () => _showCalibrationDialog(context),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.md,
          AppSpacing.lg,
          AppSpacing.xxl,
        ),
        children: [
          // Editorial Segmented Toggle: Compass | Map Line
          Material(
            color: colors.cardSurface,
            shape: RoundedRectangleBorder(
              borderRadius: AppRadii.mdAll,
              side: BorderSide(
                color: colors.subtleBorder,
                width: AppSpacing.hairlineWidth,
              ),
            ),
            clipBehavior: Clip.antiAlias,
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.xs),
              child: Row(
              children: [
                Expanded(
                  child: _ModeTabButton(
                    label: 'Compass',
                    icon: Icons.explore_outlined,
                    selected: _viewMode == _QiblaViewMode.compass,
                    colors: colors,
                    onTap: () {
                      HapticFeedback.selectionClick();
                      setState(() => _viewMode = _QiblaViewMode.compass);
                    },
                  ),
                ),
                const SizedBox(width: AppSpacing.xs),
                Expanded(
                  child: _ModeTabButton(
                    label: 'Map Line',
                    icon: Icons.map_outlined,
                    selected: _viewMode == _QiblaViewMode.mapLine,
                    colors: colors,
                    onTap: () {
                      HapticFeedback.selectionClick();
                      setState(() => _viewMode = _QiblaViewMode.mapLine);
                    },
                  ),
                ),
              ],
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.md),

          if (_viewMode == _QiblaViewMode.compass) ...[
            if (_fieldHealth != MagneticFieldHealth.normal && !_sensorMissing)
              Container(
                margin: const EdgeInsets.only(bottom: AppSpacing.md),
                padding: const EdgeInsets.all(AppSpacing.md),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.errorContainer,
                  borderRadius: AppRadii.mdAll,
                  border: Border.all(
                    color: Theme.of(context).colorScheme.error.withAlpha(90),
                    width: AppSpacing.hairlineWidth,
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.warning_amber_rounded,
                      color: Theme.of(context).colorScheme.onErrorContainer,
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _fieldHealth == MagneticFieldHealth.strongInterference
                                ? 'Strong magnetic interference (${_fieldStrengthUt.round()} µT). Move away from magnets/metal and wave phone in a Figure-8, or switch to Map Line.'
                                : 'Weak magnetic calibration (${_fieldStrengthUt.round()} µT). Tap ? for Figure-8 calibration.',
                            style: TextStyle(
                              fontSize: 12.5,
                              color: Theme.of(context)
                                  .colorScheme
                                  .onErrorContainer,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            if (_sensorMissing || _headingDeg == null)
              Container(
                padding: const EdgeInsets.all(AppSpacing.lg),
                decoration: BoxDecoration(
                  color: colors.cardSurface,
                  borderRadius: AppRadii.lgAll,
                  border: Border.all(
                    color: colors.subtleBorder,
                    width: AppSpacing.hairlineWidth,
                  ),
                ),
                child: Column(
                  children: [
                    Icon(
                      Icons.explore_off_outlined,
                      size: 28,
                      color: colors.accent,
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      _sensorMissing
                          ? 'No magnetometer sensor detected. Use the Map Line view below to align with surrounding streets.'
                          : 'Waiting for compass sensor reading... Hold phone flat and wave in a Figure-8.',
                      textAlign: TextAlign.center,
                      style: AppTypography.captionStyle(
                        color: colors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: AppSpacing.lg),
            Center(
              child: SizedBox(
                width: 284,
                height: 284,
                child: CustomPaint(
                  painter: _EditorialQiblaDialPainter(
                    headingDeg: heading,
                    qiblaBearingDeg: qiblaBearing,
                    accentColor: colors.accent,
                    surfaceColor: colors.cardSurface,
                    inkColor: colors.textPrimary,
                    secondaryInkColor: colors.textSecondary,
                    hairlineColor: colors.subtleBorder,
                    isAligned: isAligned,
                  ),
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            Center(
              child: Text(
                isAligned
                    ? 'Aligned with Qibla'
                    : delta == null
                        ? 'Qibla: ${qiblaBearing.toStringAsFixed(1)}° $qiblaCardinal'
                        : delta > 0
                            ? 'Turn right ${delta.abs().toStringAsFixed(0)}°'
                            : 'Turn left ${delta.abs().toStringAsFixed(0)}°',
                style: AppTypography.displayTitle(
                  color: isAligned ? colors.accent : colors.textPrimary,
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            Center(
              child: Text(
                'True North Bearing ${qiblaBearing.toStringAsFixed(1)}° $qiblaCardinal',
                style: AppTypography.captionStyle(color: colors.textSecondary),
              ),
            ),
          ] else ...[
            // Map Line View: Interactive Street & Building Qibla Bearing Vector Map
            Container(
              padding: const EdgeInsets.all(AppSpacing.lg),
              decoration: BoxDecoration(
                color: colors.cardSurface,
                borderRadius: AppRadii.lgAll,
                border: Border.all(
                  color: colors.subtleBorder,
                  width: AppSpacing.hairlineWidth,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'STREET & BUILDING VECTOR MAP',
                              style: AppTypography.sectionLabelStyle(
                                color: colors.textSecondary,
                              ),
                            ),
                            const SizedBox(height: AppSpacing.xs),
                            Text(
                              '${qiblaBearing.toStringAsFixed(1)}° $qiblaCardinal',
                              style: AppTypography.displayTitle(
                                color: colors.accent,
                              ),
                            ),
                          ],
                        ),
                      ),
                      OutlinedButton(
                        onPressed: () {
                          HapticFeedback.selectionClick();
                          setState(() => _streetAxisDeg = 0.0);
                        },
                        child: const Text('True North'),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    'Drag the map or slider to match the street or corridor axis you are facing (ideal when hotel/airport steel interferes with sensors).',
                    style: AppTypography.captionStyle(
                      color: colors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Center(
                    child: GestureDetector(
                      onHorizontalDragUpdate: (details) {
                        setState(() {
                          _streetAxisDeg =
                              (_streetAxisDeg - details.delta.dx * 0.65) %
                                  360.0;
                          if (_streetAxisDeg < 0) _streetAxisDeg += 360.0;
                        });
                      },
                      child: SizedBox(
                        width: 284,
                        height: 284,
                        child: ClipRRect(
                          borderRadius: AppRadii.lgAll,
                          child: CustomPaint(
                            painter: _StreetVectorMapPainter(
                              streetAxisDeg: _streetAxisDeg,
                              qiblaBearingDeg: qiblaBearing,
                              qiblaLabel:
                                  '${qiblaBearing.toStringAsFixed(1)}° $qiblaCardinal',
                              surfaceColor: colors.bodyBackground,
                              blockColor: colors.headerBackground,
                              accentColor: colors.accent,
                              inkColor: colors.textPrimary,
                              secondaryInkColor: colors.textSecondary,
                              hairlineColor: colors.subtleBorder,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Center(
                    child: Text(
                      mapTurnDelta.abs() <= 2.5
                          ? 'Facing Qibla along ${_streetAxisDeg.toStringAsFixed(0)}° ${_cardinal16(_streetAxisDeg)}'
                          : 'From ${_streetAxisDeg.toStringAsFixed(0)}° ${_cardinal16(_streetAxisDeg)}, face ${mapTurnDelta.abs().toStringAsFixed(1)}° ${mapTurnDelta > 0 ? 'right' : 'left'} for Qibla',
                      textAlign: TextAlign.center,
                      style: AppTypography.captionStyle(
                        color: colors.textPrimary,
                      ).copyWith(fontWeight: FontWeight.w700),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Row(
                    children: [
                      Text(
                        'Facing Axis',
                        style: AppTypography.captionStyle(
                          color: colors.textSecondary,
                        ),
                      ),
                      Expanded(
                        child: Slider(
                          value: _streetAxisDeg,
                          min: 0.0,
                          max: 359.0,
                          onChanged: (v) => setState(() => _streetAxisDeg = v),
                        ),
                      ),
                      Text(
                        '${_streetAxisDeg.toStringAsFixed(0)}° ${_cardinal16(_streetAxisDeg)}',
                        style: AppTypography.captionStyle(
                          color: colors.textPrimary,
                        ).copyWith(fontWeight: FontWeight.w700),
                      ),
                    ],
                  ),
                  Wrap(
                    spacing: AppSpacing.sm,
                    runSpacing: AppSpacing.xs,
                    children: [
                      for (final preset in const [
                        ('N 0°', 0.0),
                        ('E 90°', 90.0),
                        ('S 180°', 180.0),
                        ('W 270°', 270.0),
                      ])
                        OutlinedButton(
                          onPressed: () {
                            HapticFeedback.selectionClick();
                            setState(() => _streetAxisDeg = preset.$2);
                          },
                          child: Text(preset.$1),
                        ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.md),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: () => _openBearingInGoogleMaps(
                        latitude: loc.latitude,
                        longitude: loc.longitude,
                      ),
                      icon: const Icon(Icons.open_in_new_rounded, size: 18),
                      label: const Text('Open Bearing in Google Maps'),
                    ),
                  ),
                ],
              ),
            ),
          ],

          const SizedBox(height: AppSpacing.lg),

          // Editorial Metrics Panel
          Container(
            padding: const EdgeInsets.all(AppSpacing.lg),
            decoration: BoxDecoration(
              color: colors.cardSurface,
              borderRadius: AppRadii.lgAll,
              border: Border.all(
                color: colors.subtleBorder,
                width: AppSpacing.hairlineWidth,
              ),
            ),
            child: Column(
              children: [
                _MetricRow(
                  label: 'Location',
                  value: '${loc.label} (${loc.country})',
                  colors: colors,
                ),
                Divider(height: 18, color: colors.subtleBorder),
                _MetricRow(
                  label: 'Qibla Bearing (True North)',
                  value: '${qiblaBearing.toStringAsFixed(1)}° $qiblaCardinal',
                  colors: colors,
                ),
                Divider(height: 18, color: colors.subtleBorder),
                _MetricRow(
                  label: 'Distance to Kaaba',
                  value: '${distanceKm.round()} km',
                  colors: colors,
                ),
                Divider(height: 18, color: colors.subtleBorder),
                _MetricRow(
                  label: 'Magnetic Declination Est.',
                  value: '${decl >= 0 ? '+' : ''}${decl.toStringAsFixed(1)}°',
                  colors: colors,
                ),
                Divider(height: 18, color: colors.subtleBorder),
                _MetricRow(
                  label: 'Ambient Magnetic Field',
                  value: '${_fieldStrengthUt.toStringAsFixed(1)} µT',
                  colors: colors,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _openBearingInGoogleMaps({
    required double latitude,
    required double longitude,
  }) async {
    HapticFeedback.lightImpact();
    final uri = Uri.https('www.google.com', '/maps/dir/', {
      'api': '1',
      'origin':
          '${latitude.toStringAsFixed(5)},${longitude.toStringAsFixed(5)}',
      'destination':
          '${QiblaCalculator.kaabaLatitude},${QiblaCalculator.kaabaLongitude}',
    });
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
      return;
    }
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not open Google Maps.')),
      );
    }
  }

  String _cardinal16(double degrees) {
    const dirs = [
      'N',
      'NNE',
      'NE',
      'ENE',
      'E',
      'ESE',
      'SE',
      'SSE',
      'S',
      'SSW',
      'SW',
      'WSW',
      'W',
      'WNW',
      'NW',
      'NNW',
    ];
    final idx = (((degrees % 360.0) + 360.0) % 360.0 / 22.5).round() % 16;
    return dirs[idx];
  }

  void _showCalibrationDialog(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Compass Calibration (Figure-8)'),
        content: const Text(
          '1. Remove magnetic phone cases or metal desk mounts.\n'
          '2. Hold your phone flat and rotate your wrist smoothly in a large Figure-8 (∞) pattern 3–4 times.\n'
          '3. Normal Earth magnetic flux is 22–68 µT. If readings stay abnormal in hotels or airports, switch to the Map Line tab to align with a street or corridor.',
        ),
        actions: [
          TextButton(
            onPressed: () {
              _smoother.reset();
              Navigator.pop(ctx);
            },
            child: const Text('Reset & Continue'),
          ),
        ],
      ),
    );
  }
}

class _ModeTabButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool selected;
  final ImanThemeColors colors;
  final VoidCallback onTap;

  const _ModeTabButton({
    required this.label,
    required this.icon,
    required this.selected,
    required this.colors,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: AppRadii.smAll,
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
        decoration: BoxDecoration(
          color: selected ? colors.activeRowTint : Colors.transparent,
          borderRadius: AppRadii.smAll,
          border: Border.all(
            color: selected ? colors.accent : Colors.transparent,
            width: AppSpacing.hairlineWidth,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 16,
              color: selected ? colors.accent : colors.textSecondary,
            ),
            const SizedBox(width: AppSpacing.xs),
            Text(
              label,
              style: TextStyle(
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                color: selected ? colors.accent : colors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MetricRow extends StatelessWidget {
  final String label;
  final String value;
  final ImanThemeColors colors;

  const _MetricRow({
    required this.label,
    required this.value,
    required this.colors,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: AppTypography.captionStyle(color: colors.textSecondary),
          ),
        ),
        Text(
          value,
          style: AppTypography.captionStyle(color: colors.textPrimary)
              .copyWith(fontWeight: FontWeight.w700),
        ),
      ],
    );
  }
}

class _EditorialQiblaDialPainter extends CustomPainter {
  final double headingDeg;
  final double qiblaBearingDeg;
  final Color accentColor;
  final Color surfaceColor;
  final Color inkColor;
  final Color secondaryInkColor;
  final Color hairlineColor;
  final bool isAligned;

  const _EditorialQiblaDialPainter({
    required this.headingDeg,
    required this.qiblaBearingDeg,
    required this.accentColor,
    required this.surfaceColor,
    required this.inkColor,
    required this.secondaryInkColor,
    required this.hairlineColor,
    required this.isAligned,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2 - 12;

    // Matte dial surface & concentric hairline rings
    canvas.drawCircle(center, radius, Paint()..color = surfaceColor);
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..color = isAligned ? accentColor : hairlineColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = isAligned ? 2.0 : 1.0,
    );
    canvas.drawCircle(
      center,
      radius - 26,
      Paint()
        ..color = hairlineColor.withAlpha(180)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0,
    );

    // Subtle crosshair hairlines
    final crossPaint = Paint()
      ..color = hairlineColor.withAlpha(140)
      ..strokeWidth = 1.0;
    canvas.drawLine(
      Offset(center.dx - radius + 34, center.dy),
      Offset(center.dx + radius - 34, center.dy),
      crossPaint,
    );
    canvas.drawLine(
      Offset(center.dx, center.dy - radius + 34),
      Offset(center.dx, center.dy + radius - 34),
      crossPaint,
    );

    // Fixed device-top alignment marker
    canvas.drawLine(
      Offset(center.dx, center.dy - radius - 6),
      Offset(center.dx, center.dy - radius + 6),
      Paint()
        ..color = isAligned ? accentColor : inkColor
        ..strokeWidth = 2.0
        ..strokeCap = StrokeCap.round,
    );

    // Rotate compass rose by -headingDeg
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(-headingDeg * math.pi / 180.0);

    for (var deg = 0; deg < 360; deg += 5) {
      final isMajor = deg % 30 == 0;
      final isMedium = deg % 15 == 0;
      final tickLen = isMajor ? 10.0 : (isMedium ? 6.0 : 3.5);
      final rad = (deg - 90) * math.pi / 180.0;
      final p1 = Offset(
        math.cos(rad) * (radius - tickLen - 2),
        math.sin(rad) * (radius - tickLen - 2),
      );
      final p2 = Offset(
        math.cos(rad) * (radius - 2),
        math.sin(rad) * (radius - 2),
      );
      canvas.drawLine(
        p1,
        p2,
        Paint()
          ..color = isMajor
              ? inkColor.withAlpha(180)
              : secondaryInkColor.withAlpha(90)
          ..strokeWidth = isMajor ? 1.3 : 0.8,
      );
    }

    // Cardinal letters
    const cardinals = [
      (0.0, 'N', true),
      (90.0, 'E', false),
      (180.0, 'S', false),
      (270.0, 'W', false),
    ];
    for (final c in cardinals) {
      final rad = (c.$1 - 90) * math.pi / 180.0;
      final pos = Offset(
        math.cos(rad) * (radius - 19),
        math.sin(rad) * (radius - 19),
      );
      final tp = TextPainter(
        text: TextSpan(
          text: c.$2,
          style: TextStyle(
            color: c.$3 ? accentColor : secondaryInkColor,
            fontWeight: c.$3 ? FontWeight.w800 : FontWeight.w600,
            fontSize: 11,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, pos - Offset(tp.width / 2, tp.height / 2));
    }

    // Subtle accent Qibla vector
    canvas.rotate(qiblaBearingDeg * math.pi / 180.0);
    canvas.drawLine(
      const Offset(0, 14),
      Offset(0, -radius + 30),
      Paint()
        ..color = accentColor
        ..strokeWidth = 2.0
        ..strokeCap = StrokeCap.round,
    );

    final tipPath = Path()
      ..moveTo(0, -radius + 26)
      ..lineTo(-6, -radius + 38)
      ..lineTo(6, -radius + 38)
      ..close();
    canvas.drawPath(tipPath, Paint()..color = accentColor);

    // Precision square Kaaba anchor at vector tip
    final kaabaRect = Rect.fromCenter(
      center: Offset(0, -radius + 20),
      width: 10,
      height: 10,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(kaabaRect, const Radius.circular(2)),
      Paint()..color = inkColor,
    );

    canvas.restore();

    // Center hub
    canvas.drawCircle(center, 4.5, Paint()..color = accentColor);
    canvas.drawCircle(
      center,
      8.5,
      Paint()
        ..color = accentColor.withAlpha(90)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0,
    );
  }

  @override
  bool shouldRepaint(covariant _EditorialQiblaDialPainter oldDelegate) {
    return oldDelegate.headingDeg != headingDeg ||
        oldDelegate.qiblaBearingDeg != qiblaBearingDeg ||
        oldDelegate.isAligned != isAligned ||
        oldDelegate.accentColor != accentColor;
  }
}

class _StreetVectorMapPainter extends CustomPainter {
  final double streetAxisDeg;
  final double qiblaBearingDeg;
  final String qiblaLabel;
  final Color surfaceColor;
  final Color blockColor;
  final Color accentColor;
  final Color inkColor;
  final Color secondaryInkColor;
  final Color hairlineColor;

  const _StreetVectorMapPainter({
    required this.streetAxisDeg,
    required this.qiblaBearingDeg,
    required this.qiblaLabel,
    required this.surfaceColor,
    required this.blockColor,
    required this.accentColor,
    required this.inkColor,
    required this.secondaryInkColor,
    required this.hairlineColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2 - 14;

    // Background architectural sheet
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = surfaceColor,
    );

    // Rotate architectural street grid & True North by -streetAxisDeg
    // so the top of the frame represents the street/corridor axis user faces.
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(-streetAxisDeg * math.pi / 180.0);

    // Architectural street avenues & cross-streets
    final streetPaint = Paint()
      ..color = hairlineColor
      ..strokeWidth = 1.0;
    const gridStep = 44.0;
    for (var d = -4; d <= 4; d++) {
      final offset = d * gridStep;
      canvas.drawLine(
        Offset(offset, -size.height),
        Offset(offset, size.height),
        streetPaint,
      );
      canvas.drawLine(
        Offset(-size.width, offset),
        Offset(size.width, offset),
        streetPaint,
      );
    }

    // Building-block footprints inside grid cells
    final blockPaint = Paint()..color = blockColor.withAlpha(185);
    final blockBorderPaint = Paint()
      ..color = hairlineColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;
    const blocks = [
      Rect.fromLTWH(-82, -82, 32, 32),
      Rect.fromLTWH(6, -82, 32, 32),
      Rect.fromLTWH(-38, -38, 32, 32),
      Rect.fromLTWH(50, -38, 32, 32),
      Rect.fromLTWH(-82, 6, 32, 32),
      Rect.fromLTWH(6, 50, 32, 32),
      Rect.fromLTWH(-38, 50, 32, 32),
    ];
    for (final rect in blocks) {
      final rr = RRect.fromRectAndRadius(rect, const Radius.circular(3));
      canvas.drawRRect(rr, blockPaint);
      canvas.drawRRect(rr, blockBorderPaint);
    }

    // True North indicator arrow
    canvas.drawLine(
      const Offset(0, 0),
      Offset(0, -radius + 22),
      Paint()
        ..color = secondaryInkColor.withAlpha(150)
        ..strokeWidth = 1.2,
    );
    final tpN = TextPainter(
      text: TextSpan(
        text: 'TRUE N',
        style: TextStyle(
          color: secondaryInkColor,
          fontSize: 9.5,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.8,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tpN.paint(canvas, Offset(-tpN.width / 2, -radius + 6));

    // Qibla Bearing Vector Ray
    canvas.rotate(qiblaBearingDeg * math.pi / 180.0);
    canvas.drawLine(
      Offset.zero,
      Offset(0, -radius - 10),
      Paint()
        ..color = accentColor
        ..strokeWidth = 2.4
        ..strokeCap = StrokeCap.round,
    );

    final arrow = Path()
      ..moveTo(0, -radius + 6)
      ..lineTo(-7, -radius + 20)
      ..lineTo(7, -radius + 20)
      ..close();
    canvas.drawPath(arrow, Paint()..color = accentColor);

    canvas.restore();

    // Fixed "YOU FACE" marker at top edge of map frame
    final facingTp = TextPainter(
      text: TextSpan(
        text: 'FACING AXIS',
        style: TextStyle(
          color: inkColor,
          fontSize: 9.5,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.9,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(center.dx, 14),
          width: facingTp.width + 14,
          height: 18,
        ),
        const Radius.circular(4),
      ),
      Paint()..color = surfaceColor.withAlpha(230),
    );
    facingTp.paint(
      canvas,
      Offset(center.dx - facingTp.width / 2, 14 - facingTp.height / 2),
    );

    // Center user marker
    canvas.drawCircle(center, 5.5, Paint()..color = inkColor);
    canvas.drawCircle(
      center,
      11,
      Paint()
        ..color = accentColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );

    // Outer frame border
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(0.5, 0.5, size.width - 1, size.height - 1),
        const Radius.circular(AppRadii.lg),
      ),
      Paint()
        ..color = hairlineColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0,
    );
  }

  @override
  bool shouldRepaint(covariant _StreetVectorMapPainter oldDelegate) {
    return oldDelegate.streetAxisDeg != streetAxisDeg ||
        oldDelegate.qiblaBearingDeg != qiblaBearingDeg ||
        oldDelegate.accentColor != accentColor;
  }
}
