import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
import '../../controllers/data_dashboard_controller.dart';
import '../../controllers/auth_controller.dart';
import '../../models/form_models.dart';
import 'dart:math';
import 'package:url_launcher/url_launcher.dart';

class DataDashboardPage extends StatelessWidget {
  const DataDashboardPage({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final controller = Get.put(DataDashboardController());
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text(
          'Analytics Dashboard',
          style: TextStyle(
            fontWeight: FontWeight.w800,
            fontSize: 22,
            letterSpacing: -0.5,
            color: isDark ? Colors.white : const Color(0xFF1E1B4B),
          ),
        ),
        backgroundColor: Theme.of(context).appBarTheme.backgroundColor,
        foregroundColor: Theme.of(context).appBarTheme.foregroundColor,
        elevation: 0,
        actions: [
          IconButton(
            icon: Icon(isDark ? Icons.light_mode_rounded : Icons.dark_mode_rounded),
            color: isDark ? Colors.yellow.shade400 : Colors.indigo.shade600,
            onPressed: () {
              Get.changeThemeMode(isDark ? ThemeMode.light : ThemeMode.dark);
            },
          ),
          const SizedBox(width: 12),
        ],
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
                Icon(Icons.bar_chart_rounded, size: 88, color: isDark ? const Color(0xFF475569) : Colors.grey.shade300),
                const SizedBox(height: 16),
                Text('No data available', style: TextStyle(color: isDark ? Colors.grey.shade400 : Colors.grey.shade500, fontSize: 18, fontWeight: FontWeight.bold)),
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
                padding: const EdgeInsets.all(32.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          'Select Form to Analyze',
                          style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14, color: isDark ? Colors.grey.shade400 : Colors.grey.shade600),
                        ),
                        const Spacer(),
                        if (isAdmin)
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                            decoration: BoxDecoration(
                              color: isDark ? Colors.indigoAccent : Colors.indigo.shade900,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: const Text('ADMIN: CUMULATIVE DATA', style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w800)),
                          ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      decoration: BoxDecoration(
                        color: isDark ? const Color(0xFF1E293B) : Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: isDark ? const Color(0xFF334155) : Colors.grey.shade200, width: 1.5),
                      ),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<FormModel>(
                          isExpanded: true,
                          value: null,
                          dropdownColor: isDark ? const Color(0xFF1E293B) : Colors.white,
                          hint: Text(selectedForm?.title ?? 'Select Form', style: TextStyle(fontWeight: FontWeight.w800, color: isDark ? Colors.white : Colors.black87)),
                          items: controller.availableForms
                              .where((form) => form.id != selectedForm?.id)
                              .map((form) {
                            return DropdownMenuItem(
                              value: form,
                              child: Text(form.title, style: TextStyle(fontWeight: FontWeight.bold, color: isDark ? Colors.white : Colors.black87)),
                            );
                          }).toList(),
                          onChanged: (form) {
                            if (form != null) controller.selectForm(form);
                          },
                        ),
                      ),
                    ),
                    const SizedBox(height: 32),
                    
                    if (selectedForm != null) ...[
                      Row(
                        children: [
                          Expanded(child: _buildSummaryCard(context, 'Total Submissions', controller.formSubmissions.length.toString(), Icons.assignment_turned_in_rounded)),
                          const SizedBox(width: 24),
                          Expanded(child: _buildSummaryCard(context, 'Questions', selectedForm.sections.fold(0, (sum, sec) => sum + sec.questions.length).toString(), Icons.question_answer_rounded)),
                        ],
                      ),
                      const SizedBox(height: 40),
                      
                      if (controller.isLoading.value) 
                        const Center(child: CircularProgressIndicator())
                      else if (controller.formSubmissions.isEmpty)
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(40),
                          decoration: BoxDecoration(
                            color: isDark ? const Color(0xFF1E293B) : Colors.white,
                            borderRadius: BorderRadius.circular(24),
                            border: Border.all(color: isDark ? const Color(0xFF334155) : Colors.grey.shade200, width: 1.5),
                          ),
                          child: Column(
                            children: [
                              Icon(Icons.inbox_outlined, size: 56, color: isDark ? Colors.grey.shade600 : Colors.grey),
                              const SizedBox(height: 16),
                              Text('No submissions yet for this form', style: TextStyle(color: isDark ? Colors.grey.shade400 : Colors.grey, fontSize: 16, fontWeight: FontWeight.bold)),
                            ],
                          ),
                        )
                      else ...[
                        Text(
                          'Question Breakdown',
                          style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: isDark ? Colors.white : const Color(0xFF1E1B4B), letterSpacing: -0.5),
                        ),
                        const SizedBox(height: 20),
                        ..._buildChartsList(context, selectedForm, controller),

                        const SizedBox(height: 40),
                        Text(
                          'Individual Submissions',
                          style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: isDark ? Colors.white : const Color(0xFF1E1B4B), letterSpacing: -0.5),
                        ),
                        const SizedBox(height: 20),
                        _buildSubmissionsTable(context, controller),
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

  Widget _buildSubmissionsTable(BuildContext context, DataDashboardController controller) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    if (controller.formSubmissions.isEmpty) {
      return const Center(child: Text('No submissions found.'));
    }

    final form = controller.selectedForm.value;
    if (form == null) return const SizedBox.shrink();

    // Extract all questions to create columns
    List<QuestionModel> allQuestions = [];
    for (var section in form.sections) {
      allQuestions.addAll(section.questions.where((q) => q.type != QuestionType.show));
    }

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E293B) : Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: isDark ? const Color(0xFF334155) : Colors.grey.shade200, width: 1.5),
        boxShadow: [
          BoxShadow(
            color: isDark ? Colors.black.withOpacity(0.15) : Colors.indigo.shade900.withOpacity(0.02),
            blurRadius: 16,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: DataTable(
          headingRowColor: MaterialStateProperty.all(isDark ? const Color(0xFF334155).withOpacity(0.5) : Colors.indigo.shade50.withOpacity(0.5)),
          horizontalMargin: 24,
          columnSpacing: 32,
          columns: [
            DataColumn(label: Text('Date', style: TextStyle(fontWeight: FontWeight.w800, color: isDark ? Colors.white : const Color(0xFF1E1B4B)))),
            DataColumn(label: Text('User ID', style: TextStyle(fontWeight: FontWeight.w800, color: isDark ? Colors.white : const Color(0xFF1E1B4B)))),
            ...allQuestions.map((q) => DataColumn(
              label: Text(
                q.title.isEmpty ? 'Question' : q.title,
                style: TextStyle(fontWeight: FontWeight.w800, color: isDark ? Colors.white : const Color(0xFF1E1B4B)),
              ),
            )),
          ],
          rows: controller.formSubmissions.map((sub) {
            final dateStr = DateFormat('yyyy-MM-dd HH:mm').format(sub.createdAt);
            
            List<DataCell> cells = [
              DataCell(Text(dateStr, style: TextStyle(color: isDark ? Colors.grey.shade300 : Colors.black87, fontWeight: FontWeight.w500))),
              DataCell(Text(sub.userId.length > 8 ? '${sub.userId.substring(0, 8)}...' : sub.userId, style: TextStyle(color: isDark ? Colors.grey.shade300 : Colors.black87, fontWeight: FontWeight.w500))),
            ];

            for (var question in allQuestions) {
              final answer = sub.answers[question.id];
              final ansStr = answer?.toString() ?? '-';
              
              Widget cellContent = Text(
                ansStr,
                overflow: TextOverflow.ellipsis,
                maxLines: 1,
                style: TextStyle(color: isDark ? Colors.grey.shade300 : Colors.black87, fontWeight: FontWeight.w500),
              );

              if (answer != null && ansStr.isNotEmpty && ansStr != '-') {
                if (question.type == QuestionType.email) {
                  final isValidEmail = ansStr.contains('@') && (ansStr.contains('.com') || ansStr.contains('.co'));
                  if (isValidEmail) {
                    cellContent = InkWell(
                      onTap: () => launchUrl(Uri.parse('mailto:$ansStr')),
                      child: Text(
                        ansStr,
                        overflow: TextOverflow.ellipsis,
                        maxLines: 1,
                        style: TextStyle(color: Colors.blue.shade400, fontWeight: FontWeight.w500, decoration: TextDecoration.underline, decorationColor: Colors.blue.shade400),
                      ),
                    );
                  }
                } else if (question.type == QuestionType.phone) {
                  final digitOnly = ansStr.replaceAll(RegExp(r"\D"), "");
                  final isValidPhone = digitOnly.length == 10;
                  
                  if (isValidPhone) {
                    cellContent = Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Flexible(
                          child: Text(
                            ansStr,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(color: isDark ? Colors.grey.shade300 : Colors.black87, fontWeight: FontWeight.w500),
                          ),
                        ),
                        const SizedBox(width: 8),
                        InkWell(
                          onTap: () => launchUrl(Uri.parse('tel:$ansStr')),
                          child: Icon(Icons.phone, size: 16, color: Colors.blue.shade400),
                        ),
                        const SizedBox(width: 6),
                        InkWell(
                          onTap: () => launchUrl(Uri.parse('sms:$ansStr')),
                          child: Icon(Icons.message, size: 16, color: Colors.green.shade500),
                        ),
                        const SizedBox(width: 6),
                        InkWell(
                          onTap: () {
                            final cleanPhone = ansStr.replaceAll(RegExp(r"[^\d+]"), "");
                            launchUrl(Uri.parse('https://wa.me/$cleanPhone'), mode: LaunchMode.externalApplication);
                          },
                          child: Icon(Icons.chat, size: 16, color: Colors.teal.shade500),
                        ),
                      ],
                    );
                  }
                }
              }

              cells.add(DataCell(
                Container(
                  constraints: const BoxConstraints(maxWidth: 250),
                  child: cellContent,
                ),
              ));
            }

            return DataRow(cells: cells);
          }).toList(),
        ),
      ),
    );
  }

  Widget _buildSummaryCard(BuildContext context, String title, String value, IconData icon) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E293B) : Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: isDark ? const Color(0xFF334155) : Colors.grey.shade200, width: 1.5),
        boxShadow: [
          BoxShadow(
            color: isDark ? Colors.black.withOpacity(0.1) : Colors.indigo.shade900.withOpacity(0.02),
            blurRadius: 16,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF312E81) : const Color(0xFFEEF2FF),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Icon(icon, color: isDark ? Colors.indigoAccent : Colors.indigo.shade600, size: 24),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Text(
            value,
            style: TextStyle(
              fontSize: 32,
              fontWeight: FontWeight.w800,
              color: isDark ? Colors.white : const Color(0xFF1E1B4B),
              letterSpacing: -1,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            title,
            style: TextStyle(
              fontSize: 14,
              color: isDark ? Colors.grey.shade400 : Colors.grey.shade600,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _buildChartsList(BuildContext context, FormModel form, DataDashboardController controller) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    List<Widget> charts = [];
    final Random random = Random();

    for (var section in form.sections) {
      for (var question in section.questions) {
        final data = controller.getChartDataForQuestion(question.id, question.type);
        if (data.isEmpty) continue;

        final chartType = controller.getChartType(question.id, question.type);
        Widget chartWidget;

        if (chartType == 'pie') {
          chartWidget = _buildPieChart(context, data, random);
        } else {
          chartWidget = _buildBarChart(context, data);
        }

        charts.add(
          Container(
            margin: const EdgeInsets.only(bottom: 32),
            padding: const EdgeInsets.all(28),
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF1E293B) : Colors.white,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: isDark ? const Color(0xFF334155) : Colors.grey.shade200, width: 1.5),
              boxShadow: [
                BoxShadow(
                  color: isDark ? Colors.black.withOpacity(0.1) : Colors.indigo.shade900.withOpacity(0.02),
                  blurRadius: 16,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        question.title,
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: isDark ? Colors.white : const Color(0xFF1E1B4B),
                        ),
                      ),
                    ),
                    IconButton(
                      icon: Icon(chartType == 'pie' ? Icons.bar_chart_rounded : Icons.pie_chart_outline_rounded, size: 22, color: isDark ? Colors.indigoAccent : Colors.indigo.shade600),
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
      charts.add(
        Center(
          child: Padding(
            padding: const EdgeInsets.all(32.0),
            child: Text(
              'No chartable data found.',
              style: TextStyle(color: isDark ? Colors.grey.shade400 : Colors.grey.shade600, fontWeight: FontWeight.bold),
            ),
          ),
        ),
      );
    }

    return charts;
  }

  Widget _buildPieChart(BuildContext context, List<ChartData> data, Random random) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Row(
      children: [
        Expanded(
          flex: 2,
          child: PieChart(
            PieChartData(
              sectionsSpace: 3,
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
          child: SingleChildScrollView(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: data.map((e) {
                final color = Colors.primaries[data.indexOf(e) % Colors.primaries.length];
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4.0),
                  child: Row(
                    children: [
                      Container(
                        width: 14,
                        height: 14,
                        decoration: BoxDecoration(
                          color: color,
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          e.label,
                          style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: isDark ? Colors.grey.shade300 : Colors.black87),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
          ),
        )
      ],
    );
  }

  Widget _buildBarChart(BuildContext context, List<ChartData> data) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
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
                    child: Text(
                      label,
                      style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: isDark ? Colors.grey.shade400 : Colors.grey.shade600),
                    ),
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
              getTitlesWidget: (value, meta) => Text(
                value.toInt().toString(),
                style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: isDark ? Colors.grey.shade400 : Colors.grey.shade600),
              ),
            ),
          ),
          topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
        ),
        gridData: FlGridData(
          show: true,
          drawVerticalLine: false,
          horizontalInterval: 1,
          getDrawingHorizontalLine: (value) => FlLine(color: isDark ? const Color(0xFF334155) : Colors.grey.shade200, strokeWidth: 1),
        ),
        borderData: FlBorderData(show: false),
        barGroups: data.asMap().entries.map((e) {
          return BarChartGroupData(
            x: e.key,
            barRods: [
              BarChartRodData(
                toY: e.value.value,
                color: isDark ? Colors.indigoAccent : Colors.indigo.shade500,
                width: 18,
                borderRadius: const BorderRadius.only(topLeft: Radius.circular(6), topRight: Radius.circular(6)),
              )
            ],
          );
        }).toList(),
      ),
    );
  }
}
