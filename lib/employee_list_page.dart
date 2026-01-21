import 'package:flutter/material.dart';
import 'package:parse_server_sdk_flutter/parse_server_sdk_flutter.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import 'add_employee_page.dart';
import 'edit_employee_page.dart';
import 'add_leave_page.dart';
import 'leave_list_page.dart';

class EmployeeListPage extends StatefulWidget {
  const EmployeeListPage({super.key});

  @override
  State<EmployeeListPage> createState() => _EmployeeListPageState();
}

class _EmployeeListPageState extends State<EmployeeListPage> {
  List<ParseObject> employees = [];
  bool loading = true;

  @override
  void initState() {
    super.initState();
    fetchEmployees();
  }

  Future<void> fetchEmployees() async {
    setState(() => loading = true);

    final query = QueryBuilder<ParseObject>(ParseObject('Employee'));
    final response = await query.query();

    if (response.success && response.results != null) {
      employees = response.results as List<ParseObject>;
    }

    setState(() => loading = false);
  }

  Future<void> generateEmployeeLeavePdf(ParseObject emp) async {
    final query = QueryBuilder<ParseObject>(ParseObject('Leave'))
      ..whereEqualTo('employeeId', emp.objectId)
      ..orderByAscending('fromDate');

    final response = await query.query();

    if (!response.success || response.results == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('فشل جلب الإجازات')));
      return;
    }

    final leaves = response.results as List<ParseObject>;

    final pdf = pw.Document();

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        build: (context) {
          return [
            pw.Text(
              'تقرير إجازات الموظف',
              style: pw.TextStyle(fontSize: 20, fontWeight: pw.FontWeight.bold),
            ),
            pw.SizedBox(height: 10),
            pw.Text('الاسم: ${emp.get<String>('name') ?? ''}'),
            pw.Text('الإيميل: ${emp.get<String>('email') ?? ''}'),
            pw.Text('الهاتف: ${emp.get<String>('phone') ?? ''}'),
            pw.SizedBox(height: 15),

            pw.Table.fromTextArray(
              headers: ['النوع', 'من', 'إلى', 'السبب'],
              data: leaves.map((l) {
                final from = l.get<DateTime>('fromDate');
                final to = l.get<DateTime>('toDate');

                String fmt(DateTime? d) {
                  if (d == null) return '';
                  return '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
                }

                String typeLabel(String? t) {
                  switch (t) {
                    case 'sick':
                      return 'مرضية';
                    case 'unpaid':
                      return 'بدون أجر';
                    default:
                      return 'سنوية';
                  }
                }

                return [
                  typeLabel(l.get<String>('type')),
                  fmt(from),
                  fmt(to),
                  l.get<String>('reason') ?? '',
                ];
              }).toList(),
              headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold),
              cellStyle: const pw.TextStyle(fontSize: 10),
              cellAlignment: pw.Alignment.centerLeft,
            ),
          ];
        },
      ),
    );

    await Printing.layoutPdf(onLayout: (format) async => pdf.save());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('قائمة الموظفين'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: fetchEmployees,
          ),
        ],
      ),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Directionality(
                textDirection: TextDirection.rtl,
                child: DataTable(
                  columns: const [
                    DataColumn(label: Text('الاسم')),
                    DataColumn(label: Text('الإيميل')),
                    DataColumn(label: Text('الهاتف')),
                    DataColumn(label: Text('الدور')),
                    DataColumn(label: Text('إجراءات')),
                  ],
                  rows: employees.map((emp) {
                    final role = emp.get<String>('role') ?? '';
                    final isAdmin = role == 'admin';

                    return DataRow(
                      cells: [
                        DataCell(Text(emp.get<String>('name') ?? '')),

                        DataCell(Text(emp.get<String>('email') ?? '')),

                        DataCell(Text(emp.get<String>('phone') ?? '')),

                        DataCell(
                          Text(
                            role,
                            style: TextStyle(
                              fontWeight: isAdmin
                                  ? FontWeight.bold
                                  : FontWeight.normal,
                              color: isAdmin ? Colors.deepPurple : Colors.black,
                            ),
                          ),
                        ),

                        DataCell(
                          SizedBox(
                            width: 420,
                            child: Wrap(
                              spacing: 6,
                              children: [
                                IconButton(
                                  icon: const Icon(
                                    Icons.edit,
                                    color: Colors.blue,
                                  ),
                                  onPressed: () async {
                                    final updated = await Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (_) =>
                                            EditEmployeePage(employee: emp),
                                      ),
                                    );
                                    if (updated == true) fetchEmployees();
                                  },
                                ),

                                IconButton(
                                  icon: const Icon(
                                    Icons.beach_access,
                                    color: Colors.green,
                                  ),
                                  onPressed: () async {
                                    final added = await Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (_) => AddLeavePage(
                                          preselectedEmployee: emp,
                                        ),
                                      ),
                                    );

                                    if (added == true) {
                                      Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder: (_) => LeaveListPage(
                                            preselectedEmployee: emp,
                                          ),
                                        ),
                                      );
                                    }
                                  },
                                ),

                                IconButton(
                                  icon: const Icon(
                                    Icons.list_alt,
                                    color: Colors.purple,
                                  ),
                                  onPressed: () {
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (_) => LeaveListPage(
                                          preselectedEmployee: emp,
                                        ),
                                      ),
                                    );
                                  },
                                ),

                                IconButton(
                                  icon: const Icon(
                                    Icons.picture_as_pdf,
                                    color: Colors.red,
                                  ),
                                  tooltip: 'تقرير PDF',
                                  onPressed: () =>
                                      generateEmployeeLeavePdf(emp),
                                ),

                                if (!isAdmin)
                                  IconButton(
                                    icon: const Icon(
                                      Icons.delete,
                                      color: Colors.red,
                                    ),
                                    onPressed: () => emp.delete().then((_) {
                                      fetchEmployees();
                                    }),
                                  ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    );
                  }).toList(),
                ),
              ),
            ),
    );
  }
}
