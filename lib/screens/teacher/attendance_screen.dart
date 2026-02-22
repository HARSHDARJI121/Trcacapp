import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:frontend/providers/auth_provider.dart';
import 'package:frontend/services/api_service.dart';

class AttendanceScreen extends StatefulWidget {
  final Map<String, dynamic> subject;
  const AttendanceScreen({super.key, required this.subject});

  @override
  State<AttendanceScreen> createState() => _AttendanceScreenState();
}

class _AttendanceScreenState extends State<AttendanceScreen> {
  DateTime _selectedDate = DateTime.now();
  TimeOfDay _startTime = TimeOfDay.now();
  TimeOfDay _endTime = TimeOfDay.fromDateTime(DateTime.now().add(const Duration(hours: 1)));
  String _type = 'lecture';
  List<dynamic> _students = [];
  Map<int, String> _attendanceMap = {}; // studentId -> 'present'/'absent'
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _fetchStudents();
  }

  Future<void> _fetchStudents() async {
    setState(() => _isLoading = true);
    try {
      final response = await ApiService.get(
        '/teacher/students?semester=${widget.subject['semester']}&department=${widget.subject['department']}'
      );
      if (mounted) {
        setState(() {
          _students = response;
          for (var s in _students) {
            _attendanceMap[s['id']] = 'present'; // Default to present
          }
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _submitAttendance() async {
    setState(() => _isLoading = true);
    final user = Provider.of<AuthProvider>(context, listen: false).user;
    
    final studentsData = _attendanceMap.entries.map((e) => {
      'id': e.key,
      'status': e.value
    }).toList();

    final data = {
      'subject_id': widget.subject['id'],
      'teacher_id': user?['id'],
      'date': DateFormat('yyyy-MM-dd').format(_selectedDate),
      'start_time': '${_startTime.hour}:${_startTime.minute}',
      'end_time': '${_endTime.hour}:${_endTime.minute}',
      'type': _type,
      'semester': widget.subject['semester'],
      'students': studentsData
    };

    try {
      await ApiService.post('/teacher/attendance', data);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Attendance Marked Successfully!')));
      Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red));
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _markAll(String status) {
    setState(() {
      for (var s in _students) {
        _attendanceMap[s['id']] = status;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final presentCount = _attendanceMap.values.where((v) => v == 'present').length;
    final totalCount = _students.length;

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Mark Attendance', style: theme.textTheme.titleLarge?.copyWith(color: Colors.white)),
            Text(widget.subject['name'], style: theme.textTheme.bodySmall?.copyWith(color: Colors.white70)),
          ],
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                // CONFIG SECTION
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    boxShadow: [
                      BoxShadow(color: Colors.grey.withOpacity(0.1), blurRadius: 10, offset: const Offset(0, 5))
                    ],
                  ),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: _buildPicker(
                              context, 
                              label: 'Date', 
                              value: DateFormat('MMM dd, yyyy').format(_selectedDate), 
                              icon: Icons.calendar_today,
                              onTap: () async {
                                final d = await showDatePicker(
                                  context: context, 
                                  firstDate: DateTime(2020), 
                                  lastDate: DateTime(2030),
                                  initialDate: _selectedDate
                                );
                                if (d != null) setState(() => _selectedDate = d);
                              }
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _buildPicker(
                              context,
                              label: 'Type',
                              value: _type[0].toUpperCase() + _type.substring(1),
                              icon: _type == 'lecture' ? Icons.class_ : Icons.science,
                              onTap: () async {
                                final v = await showDialog<String>(context: context, builder: (ctx) => SimpleDialog(
                                  title: const Text('Select Type'),
                                  children: [
                                    SimpleDialogOption(onPressed: () => Navigator.pop(ctx, 'lecture'), child: const Text('Lecture')),
                                    SimpleDialogOption(onPressed: () => Navigator.pop(ctx, 'practical'), child: const Text('Practical')),
                                  ],
                                ));
                                if (v != null) setState(() => _type = v);
                              }
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: _buildPicker(
                              context, 
                              label: 'Start Time', 
                              value: _startTime.format(context), 
                              icon: Icons.access_time,
                              onTap: () async {
                                final t = await showTimePicker(context: context, initialTime: _startTime);
                                if (t != null) setState(() => _startTime = t);
                              }
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _buildPicker(
                              context, 
                              label: 'End Time', 
                              value: _endTime.format(context), 
                              icon: Icons.access_time_filled,
                              onTap: () async {
                                final t = await showTimePicker(context: context, initialTime: _endTime);
                                if (t != null) setState(() => _endTime = t);
                              }
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                // SUMMARY BAR
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  color: Colors.grey[50],
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Students ($totalCount)', style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.grey)),
                      Row(
                        children: [
                          Text('Present: $presentCount', style: const TextStyle(color: Colors.green, fontWeight: FontWeight.bold)),
                          const SizedBox(width: 12),
                          Text('Absent: ${totalCount - presentCount}', style: const TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
                        ],
                      )
                    ],
                  ),
                ),

                // LIST
                Expanded(
                  child: ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: _students.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 12),
                    itemBuilder: (context, index) {
                      final student = _students[index];
                      final status = _attendanceMap[student['id']];
                      final isPresent = status == 'present';
                      
                      return AnimatedContainer(
                        duration: const Duration(milliseconds: 300),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: isPresent ? Colors.green.withOpacity(0.3) : Colors.red.withOpacity(0.3),
                            width: 1.5
                          ),
                          boxShadow: [
                            BoxShadow(color: Colors.grey.withOpacity(0.05), blurRadius: 5, offset: const Offset(0, 2))
                          ],
                        ),
                        child: ListTile(
                          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                          leading: CircleAvatar(
                            backgroundColor: isPresent ? Colors.green.withOpacity(0.1) : Colors.red.withOpacity(0.1),
                            child: Text(
                              student['name'][0],
                              style: TextStyle(color: isPresent ? Colors.green : Colors.red, fontWeight: FontWeight.bold),
                            ),
                          ),
                          title: Text(student['name'], style: const TextStyle(fontWeight: FontWeight.w600)),
                          subtitle: Text(student['roll_no'] ?? 'No Roll No'),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              GestureDetector(
                                onTap: () => setState(() => _attendanceMap[student['id']] = 'present'),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                  decoration: BoxDecoration(
                                    color: isPresent ? Colors.green : Colors.grey[100],
                                    borderRadius: const BorderRadius.horizontal(left: Radius.circular(20)),
                                  ),
                                  child: Text('P', style: TextStyle(color: isPresent ? Colors.white : Colors.grey, fontWeight: FontWeight.bold)),
                                ),
                              ),
                              GestureDetector(
                                onTap: () => setState(() => _attendanceMap[student['id']] = 'absent'),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                  decoration: BoxDecoration(
                                    color: !isPresent ? Colors.red : Colors.grey[100],
                                    borderRadius: const BorderRadius.horizontal(right: Radius.circular(20)),
                                  ),
                                  child: Text('A', style: TextStyle(color: !isPresent ? Colors.white : Colors.grey, fontWeight: FontWeight.bold)),
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
      bottomNavigationBar: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, -5))],
        ),
        child: SafeArea(
          child: Row(
            children: [
               Expanded(
                child: OutlinedButton(
                  onPressed: () => _markAll('present'), 
                  child: const Text('Mark All Present'),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: ElevatedButton(
                  onPressed: _submitAttendance, 
                  child: const Text('Submit'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPicker(BuildContext context, {required String label, required String value, required IconData icon, required VoidCallback onTap}) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        decoration: BoxDecoration(
          border: Border.all(color: Colors.grey[300]!),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            Icon(icon, size: 20, color: Theme.of(context).primaryColor),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label, style: TextStyle(fontSize: 10, color: Colors.grey[600])),
                  Text(value, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13), maxLines: 1, overflow: TextOverflow.ellipsis),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
