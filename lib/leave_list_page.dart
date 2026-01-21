import 'package:flutter/material.dart';
import 'package:parse_server_sdk_flutter/parse_server_sdk_flutter.dart';

class LeaveListPage extends StatefulWidget {
  final ParseObject? preselectedEmployee;

  const LeaveListPage({super.key, this.preselectedEmployee});

  @override
  State<LeaveListPage> createState() => _LeaveListPageState();
}

class _LeaveListPageState extends State<LeaveListPage> {
  List<ParseObject> leaves = [];
  List<ParseObject> employees = [];

  ParseObject? selectedEmployee;
  DateTime? fromFilter;
  DateTime? toFilter;

  bool loading = true;

  @override
  void initState() {
    super.initState();
    fetchEmployees();

    if (widget.preselectedEmployee != null) {
      selectedEmployee = widget.preselectedEmployee;
    }

    fetchLeaves();
  }

  Future<void> fetchEmployees() async {
    final q = QueryBuilder<ParseObject>(ParseObject('Employee'));
    final r = await q.query();
    if (r.success && r.results != null) {
      employees = r.results as List<ParseObject>;

      if (widget.preselectedEmployee != null) {
        try {
          selectedEmployee = employees.firstWhere(
            (e) => e.objectId == widget.preselectedEmployee!.objectId,
          );
        } catch (_) {}
      }

      setState(() {});
    }
  }

  Future<void> fetchLeaves() async {
    setState(() => loading = true);

    final query = QueryBuilder<ParseObject>(ParseObject('Leave'));

    if (selectedEmployee != null) {
      query.whereEqualTo('employeeId', selectedEmployee!.objectId);
    }

    if (fromFilter != null) {
      query.whereGreaterThanOrEqualsTo('fromDate', fromFilter);
    }

    if (toFilter != null) {
      query.whereLessThanOrEqualTo('toDate', toFilter);
    }

    query.orderByDescending('fromDate');

    final response = await query.query();

    if (response.success && response.results != null) {
      leaves = response.results as List<ParseObject>;
    }

    setState(() => loading = false);
  }

  Future<void> pickFilterDate({required bool isFrom}) async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: now,
      firstDate: DateTime(now.year - 1),
      lastDate: DateTime(now.year + 2),
    );

    if (picked != null) {
      setState(() {
        if (isFrom) {
          fromFilter = picked;
        } else {
          toFilter = picked;
        }
      });
      fetchLeaves();
    }
  }

  String formatDate(DateTime? d) {
    if (d == null) return '—';
    return '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('قائمة الإجازات')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                SizedBox(
                  width: 220,
                  child: DropdownButtonFormField<ParseObject>(
                    value: selectedEmployee,
                    decoration: const InputDecoration(
                      labelText: 'الموظف',
                      border: OutlineInputBorder(),
                    ),
                    items: employees.map((emp) {
                      return DropdownMenuItem(
                        value: emp,
                        child: Text(emp.get<String>('name') ?? ''),
                      );
                    }).toList(),
                    onChanged: (val) {
                      setState(() {
                        selectedEmployee = val;
                      });
                      fetchLeaves();
                    },
                  ),
                ),
                OutlinedButton(
                  onPressed: () => pickFilterDate(isFrom: true),
                  child: Text('من: ${formatDate(fromFilter)}'),
                ),
                OutlinedButton(
                  onPressed: () => pickFilterDate(isFrom: false),
                  child: Text('إلى: ${formatDate(toFilter)}'),
                ),
                TextButton(
                  onPressed: () {
                    setState(() {
                      selectedEmployee = null;
                      fromFilter = null;
                      toFilter = null;
                    });
                    fetchLeaves();
                  },
                  child: const Text('مسح الفلاتر'),
                ),
              ],
            ),
          ),

          Expanded(
            child: loading
                ? const Center(child: CircularProgressIndicator())
                : leaves.isEmpty
                ? const Center(child: Text('لا توجد إجازات'))
                : ListView.builder(
                    itemCount: leaves.length,
                    itemBuilder: (context, i) {
                      final l = leaves[i];
                      return Card(
                        margin: const EdgeInsets.all(8),
                        child: ListTile(
                          title: Text(l.get<String>('employeeName') ?? ''),
                          subtitle: Text(
                            '${l.get<String>('type')} | '
                            '${formatDate(l.get<DateTime>('fromDate'))} → '
                            '${formatDate(l.get<DateTime>('toDate'))}\n'
                            'السبب: ${l.get<String>('reason') ?? ''}',
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
