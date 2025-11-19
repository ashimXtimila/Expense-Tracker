import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import '../services/expense_service.dart';
import '../services/income_service.dart';
import '../models/expense.dart';
import '../models/income.dart';

class StatisticsScreen extends StatefulWidget {
  const StatisticsScreen({Key? key}) : super(key: key);

  @override
  State<StatisticsScreen> createState() => _StatisticsScreenState();
}

class _StatisticsScreenState extends State<StatisticsScreen> {
  final _expenseService = ExpenseService();
  final _incomeService = IncomeService();

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final isSmallDevice = size.width < 375;

    return SingleChildScrollView(
      padding: EdgeInsets.all(isSmallDevice ? 12 : 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildExpensesByCategoryChart(size, isSmallDevice),
          SizedBox(height: isSmallDevice ? 20 : 24),
          _buildIncomeVsExpensesChart(size, isSmallDevice),
          SizedBox(height: isSmallDevice ? 20 : 24),
          _buildMonthlyTrendChart(size, isSmallDevice),
          SizedBox(height: isSmallDevice ? 20 : 24),
          _buildCategoryBreakdown(isSmallDevice),
        ],
      ),
    );
  }

  Widget _buildExpensesByCategoryChart(Size size, bool isSmall) {
    final chartHeight = isSmall ? 180.0 : size.height * 0.25;

    return FutureBuilder<Map<String, double>>(
      future: _expenseService.getCategoryTotals(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return SizedBox(
            height: chartHeight,
            child: const Center(child: CircularProgressIndicator()),
          );
        }

        if (snapshot.hasError || !snapshot.hasData || snapshot.data!.isEmpty) {
          return const SizedBox.shrink();
        }

        final categoryTotals = snapshot.data!;
        final total = categoryTotals.values.fold(0.0, (a, b) => a + b);

        return Card(
          elevation: 2,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          child: Padding(
            padding: EdgeInsets.all(isSmall ? 12 : 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Expenses by Category',
                  style: TextStyle(
                    fontSize: isSmall ? 16 : 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                SizedBox(height: isSmall ? 16 : 20),
                SizedBox(
                  height: chartHeight,
                  child: Row(
                    children: [
                      Expanded(
                        flex: 3,
                        child: PieChart(
                          PieChartData(
                            sections: _generatePieSections(
                                categoryTotals, total, isSmall),
                            sectionsSpace: 2,
                            centerSpaceRadius: isSmall ? 35 : 45,
                            pieTouchData: PieTouchData(
                              touchCallback:
                                  (FlTouchEvent event, pieTouchResponse) {},
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        flex: 2,
                        child: _buildCompactLegend(categoryTotals, isSmall),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  List<PieChartSectionData> _generatePieSections(
      Map<String, double> data, double total, bool isSmall) {
    final colors = [
      const Color(0xFF2196F3),
      const Color(0xFFE91E63),
      const Color(0xFF4CAF50),
      const Color(0xFFFF9800),
      const Color(0xFF9C27B0),
      const Color(0xFF00BCD4),
      const Color(0xFFFF5722),
    ];

    int index = 0;
    return data.entries.map((entry) {
      final percentage = (entry.value / total * 100);
      final color = colors[index % colors.length];
      index++;

      return PieChartSectionData(
        color: color,
        value: entry.value,
        title: '${percentage.toStringAsFixed(0)}%',
        radius: isSmall ? 50 : 60,
        titleStyle: TextStyle(
          fontSize: isSmall ? 11 : 13,
          fontWeight: FontWeight.bold,
          color: Colors.white,
        ),
      );
    }).toList();
  }

  Widget _buildCompactLegend(Map<String, double> categoryTotals, bool isSmall) {
    final colors = [
      const Color(0xFF2196F3),
      const Color(0xFFE91E63),
      const Color(0xFF4CAF50),
      const Color(0xFFFF9800),
      const Color(0xFF9C27B0),
      const Color(0xFF00BCD4),
      const Color(0xFFFF5722),
    ];

    int index = 0;
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: categoryTotals.entries.map((entry) {
          final color = colors[index % colors.length];
          index++;
          return Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: isSmall ? 10 : 12,
                  height: isSmall ? 10 : 12,
                  decoration: BoxDecoration(
                    color: color,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    entry.key,
                    style: TextStyle(fontSize: isSmall ? 11 : 12),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildIncomeVsExpensesChart(Size size, bool isSmall) {
    final chartHeight = isSmall ? 160.0 : size.height * 0.22;

    return FutureBuilder<List<dynamic>>(
      future: Future.wait([
        _incomeService.getTotalIncome(),
        _expenseService.getExpenses(),
      ]),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return SizedBox(
            height: chartHeight,
            child: const Center(child: CircularProgressIndicator()),
          );
        }

        if (snapshot.hasError || !snapshot.hasData) {
          return const SizedBox.shrink();
        }

        final totalIncome = snapshot.data![0] as double;
        final expenses = snapshot.data![1] as List<Expense>;
        final totalExpenses = expenses.fold(0.0, (sum, e) => sum + e.amount);

        return Card(
          elevation: 2,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          child: Padding(
            padding: EdgeInsets.all(isSmall ? 12 : 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Income vs Expenses',
                  style: TextStyle(
                    fontSize: isSmall ? 16 : 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                SizedBox(height: isSmall ? 16 : 20),
                SizedBox(
                  height: chartHeight,
                  child: BarChart(
                    BarChartData(
                      alignment: BarChartAlignment.spaceAround,
                      maxY: (totalIncome > totalExpenses
                              ? totalIncome
                              : totalExpenses) *
                          1.15,
                      barTouchData: BarTouchData(
                        enabled: true,
                        touchTooltipData: BarTouchTooltipData(
                          getTooltipItem: (group, groupIndex, rod, rodIndex) {
                            return BarTooltipItem(
                              'Rs ${rod.toY.toStringAsFixed(0)}',
                              const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                              ),
                            );
                          },
                        ),
                      ),
                      titlesData: FlTitlesData(
                        show: true,
                        bottomTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            getTitlesWidget: (value, meta) {
                              final style = TextStyle(
                                fontSize: isSmall ? 10 : 12,
                                fontWeight: FontWeight.w500,
                              );
                              switch (value.toInt()) {
                                case 0:
                                  return Text('Income', style: style);
                                case 1:
                                  return Text('Expenses', style: style);
                                default:
                                  return const Text('');
                              }
                            },
                          ),
                        ),
                        leftTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            reservedSize: isSmall ? 45 : 50,
                            getTitlesWidget: (value, meta) {
                              if (value == 0) return const Text('');
                              return Text(
                                value >= 1000
                                    ? '${(value / 1000).toStringAsFixed(0)}k'
                                    : value.toStringAsFixed(0),
                                style: TextStyle(fontSize: isSmall ? 9 : 10),
                              );
                            },
                          ),
                        ),
                        topTitles: const AxisTitles(
                          sideTitles: SideTitles(showTitles: false),
                        ),
                        rightTitles: const AxisTitles(
                          sideTitles: SideTitles(showTitles: false),
                        ),
                      ),
                      gridData: FlGridData(
                        show: true,
                        drawVerticalLine: false,
                        horizontalInterval: totalIncome > 10000 ? 5000 : 1000,
                        getDrawingHorizontalLine: (value) {
                          return FlLine(
                            color: Colors.grey.shade300,
                            strokeWidth: 1,
                          );
                        },
                      ),
                      borderData: FlBorderData(show: false),
                      barGroups: [
                        BarChartGroupData(
                          x: 0,
                          barRods: [
                            BarChartRodData(
                              toY: totalIncome,
                              gradient: const LinearGradient(
                                colors: [Color(0xFF4CAF50), Color(0xFF81C784)],
                                begin: Alignment.bottomCenter,
                                end: Alignment.topCenter,
                              ),
                              width: isSmall ? 30 : 40,
                              borderRadius: const BorderRadius.vertical(
                                top: Radius.circular(6),
                              ),
                            ),
                          ],
                        ),
                        BarChartGroupData(
                          x: 1,
                          barRods: [
                            BarChartRodData(
                              toY: totalExpenses,
                              gradient: const LinearGradient(
                                colors: [Color(0xFFE91E63), Color(0xFFF48FB1)],
                                begin: Alignment.bottomCenter,
                                end: Alignment.topCenter,
                              ),
                              width: isSmall ? 30 : 40,
                              borderRadius: const BorderRadius.vertical(
                                top: Radius.circular(6),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                SizedBox(height: isSmall ? 12 : 16),
                LayoutBuilder(
                  builder: (context, constraints) {
                    return Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        SizedBox(
                          width: (constraints.maxWidth - 32) / 3,
                          child: _buildStatBox('Income', totalIncome,
                              const Color(0xFF4CAF50), isSmall),
                        ),
                        SizedBox(
                          width: (constraints.maxWidth - 32) / 3,
                          child: _buildStatBox('Expenses', totalExpenses,
                              const Color(0xFFE91E63), isSmall),
                        ),
                        SizedBox(
                          width: (constraints.maxWidth - 32) / 3,
                          child: _buildStatBox(
                            'Balance',
                            totalIncome - totalExpenses,
                            totalIncome - totalExpenses >= 0
                                ? const Color(0xFF2196F3)
                                : const Color(0xFFFF9800),
                            isSmall,
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildMonthlyTrendChart(Size size, bool isSmall) {
    final chartHeight = isSmall ? 160.0 : size.height * 0.22;

    return FutureBuilder<List<dynamic>>(
      future: Future.wait([
        _expenseService.getExpenses(),
        _incomeService.getIncomes(),
      ]),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return SizedBox(
            height: chartHeight,
            child: const Center(child: CircularProgressIndicator()),
          );
        }

        if (snapshot.hasError || !snapshot.hasData) {
          return const SizedBox.shrink();
        }

        final expenses = snapshot.data![0] as List<Expense>;
        final incomes = snapshot.data![1] as List<Income>;

        final Map<String, double> monthlyExpenses = {};
        final Map<String, double> monthlyIncome = {};

        for (var expense in expenses) {
          final month = '${expense.date.month}/${expense.date.year}';
          monthlyExpenses[month] =
              (monthlyExpenses[month] ?? 0) + expense.amount;
        }

        for (var income in incomes) {
          final month = '${income.date.month}/${income.date.year}';
          monthlyIncome[month] = (monthlyIncome[month] ?? 0) + income.amount;
        }

        if (monthlyExpenses.isEmpty && monthlyIncome.isEmpty) {
          return const SizedBox.shrink();
        }

        final allMonths =
            {...monthlyExpenses.keys, ...monthlyIncome.keys}.toList()..sort();

        return Card(
          elevation: 2,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          child: Padding(
            padding: EdgeInsets.all(isSmall ? 12 : 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Monthly Trend',
                  style: TextStyle(
                    fontSize: isSmall ? 16 : 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                SizedBox(height: isSmall ? 16 : 20),
                SizedBox(
                  height: chartHeight,
                  child: LineChart(
                    LineChartData(
                      gridData: FlGridData(
                        show: true,
                        drawVerticalLine: false,
                        getDrawingHorizontalLine: (value) {
                          return FlLine(
                            color: Colors.grey.shade300,
                            strokeWidth: 1,
                          );
                        },
                      ),
                      titlesData: FlTitlesData(
                        bottomTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            reservedSize: 25,
                            interval: allMonths.length > 4 ? 2 : 1,
                            getTitlesWidget: (value, meta) {
                              final index = value.toInt();
                              if (index >= 0 && index < allMonths.length) {
                                return Padding(
                                  padding: const EdgeInsets.only(top: 8),
                                  child: Text(
                                    allMonths[index],
                                    style: TextStyle(fontSize: isSmall ? 8 : 9),
                                  ),
                                );
                              }
                              return const Text('');
                            },
                          ),
                        ),
                        leftTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            reservedSize: isSmall ? 45 : 50,
                            getTitlesWidget: (value, meta) {
                              if (value == 0) return const Text('');
                              return Text(
                                value >= 1000
                                    ? '${(value / 1000).toStringAsFixed(0)}k'
                                    : value.toStringAsFixed(0),
                                style: TextStyle(fontSize: isSmall ? 9 : 10),
                              );
                            },
                          ),
                        ),
                        topTitles: const AxisTitles(
                          sideTitles: SideTitles(showTitles: false),
                        ),
                        rightTitles: const AxisTitles(
                          sideTitles: SideTitles(showTitles: false),
                        ),
                      ),
                      borderData: FlBorderData(
                        show: true,
                        border: Border.all(color: Colors.grey.shade300),
                      ),
                      lineBarsData: [
                        LineChartBarData(
                          spots: allMonths.asMap().entries.map((entry) {
                            final month = entry.value;
                            final amount = monthlyIncome[month] ?? 0;
                            return FlSpot(entry.key.toDouble(), amount);
                          }).toList(),
                          isCurved: true,
                          gradient: const LinearGradient(
                            colors: [Color(0xFF4CAF50), Color(0xFF81C784)],
                          ),
                          barWidth: isSmall ? 2.5 : 3,
                          dotData: FlDotData(
                            show: true,
                            getDotPainter: (spot, percent, barData, index) {
                              return FlDotCirclePainter(
                                radius: isSmall ? 3 : 4,
                                color: const Color(0xFF4CAF50),
                                strokeWidth: 2,
                                strokeColor: Colors.white,
                              );
                            },
                          ),
                          belowBarData: BarAreaData(
                            show: true,
                            gradient: LinearGradient(
                              colors: [
                                const Color(0xFF4CAF50).withOpacity(0.2),
                                const Color(0xFF4CAF50).withOpacity(0.05),
                              ],
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                            ),
                          ),
                        ),
                        LineChartBarData(
                          spots: allMonths.asMap().entries.map((entry) {
                            final month = entry.value;
                            final amount = monthlyExpenses[month] ?? 0;
                            return FlSpot(entry.key.toDouble(), amount);
                          }).toList(),
                          isCurved: true,
                          gradient: const LinearGradient(
                            colors: [Color(0xFFE91E63), Color(0xFFF48FB1)],
                          ),
                          barWidth: isSmall ? 2.5 : 3,
                          dotData: FlDotData(
                            show: true,
                            getDotPainter: (spot, percent, barData, index) {
                              return FlDotCirclePainter(
                                radius: isSmall ? 3 : 4,
                                color: const Color(0xFFE91E63),
                                strokeWidth: 2,
                                strokeColor: Colors.white,
                              );
                            },
                          ),
                          belowBarData: BarAreaData(
                            show: true,
                            gradient: LinearGradient(
                              colors: [
                                const Color(0xFFE91E63).withOpacity(0.2),
                                const Color(0xFFE91E63).withOpacity(0.05),
                              ],
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                SizedBox(height: isSmall ? 12 : 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    _buildLegendItem(
                        'Income', const Color(0xFF4CAF50), isSmall),
                    SizedBox(width: isSmall ? 16 : 24),
                    _buildLegendItem(
                        'Expenses', const Color(0xFFE91E63), isSmall),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildCategoryBreakdown(bool isSmall) {
    return FutureBuilder<Map<String, double>>(
      future: _expenseService.getCategoryTotals(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        if (snapshot.hasError || !snapshot.hasData || snapshot.data!.isEmpty) {
          return const SizedBox.shrink();
        }

        final categoryTotals = snapshot.data!;
        final total = categoryTotals.values.fold(0.0, (a, b) => a + b);
        final sortedEntries = categoryTotals.entries.toList()
          ..sort((a, b) => b.value.compareTo(a.value));

        return Card(
          elevation: 2,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          child: Padding(
            padding: EdgeInsets.all(isSmall ? 12 : 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Category Breakdown',
                  style: TextStyle(
                    fontSize: isSmall ? 16 : 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                SizedBox(height: isSmall ? 12 : 16),
                ...sortedEntries.map((entry) {
                  final percentage =
                      (entry.value / total * 100).toStringAsFixed(1);
                  return Padding(
                    padding: EdgeInsets.only(bottom: isSmall ? 10 : 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Flexible(
                              child: Text(
                                entry.key,
                                style: TextStyle(
                                  fontWeight: FontWeight.w500,
                                  fontSize: isSmall ? 13 : 14,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              'Rs ${entry.value.toStringAsFixed(0)} ($percentage%)',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: isSmall ? 12 : 13,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(4),
                          child: LinearProgressIndicator(
                            value: entry.value / total,
                            minHeight: isSmall ? 6 : 8,
                            backgroundColor: Colors.grey.shade200,
                            valueColor: const AlwaysStoppedAnimation<Color>(
                              Color(0xFF2196F3),
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                }).toList(),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildStatBox(String label, double value, Color color, bool isSmall) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          style: TextStyle(
            color: Colors.grey.shade600,
            fontSize: isSmall ? 10 : 11,
          ),
          textAlign: TextAlign.center,
          overflow: TextOverflow.ellipsis,
        ),
        const SizedBox(height: 4),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            'Rs ${value.toStringAsFixed(0)}',
            style: TextStyle(
              fontSize: isSmall ? 12 : 14,
              fontWeight: FontWeight.bold,
              color: color,
            ),
            textAlign: TextAlign.center,
          ),
        ),
      ],
    );
  }

  Widget _buildLegendItem(String label, Color color, bool isSmall) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: isSmall ? 16 : 20,
          height: isSmall ? 2 : 3,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        SizedBox(width: isSmall ? 6 : 8),
        Text(
          label,
          style: TextStyle(fontSize: isSmall ? 11 : 12),
        ),
      ],
    );
  }
}
