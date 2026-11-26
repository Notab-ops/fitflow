import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../core/app_theme.dart';

/// Gráfico de área con la curva de intensidad de movimiento (RNF-03).
class ActivityChart extends StatelessWidget {
  const ActivityChart({super.key, required this.values});

  final List<double> values;

  @override
  Widget build(BuildContext context) {
    final spots = [
      for (var i = 0; i < values.length; i++) FlSpot(i.toDouble(), values[i]),
    ];

    return LineChart(
      LineChartData(
        minX: 0,
        maxX: 59,
        minY: 0,
        maxY: 1,
        gridData: FlGridData(show: false),
        titlesData: FlTitlesData(show: false),
        borderData: FlBorderData(show: false),
        lineTouchData: LineTouchData(enabled: false),
        lineBarsData: [
          LineChartBarData(
            spots: spots.isEmpty ? [FlSpot(0, 0)] : spots,
            isCurved: true,
            curveSmoothness: 0.25,
            color: AppColors.coral,
            barWidth: 3,
            dotData: FlDotData(show: false),
            belowBarData: BarAreaData(
              show: true,
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  AppColors.coral.withValues(alpha: 0.35),
                  AppColors.coral.withValues(alpha: 0),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
