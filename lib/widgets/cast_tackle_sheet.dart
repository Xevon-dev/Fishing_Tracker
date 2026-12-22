import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../models/tackle_cast.dart';
import '../models/tackle_set.dart';

class CastTackleSheet extends StatefulWidget {
  final TackleSet tackleSet;
  final double latitude;
  final double longitude;
  final Future<void> Function(TackleCast) onCastConfirmed;

  const CastTackleSheet({
    super.key,
    required this.tackleSet,
    required this.latitude,
    required this.longitude,
    required this.onCastConfirmed,
  });

  @override
  State<CastTackleSheet> createState() => _CastTackleSheetState();
}

class _CastTackleSheetState extends State<CastTackleSheet> {
  int? _selectedHour;
  bool _isSaving = false;

  Future<void> _confirmCast() async {
    final hour = _selectedHour;
    if (hour == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Оберіть напрямок на циферблаті')),
      );
      return;
    }

    setState(() => _isSaving = true);
    try {
      await widget.onCastConfirmed(
        TackleCast(
          id: DateTime.now().toIso8601String(),
          tackleSetId: widget.tackleSet.id,
          directionHour: hour,
          latitude: widget.latitude,
          longitude: widget.longitude,
          castAt: DateTime.now(),
          parameterSnapshot: List.unmodifiable(widget.tackleSet.parameters),
        ),
      );
      if (mounted) Navigator.of(context).pop();
    } catch (exception) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Не вдалося зберегти закид: $exception')),
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
        children: [
          Text(
            'Закинути комплект',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 8),
          const Text('Оберіть напрямок закиду від вашої точки'),
          const SizedBox(height: 4),
          Center(
            child: ClockHourPicker(
              selectedHour: _selectedHour,
              onChanged: (hour) {
                setState(() {
                  _selectedHour = hour;
                });
              },
            ),
          ),
          if (_selectedHour != null)
            Center(
              child: Text(
                'Обраний напрямок: ${_selectedHour!} год.',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
          const SizedBox(height: 12),
          Text(
            widget.tackleSet.name,
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _isSaving ? null : _confirmCast,
              child: Text(_isSaving ? 'Збереження...' : 'Підтвердити закид'),
            ),
          ),
        ],
      ),
    );
  }
}

class ClockHourPicker extends StatelessWidget {
  final int? selectedHour;
  final ValueChanged<int> onChanged;

  const ClockHourPicker({
    super.key,
    required this.selectedHour,
    required this.onChanged,
  });

  static const hours = [1, 2, 3, 4, 5, 7, 8, 9, 10, 11, 12];

  int _hourFromOffset(Offset offset, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final dx = offset.dx - center.dx;
    final dy = offset.dy - center.dy;
    final tapAngle = math.atan2(dy, dx);

    var nearestHour = hours.first;
    var nearestDistance = double.infinity;

    for (final hour in hours) {
        final targetAngle = (hour % 12) * math.pi / 6 - math.pi / 2;
      final distance = (math.atan2(
        math.sin(tapAngle - targetAngle),
        math.cos(tapAngle - targetAngle),
      )).abs();

      if (distance < nearestDistance) {
        nearestDistance = distance;
        nearestHour = hour;
      }
    }

    return nearestHour;
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapUp: (details) {
        onChanged(
          _hourFromOffset(details.localPosition, const Size(280, 280)),
        );
      },
      child: CustomPaint(
        size: const Size(280, 280),
        painter: _ClockPainter(selectedHour),
      ),
    );
  }
}

class _ClockPainter extends CustomPainter {
  final int? selectedHour;

  const _ClockPainter(this.selectedHour);

  Offset _pointForHour(int hour, Offset center, double radius) {
    final angle = (hour % 12) * math.pi / 6 - math.pi / 2;
    return Offset(
      center.dx + math.cos(angle) * radius,
      center.dy + math.sin(angle) * radius,
    );
  }

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2 - 34;

    final circlePaint = Paint()
      ..color = Colors.blueGrey.withAlpha(90)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    canvas.drawCircle(center, radius, circlePaint);

    final directionPaint = Paint()
      ..color = Colors.blue.withAlpha(100)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3;
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      0,
      math.pi * 2,
      false,
      directionPaint,
    );

    for (final hour in ClockHourPicker.hours) {
      final point = _pointForHour(hour, center, radius);
      final isSelected = selectedHour == hour;
      final dotPaint = Paint()
        ..color = isSelected ? Colors.green : Colors.blue
        ..style = PaintingStyle.fill;
      canvas.drawCircle(point, isSelected ? 15 : 11, dotPaint);

      final textPainter = TextPainter(
        text: TextSpan(
          text: '$hour',
          style: const TextStyle(
            color: Colors.white,
            fontSize: 13,
            fontWeight: FontWeight.bold,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      textPainter.paint(
        canvas,
        point - Offset(textPainter.width / 2, textPainter.height / 2),
      );
    }

    final centerPaint = Paint()
      ..color = Colors.red
      ..style = PaintingStyle.fill;
    canvas.drawCircle(center, 6, centerPaint);
  }

  @override
  bool shouldRepaint(covariant _ClockPainter oldDelegate) {
    return oldDelegate.selectedHour != selectedHour;
  }
}
