import 'package:anotador/design_system/design_system.dart';
import 'package:anotador/l10n/app_localizations.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

class BoardPage extends StatelessWidget {
  const BoardPage({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final canPop = Navigator.of(context).canPop();
    final bottomClearance = MediaQuery.paddingOf(context).bottom + AppSpacing.lg;

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            pinned: true,
            automaticallyImplyLeading: false,
            leading: canPop
                ? IconButton(
                    icon: const Icon(LucideIcons.arrowLeft),
                    tooltip: l10n?.back ??
                        MaterialLocalizations.of(context).backButtonTooltip,
                    onPressed: () => Navigator.of(context).pop(),
                  )
                : null,
            title: Text(l10n?.stats ?? 'Stats'),
          ),
          SliverPadding(
            padding: EdgeInsets.fromLTRB(
              AppSpacing.md,
              AppSpacing.xs,
              AppSpacing.md,
              bottomClearance,
            ),
            sliver: SliverList(
              delegate: SliverChildListDelegate(
                [
                  _BoardChartCard(
                    title: l10n?.history ?? 'History',
                    legend: [
                      _LegendItem(
                        label: l10n?.us ?? 'Us',
                        color: Theme.of(context).colorScheme.primary,
                      ),
                      _LegendItem(
                        label: l10n?.them ?? 'Them',
                        color: Theme.of(context).colorScheme.tertiary,
                      ),
                    ],
                    chart: const _TrendLineChart(),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  _BoardChartCard(
                    title: l10n?.games ?? 'Games',
                    legend: [
                      _LegendItem(
                        label: l10n?.us ?? 'Us',
                        color: Theme.of(context).colorScheme.primary,
                      ),
                      _LegendItem(
                        label: l10n?.them ?? 'Them',
                        color: Theme.of(context).colorScheme.tertiary,
                      ),
                    ],
                    chart: const _ActivityBarChart(),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _BoardChartCard extends StatelessWidget {
  const _BoardChartCard({
    required this.title,
    required this.legend,
    required this.chart,
  });

  final String title;
  final List<_LegendItem> legend;
  final Widget chart;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final isDark = scheme.brightness == Brightness.dark;

    return Container(
      padding: AppSpacing.cardPadding,
      decoration: BoxDecoration(
        color: isDark ? scheme.surfaceContainerLow : scheme.surfaceContainerLowest,
        borderRadius: AppRadius.card,
        border: Border.all(
          color: scheme.outlineVariant.withValues(alpha: isDark ? 0.45 : 0.65),
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.xs,
            children: [
              Text(title, style: textTheme.titleMedium),
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.xxs,
                children: legend,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          AspectRatio(
            aspectRatio: 1.65,
            child: chart,
          ),
        ],
      ),
    );
  }
}

class _LegendItem extends StatelessWidget {
  const _LegendItem({
    required this.label,
    required this.color,
  });

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: textTheme.labelSmall?.copyWith(
            color: scheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}

class _TrendLineChart extends StatelessWidget {
  const _TrendLineChart();

  static const _months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun'];

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final scaledFont = MediaQuery.textScalerOf(context).scale(11);
    final bottomReserved = (scaledFont + 16).clamp(28.0, 48.0);
    final leftReserved = (scaledFont * 2.1 + 8).clamp(30.0, 56.0);
    final axisStyle = textTheme.labelSmall?.copyWith(
      color: scheme.onSurfaceVariant,
    ).tabular;

    return LineChart(
      LineChartData(
        minX: 0,
        maxX: 5,
        minY: 0,
        maxY: 20,
        gridData: FlGridData(
          show: true,
          drawVerticalLine: false,
          horizontalInterval: 5,
          getDrawingHorizontalLine: (_) => FlLine(
            color: scheme.outlineVariant.withValues(alpha: 0.45),
            strokeWidth: 1,
            dashArray: const [4, 4],
          ),
        ),
        borderData: FlBorderData(show: false),
        titlesData: FlTitlesData(
          topTitles: const AxisTitles(
            sideTitles: SideTitles(showTitles: false),
          ),
          rightTitles: const AxisTitles(
            sideTitles: SideTitles(showTitles: false),
          ),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: leftReserved,
              interval: 5,
              getTitlesWidget: (value, meta) => SideTitleWidget(
                meta: meta,
                child: Text('${value.toInt()}', style: axisStyle),
              ),
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: bottomReserved,
              interval: 1,
              getTitlesWidget: (value, meta) {
                final idx = value.toInt();
                if (idx < 0 || idx >= _months.length) {
                  return const SizedBox.shrink();
                }
                return SideTitleWidget(
                  meta: meta,
                  child: Text(_months[idx], style: axisStyle),
                );
              },
            ),
          ),
        ),
        lineTouchData: LineTouchData(
          touchTooltipData: LineTouchTooltipData(
            getTooltipColor: (_) => scheme.inverseSurface,
            tooltipBorderRadius: BorderRadius.circular(AppRadius.sm),
            getTooltipItems: (spots) => spots
                .map(
                  (spot) => LineTooltipItem(
                    '${spot.y.toInt()}',
                    textTheme.labelMedium?.copyWith(
                          color: scheme.onInverseSurface,
                        ).tabular ??
                        TextStyle(color: scheme.onInverseSurface),
                  ),
                )
                .toList(growable: false),
          ),
        ),
        lineBarsData: [
          LineChartBarData(
            spots: const [
              FlSpot(0, 8),
              FlSpot(1, 12),
              FlSpot(2, 10),
              FlSpot(3, 15),
              FlSpot(4, 14),
              FlSpot(5, 18),
            ],
            isCurved: true,
            curveSmoothness: 0.35,
            color: scheme.primary,
            barWidth: 3,
            isStrokeCapRound: true,
            dotData: FlDotData(
              show: true,
              getDotPainter: (_, _, _, _) => FlDotCirclePainter(
                radius: 3.5,
                color: scheme.primary,
                strokeWidth: 2,
                strokeColor: scheme.surface,
              ),
            ),
            belowBarData: BarAreaData(
              show: true,
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  scheme.primary.withValues(alpha: 0.22),
                  scheme.primary.withValues(alpha: 0.0),
                ],
              ),
            ),
          ),
          LineChartBarData(
            spots: const [
              FlSpot(0, 6),
              FlSpot(1, 8),
              FlSpot(2, 11),
              FlSpot(3, 9),
              FlSpot(4, 12),
              FlSpot(5, 11),
            ],
            isCurved: true,
            curveSmoothness: 0.35,
            color: scheme.tertiary,
            barWidth: 2.5,
            isStrokeCapRound: true,
            dotData: const FlDotData(show: false),
            belowBarData: BarAreaData(show: false),
          ),
        ],
      ),
    );
  }
}

class _ActivityBarChart extends StatelessWidget {
  const _ActivityBarChart();

  static const _labels = ['G1', 'G2', 'G3', 'G4', 'G5'];
  static const _primaryValues = [12.0, 16.0, 9.0, 14.0, 18.0];
  static const _tertiaryValues = [7.0, 10.0, 11.0, 8.0, 9.0];

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final scaledFont = MediaQuery.textScalerOf(context).scale(11);
    final bottomReserved = (scaledFont + 16).clamp(28.0, 48.0);
    final leftReserved = (scaledFont * 2.1 + 8).clamp(30.0, 56.0);
    final axisStyle = textTheme.labelSmall?.copyWith(
      color: scheme.onSurfaceVariant,
    ).tabular;

    return BarChart(
      BarChartData(
        maxY: 20,
        alignment: BarChartAlignment.spaceAround,
        gridData: FlGridData(
          show: true,
          drawVerticalLine: false,
          horizontalInterval: 5,
          getDrawingHorizontalLine: (_) => FlLine(
            color: scheme.outlineVariant.withValues(alpha: 0.45),
            strokeWidth: 1,
            dashArray: const [4, 4],
          ),
        ),
        borderData: FlBorderData(show: false),
        titlesData: FlTitlesData(
          topTitles: const AxisTitles(
            sideTitles: SideTitles(showTitles: false),
          ),
          rightTitles: const AxisTitles(
            sideTitles: SideTitles(showTitles: false),
          ),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: leftReserved,
              interval: 5,
              getTitlesWidget: (value, meta) => SideTitleWidget(
                meta: meta,
                child: Text('${value.toInt()}', style: axisStyle),
              ),
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: bottomReserved,
              getTitlesWidget: (value, meta) {
                final idx = value.toInt();
                if (idx < 0 || idx >= _labels.length) {
                  return const SizedBox.shrink();
                }
                return SideTitleWidget(
                  meta: meta,
                  child: Text(_labels[idx], style: axisStyle),
                );
              },
            ),
          ),
        ),
        barTouchData: BarTouchData(
          touchTooltipData: BarTouchTooltipData(
            getTooltipColor: (_) => scheme.inverseSurface,
            tooltipBorderRadius: BorderRadius.circular(AppRadius.sm),
            getTooltipItem: (_, _, rod, _) => BarTooltipItem(
              '${rod.toY.toInt()}',
              textTheme.labelMedium?.copyWith(
                    color: scheme.onInverseSurface,
                  ).tabular ??
                  TextStyle(color: scheme.onInverseSurface),
            ),
          ),
        ),
        barGroups: List.generate(
          _labels.length,
          (index) => BarChartGroupData(
            x: index,
            barsSpace: 4,
            barRods: [
              BarChartRodData(
                toY: _primaryValues[index],
                width: 12,
                color: scheme.primary,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(6),
                ),
                backDrawRodData: BackgroundBarChartRodData(
                  show: true,
                  toY: 20,
                  color: scheme.surfaceContainerHighest.withValues(alpha: 0.45),
                ),
              ),
              BarChartRodData(
                toY: _tertiaryValues[index],
                width: 12,
                color: scheme.tertiary,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(6),
                ),
                backDrawRodData: BackgroundBarChartRodData(
                  show: true,
                  toY: 20,
                  color: scheme.surfaceContainerHighest.withValues(alpha: 0.45),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
