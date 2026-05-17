import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
import '../../controllers/data_dashboard_controller.dart';
import '../../controllers/auth_controller.dart';
import '../../models/form_models.dart';
import 'dart:math';

class DataDashboardPage extends StatelessWidget {
  const DataDashboardPage({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    // Inject the controller
    final controller = Get.put(DataDashboardController());

    return Scaffold(
      backgroundColor: const Color(0xFFF1F5F9),
      appBar: AppBar(
        title: const Text('Analytics Dashboard', style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: Colors.white,
        foregroundColor: Colors.blue.shade900,
        elevation: 1,
      ),
      body: Obx(() {
        if (controller.isLoading.value && controller.availableForms.isEmpty) {
          return const Center(child: CircularProgressIndicator());
        }

        if (controller.availableForms.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.bar_chart, size: 80, color: Colors.grey.shade300),
                const SizedBox(height: 16),
                Text('No data available', style: TextStyle(color: Colors.grey.shade500, fontSize: 18)),
              ],
            ),
          );
        }

        final selectedForm = controller.selectedForm.value;
        final AuthController authController = Get.find<AuthController>();
        final bool isAdmin = authController.currentUser.value?.isAdmin ?? false;

        return CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.all(24.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Text('Select Form to Analyze', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14, color: Colors.grey)),
                        const Spacer(),
                        if (isAdmin)
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(color: Colors.blue.shade900, borderRadius: BorderRadius.circular(4)),
                            child: const Text('ADMIN: CUMULATIVE DATA', style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold)),
                          ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.grey.shade300),
                      ),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<FormModel>(
                          isExpanded: true,
                          value: null, // Keep value null to avoid Flutter's Dropdown assertion error
                          hint: Text(selectedForm?.title ?? 'Select Form', style: const TextStyle(fontWeight: FontWeight.w600, color: Colors.black87)),
                          items: controller.availableForms
                              .where((form) => form.id != selectedForm?.id) // Exclude the already selected form!
                              .map((form) {
                            return DropdownMenuItem(
                              value: form,
                              child: Text(form.title, style: const TextStyle(fontWeight: FontWeight.w600)),
                            );
                          }).toList(),
                          onChanged: (form) {
                            if (form != null) controller.selectForm(form);
                          },
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
                    
                    if (selectedForm != null) ...[
                      // Summary Cards
                      Row(
                        children: [
                          Expanded(child: _buildSummaryCard('Total Submissions', controller.formSubmissions.length.toString(), Icons.assignment)),
                          const SizedBox(width: 16),
                          Expanded(child: _buildSummaryCard('Questions', selectedForm.sections.fold(0, (sum, sec) => sum + sec.questions.length).toString(), Icons.question_answer)),
                        ],
                      ),
                      const SizedBox(height: 32),
                      
                      if (controller.isLoading.value) 
                        const Center(child: CircularProgressIndicator())
                      else if (controller.formSubmissions.isEmpty)
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(32),
                          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
                          child: const Column(
                            children: [
                              Icon(Icons.inbox, size: 48, color: Colors.grey),
                              SizedBox(height: 16),
                              Text('No submissions yet for this form', style: TextStyle(color: Colors.grey, fontSize: 16)),
                            ],
                          ),
                        )
                      else ...[
                        const Text('Question Breakdown', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                        const SizedBox(height: 16),
                        ..._buildChartsList(selectedForm, controller),

                        const SizedBox(height: 32),
                        const Text('Individual Submissions', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                        const SizedBox(height: 16),
                        _buildSubmissionsTable(controller),
                      ]
                    ]
                  ],
                ),
              ),
            ),
          ],
        );
      }),
    );
  }

  Widget _buildSubmissionsTable(DataDashboardController controller) {
    if (controller.formSubmissions.isEmpty) {
      return const Center(child: Text('No submissions found.'));
    }

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 12, offset: const Offset(0, 4))],
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: DataTable(
          headingRowColor: WidgetStateProperty.all(Colors.blue.shade50),
          columns: const [
            DataColumn(label: Text('Date', style: TextStyle(fontWeight: FontWeight.bold))),
            DataColumn(label: Text('User ID', style: TextStyle(fontWeight: FontWeight.bold))),
            DataColumn(label: Text('Answers Preview', style: TextStyle(fontWeight: FontWeight.bold))),
          ],
          rows: controller.formSubmissions.map((sub) {
            final dateStr = DateFormat('yyyy-MM-dd HH:mm').format(sub.createdAt);
            final answersStr = sub.answers.entries.take(3).map((e) => '${e.key}: ${e.value}').join(', ');
            
            return DataRow(cells: [
              DataCell(Text(dateStr)),
              DataCell(Text(sub.userId.substring(0, min(sub.userId.length, 8)) + '...')),
              DataCell(Text(answersStr, overflow: TextOverflow.ellipsis)),
            ]);
          }).toList(),
        ),
      ),
    );
  }

  Widget _buildSummaryCard(String title, String value, IconData icon) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 10, offset: const Offset(0, 4))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(color: Colors.blue.shade50, borderRadius: BorderRadius.circular(8)),
                child: Icon(icon, color: Colors.blue.shade700, size: 20),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(value, style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold)),
          const SizedBox(height: 4),
          Text(title, style: TextStyle(fontSize: 14, color: Colors.grey.shade600, fontWeight: FontWeight.w500)),
        ],
      ),
    );
  }

  List<Widget> _buildChartsList(FormModel form, DataDashboardController controller) {
    List<Widget> charts = [];
    final Random random = Random();

    for (var section in form.sections) {
      for (var question in section.questions) {
        final data = controller.getChartDataForQuestion(question.id, question.type);
        if (data.isEmpty) continue;

        final chartType = controller.getChartType(question.id, question.type);
        Widget chartWidget;

        if (chartType == 'pie') {
          chartWidget = _buildPieChart(data, random);
        } else {
          chartWidget = _buildBarChart(data);
        }

        charts.add(
          Container(
            margin: const EdgeInsets.only(bottom: 24),
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 12, offset: const Offset(0, 4))],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(child: Text(question.title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold))),
                    IconButton(
                      icon: Icon(chartType == 'pie' ? Icons.bar_chart : Icons.pie_chart_outline, size: 20, color: Colors.blue),
                      tooltip: 'Switch to ${chartType == 'pie' ? 'Bar' : 'Pie'} Chart',
                      onPressed: () => controller.toggleChartType(question.id),
                    )
                  ],
                ),
                const SizedBox(height: 24),
                SizedBox(height: 250, child: chartWidget),
              ],
            ),
          )
        );
      }
    }

    if (charts.isEmpty) {
      charts.add(const Center(child: Text('No chartable data found.')));
    }

    return charts;
  }

  Widget _buildPieChart(List<ChartData> data, Random random) {
    return Row(
      children: [
        Expanded(
          flex: 2,
          child: PieChart(
            PieChartData(
              sectionsSpace: 2,
              centerSpaceRadius: 40,
              sections: data.map((e) {
                final color = Colors.primaries[data.indexOf(e) % Colors.primaries.length];
                return PieChartSectionData(
                  color: color,
                  value: e.value,
                  title: '${e.value.toInt()}',
                  radius: 50,
                  titleStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.white),
                );
              }).toList(),
            ),
          ),
        ),
        Expanded(
          flex: 1,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: data.map((e) {
              final color = Colors.primaries[data.indexOf(e) % Colors.primaries.length];
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 4.0),
                child: Row(
                  children: [
                    Container(width: 12, height: 12, color: color),
                    const SizedBox(width: 8),
                    Expanded(child: Text(e.label, style: const TextStyle(fontSize: 12), overflow: TextOverflow.ellipsis)),
                  ],
                ),
              );
            }).toList(),
          ),
        )
      ],
    );
  }

  Widget _buildBarChart(List<ChartData> data) {
    double maxY = 0;
    for (var d in data) {
      if (d.value > maxY) maxY = d.value;
    }

    return BarChart(
      BarChartData(
        alignment: BarChartAlignment.spaceAround,
        maxY: maxY + 1,
        barTouchData: BarTouchData(enabled: false),
        titlesData: FlTitlesData(
          show: true,
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              getTitlesWidget: (value, meta) {
                if (value.toInt() >= 0 && value.toInt() < data.length) {
                  String label = data[value.toInt()].label;
                  if (label.length > 8) label = '${label.substring(0, 8)}..';
                  return Padding(
                    padding: const EdgeInsets.only(top: 8.0),
                    child: Text(label, style: const TextStyle(fontSize: 10)),
                  );
                }
                return const SizedBox.shrink();
              },
            ),
          ),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 28,
              getTitlesWidget: (value, meta) => Text(value.toInt().toString(), style: const TextStyle(fontSize: 10)),
            ),
          ),
          topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
          rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
        ),
        gridData: FlGridData(
          show: true,
          drawVerticalLine: false,
          horizontalInterval: 1,
          getDrawingHorizontalLine: (value) => FlLine(color: Colors.grey.shade200, strokeWidth: 1),
        ),
        borderData: FlBorderData(show: false),
        barGroups: data.asMap().entries.map((e) {
          return BarChartGroupData(
            x: e.key,
            barRods: [
              BarChartRodData(
                toY: e.value.value,
                color: Colors.blue.shade400,
                width: 16,
                borderRadius: const BorderRadius.only(topLeft: Radius.circular(4), topRight: Radius.circular(4)),
              )
            ],
          );
        }).toList(),
      ),
    );
  }
}
