import 'package:flutter/material.dart';
import 'package:parse_server_sdk_flutter/parse_server_sdk_flutter.dart';
import 'leave_list_page.dart';

class AddLeavePage extends StatefulWidget {
  final ParseObject? preselectedEmployee;

  const AddLeavePage({super.key, this.preselectedEmployee});

  @override
  State<AddLeavePage> createState() => _AddLeavePageState();
}

class _AddLeavePageState extends State<AddLeavePage> {
  final _formKey = GlobalKey<FormState>();

  List<ParseObject> employees = [];
  String? selectedEmployeeId;

  final reasonController = TextEditingController();

  DateTime? fromDate;
  DateTime? toDate;

  String selectedType = 'annual';
  bool loading = false;

  @override
  void initState() {
    super.initState();
    fetchEmployees();

    if (widget.preselectedEmployee != null) {
      selectedEmployeeId = widget.preselectedEmployee!.objectId;
    }
  }

  Future<void> fetchEmployees() async {
    final query = QueryBuilder<ParseObject>(ParseObject('Employee'));
    final response = await query.query();

    if (response.success && response.results != null) {
      setState(() {
        employees = response.results as List<ParseObject>;
      });
    }
  }

  Future<void> pickDate({required bool isFrom}) async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    final picked = await showDatePicker(
      context: context,
      initialDate: isFrom ? (fromDate ?? today) : (toDate ?? fromDate ?? today),

      firstDate: isFrom ? today : (fromDate ?? today),

      lastDate: DateTime(now.year + 2),
    );

    if (picked != null) {
      setState(() {
        if (isFrom) {
          fromDate = picked;

          if (toDate != null && toDate!.isBefore(fromDate!)) {
            toDate = null;
          }
        } else {
          toDate = picked;
        }
      });
    }
  }

  String formatDate(DateTime? d) {
    if (d == null) return 'اختر تاريخ';
    return '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
  }

  Future<void> saveLeave() async {
    if (!_formKey.currentState!.validate()) return;

    if (selectedEmployeeId == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('الرجاء اختيار موظف')));
      return;
    }

    if (fromDate == null || toDate == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('الرجاء اختيار تاريخ البداية والنهاية')),
      );
      return;
    }

    if (toDate!.isBefore(fromDate!)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('تاريخ النهاية يجب أن يكون بعد البداية')),
      );
      return;
    }

    setState(() => loading = true);

    try {
      final selectedEmp = employees.firstWhere(
        (e) => e.objectId == selectedEmployeeId,
      );

      final leave = ParseObject('Leave')
        ..set('employeeId', selectedEmp.objectId)
        ..set('employeeName', selectedEmp.get<String>('name'))
        ..set('fromDate', fromDate)
        ..set('toDate', toDate)
        ..set('reason', reasonController.text.trim())
        ..set('type', selectedType);

      final response = await leave.save();

      if (!response.success) {
        throw Exception(response.error?.message ?? 'فشل حفظ الإجازة');
      }

      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('✅ تم حفظ الإجازة بنجاح')));

        Navigator.pop(context);

        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => LeaveListPage(preselectedEmployee: selectedEmp),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('خطأ: $e')));
      }
    }

    if (mounted) {
      setState(() => loading = false);
    }
  }

  @override
  void dispose() {
    reasonController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('إضافة إجازة')),
      backgroundColor: Colors.grey[200],
      body: Center(
        child: SingleChildScrollView(
          child: Container(
            width: 450,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              border: Border.all(color: Colors.black, width: 1.5),
              borderRadius: BorderRadius.circular(12),
              boxShadow: const [
                BoxShadow(
                  color: Colors.black26,
                  blurRadius: 10,
                  offset: Offset(0, 5),
                ),
              ],
            ),
            child: Form(
              key: _formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    'إضافة إجازة',
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 20),

                  DropdownButtonFormField<String>(
                    initialValue: selectedEmployeeId,
                    decoration: const InputDecoration(
                      labelText: 'الموظف',
                      border: OutlineInputBorder(),
                    ),
                    items: employees.map((emp) {
                      return DropdownMenuItem<String>(
                        value: emp.objectId,
                        child: Text(emp.get<String>('name') ?? ''),
                      );
                    }).toList(),
                    onChanged: widget.preselectedEmployee != null
                        ? null
                        : (val) {
                            setState(() {
                              selectedEmployeeId = val;
                            });
                          },
                    validator: (val) {
                      if (val == null || val.isEmpty) {
                        return 'الرجاء اختيار موظف';
                      }
                      return null;
                    },
                  ),

                  const SizedBox(height: 15),

                  OutlinedButton.icon(
                    onPressed: () => pickDate(isFrom: true),
                    icon: const Icon(Icons.date_range),
                    label: Text('من: ${formatDate(fromDate)}'),
                  ),

                  const SizedBox(height: 10),

                  OutlinedButton.icon(
                    onPressed: fromDate == null
                        ? null
                        : () => pickDate(isFrom: false),
                    icon: const Icon(Icons.date_range),
                    label: Text('إلى: ${formatDate(toDate)}'),
                  ),

                  const SizedBox(height: 15),

                  DropdownButtonFormField<String>(
                    initialValue: selectedType,
                    decoration: const InputDecoration(
                      labelText: 'نوع الإجازة',
                      border: OutlineInputBorder(),
                    ),
                    items: const [
                      DropdownMenuItem(value: 'annual', child: Text('سنوية')),
                      DropdownMenuItem(value: 'sick', child: Text('مرضية')),
                      DropdownMenuItem(
                        value: 'unpaid',
                        child: Text('بدون أجر'),
                      ),
                    ],
                    onChanged: (value) {
                      setState(() {
                        selectedType = value!;
                      });
                    },
                  ),

                  const SizedBox(height: 15),

                  TextFormField(
                    controller: reasonController,
                    maxLines: 3,
                    decoration: const InputDecoration(
                      labelText: 'سبب الإجازة',
                      border: OutlineInputBorder(),
                    ),
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'الرجاء إدخال سبب الإجازة';
                      }
                      return null;
                    },
                  ),

                  const SizedBox(height: 25),

                  SizedBox(
                    width: double.infinity,
                    height: 45,
                    child: ElevatedButton.icon(
                      onPressed: loading ? null : saveLeave,
                      icon: const Icon(Icons.save),
                      label: Text(
                        loading ? 'جاري الحفظ...' : 'حفظ الإجازة',
                        style: const TextStyle(fontSize: 16),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
