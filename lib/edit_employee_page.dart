import 'package:flutter/material.dart';
import 'package:parse_server_sdk_flutter/parse_server_sdk_flutter.dart';

class EditEmployeePage extends StatefulWidget {
  final ParseObject employee;

  const EditEmployeePage({super.key, required this.employee});

  @override
  State<EditEmployeePage> createState() => _EditEmployeePageState();
}

class _EditEmployeePageState extends State<EditEmployeePage> {
  final _formKey = GlobalKey<FormState>();

  late TextEditingController nameController;
  late TextEditingController phoneController;
  late TextEditingController emailController;

  String selectedRole = 'employee';
  bool loading = false;

  final String mainAdminEmail = 'admin@company.com';

  bool get isMainAdmin {
    final email = widget.employee.get<String>('email') ?? '';
    return email.toLowerCase() == mainAdminEmail.toLowerCase();
  }

  @override
  void initState() {
    super.initState();

    nameController = TextEditingController(
      text: widget.employee.get<String>('name') ?? '',
    );
    phoneController = TextEditingController(
      text: widget.employee.get<String>('phone') ?? '',
    );
    emailController = TextEditingController(
      text: widget.employee.get<String>('email') ?? '',
    );

    selectedRole = widget.employee.get<String>('role') ?? 'employee';
  }

  bool isValidEmail(String email) {
    final regex = RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$');
    return regex.hasMatch(email);
  }

  Future<void> updateEmployee() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => loading = true);

    try {
      widget.employee
        ..set('name', nameController.text.trim())
        ..set('phone', phoneController.text.trim())
        ..set('email', emailController.text.trim())
        ..set('role', selectedRole);

      final empResponse = await widget.employee.save();

      if (!empResponse.success) {
        throw Exception(empResponse.error?.message ?? 'فشل تحديث الموظف');
      }

      final userQuery = QueryBuilder<ParseUser>(ParseUser.forQuery())
        ..whereEqualTo('username', widget.employee.get<String>('email'));

      final userResponse = await userQuery.query();

      if (userResponse.success &&
          userResponse.results != null &&
          userResponse.results!.isNotEmpty) {
        final user = userResponse.results!.first as ParseUser;

        user
          ..set('email', emailController.text.trim())
          ..set('username', emailController.text.trim())
          ..set('role', selectedRole);

        final saveUserResponse = await user.save();

        if (!saveUserResponse.success) {
          throw Exception(
            saveUserResponse.error?.message ?? 'فشل تحديث المستخدم',
          );
        }
      }

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('تم تحديث البيانات بنجاح')));

      Navigator.pop(context, true);
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('خطأ: $e')));
    }

    setState(() => loading = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('تعديل الموظف')),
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
                children: [
                  const Text(
                    'تعديل بيانات الموظف',
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 20),

                  TextFormField(
                    controller: nameController,
                    decoration: const InputDecoration(
                      labelText: 'الاسم الكامل',
                      border: OutlineInputBorder(),
                    ),
                    validator: (value) =>
                        value == null || value.trim().length < 3
                        ? 'الاسم غير صالح'
                        : null,
                  ),

                  const SizedBox(height: 15),

                  TextFormField(
                    controller: phoneController,
                    decoration: const InputDecoration(
                      labelText: 'رقم الهاتف',
                      border: OutlineInputBorder(),
                    ),
                    validator: (value) =>
                        value == null || value.trim().length < 7
                        ? 'رقم الهاتف غير صالح'
                        : null,
                  ),

                  const SizedBox(height: 15),

                  TextFormField(
                    controller: emailController,
                    decoration: const InputDecoration(
                      labelText: 'الإيميل',
                      border: OutlineInputBorder(),
                    ),
                    validator: (value) =>
                        value == null || !isValidEmail(value.trim())
                        ? 'إيميل غير صالح'
                        : null,
                  ),

                  const SizedBox(height: 15),

                  DropdownButtonFormField<String>(
                    initialValue: selectedRole,
                    decoration: const InputDecoration(
                      labelText: 'نوع المستخدم',
                      border: OutlineInputBorder(),
                    ),
                    items: const [
                      DropdownMenuItem(value: 'employee', child: Text('موظف')),
                      DropdownMenuItem(value: 'admin', child: Text('أدمن')),
                    ],
                    onChanged: isMainAdmin
                        ? null
                        : (value) {
                            setState(() {
                              selectedRole = value!;
                            });
                          },
                  ),

                  if (isMainAdmin)
                    const Padding(
                      padding: EdgeInsets.only(top: 8),
                      child: Text(
                        'لا يمكن تغيير دور الأدمن الرئيسي 👑',
                        style: TextStyle(color: Colors.red),
                      ),
                    ),

                  const SizedBox(height: 25),

                  SizedBox(
                    width: double.infinity,
                    height: 45,
                    child: ElevatedButton(
                      onPressed: loading ? null : updateEmployee,
                      child: Text(loading ? 'جاري الحفظ...' : 'حفظ التعديلات'),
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
