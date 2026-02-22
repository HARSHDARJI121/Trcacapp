import 'package:flutter/material.dart';
import 'package:frontend/services/event_service.dart';
import 'package:frontend/services/api_service.dart';
import 'package:intl/intl.dart';

class CreateEventScreen extends StatefulWidget {
  const CreateEventScreen({super.key});

  @override
  State<CreateEventScreen> createState() => _CreateEventScreenState();
}

class _CreateEventScreenState extends State<CreateEventScreen> {
  final _formKey = GlobalKey<FormState>();
  
  final _titleController = TextEditingController();
  final _descController = TextEditingController();
  final _venueController = TextEditingController();
  final _whatsappController = TextEditingController();
  
  DateTime _selectedDate = DateTime.now();
  TimeOfDay _selectedTime = TimeOfDay.now();
  
  String? _selectedDepartment = 'All';
  final List<String> _departments = [
    'All',
    'Computer Science',
    'Information Technology',
    'Electronics & Telecommunication',
    'Mechanical Engineering',
    'Civil Engineering',
    'Electrical Engineering',
    'Artificial Intelligence & Data Science'
  ];

  List<dynamic> _allTeachers = [];
  String? _selectedTeacherId; // Event Head
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _fetchTeachers();
  }

  Future<void> _fetchTeachers() async {
    try {
      final response = await ApiService.get('/admin/teachers');
      setState(() {
        _allTeachers = response;
      });
    } catch (e) {
      // Handle error
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedDepartment != 'All' && _selectedTeacherId == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Please select an Event Head')));
      return;
    }

    setState(() => _isLoading = true);

    try {
      final data = {
        'title': _titleController.text,
        'description': _descController.text,
        'date': DateFormat('yyyy-MM-dd').format(_selectedDate),
        'time': _selectedTime.format(context), // Should format to HH:mm:ss ideally but backend accepts string
        'venue': _venueController.text,
        'department': _selectedDepartment ?? 'All',
        'organizer_id': _selectedTeacherId,
        'whatsapp_link': _whatsappController.text,
      };

      await EventService.createEvent(data);
      
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Event Created Successfully!')));
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    // Filter teachers based on selected department
    // If 'All' is selected, maybe allow any teacher? Or restrict? Defaulting to allow any if All.
    // Requirement said: "head should be from teachers only of the event department only"
    // If department is 'All', presumably any teacher can head it (e.g. Principal or general event).
    final filteredTeachers = _selectedDepartment == null || _selectedDepartment == 'All'
        ? _allTeachers
        : _allTeachers.where((t) => t['department'] == _selectedDepartment).toList();

    return Scaffold(
      appBar: AppBar(title: const Text('Create New Event')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextFormField(
                controller: _titleController,
                decoration: const InputDecoration(labelText: 'Event Title', prefixIcon: Icon(Icons.title), border: OutlineInputBorder()),
                validator: (v) => v!.isEmpty ? 'Required' : null,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _descController,
                decoration: const InputDecoration(labelText: 'Description', prefixIcon: Icon(Icons.description), border: OutlineInputBorder()),
                maxLines: 3,
                validator: (v) => v!.isEmpty ? 'Required' : null,
              ),
              const SizedBox(height: 16),
              
              Row(
                children: [
                   Expanded(
                    child: InkWell(
                      onTap: () async {
                        final d = await showDatePicker(context: context, firstDate: DateTime.now(), lastDate: DateTime(2030), initialDate: _selectedDate);
                        if (d != null) setState(() => _selectedDate = d);
                      },
                      child: InputDecorator(
                        decoration: const InputDecoration(labelText: 'Date', prefixIcon: Icon(Icons.calendar_today), border: OutlineInputBorder()),
                        child: Text(DateFormat('yyyy-MM-dd').format(_selectedDate)),
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: InkWell(
                      onTap: () async {
                        final t = await showTimePicker(context: context, initialTime: _selectedTime);
                        if (t != null) setState(() => _selectedTime = t);
                      },
                      child: InputDecorator(
                        decoration: const InputDecoration(labelText: 'Time', prefixIcon: Icon(Icons.access_time), border: OutlineInputBorder()),
                        child: Text(_selectedTime.format(context)),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              
              TextFormField(
                controller: _venueController,
                decoration: const InputDecoration(labelText: 'Venue', prefixIcon: Icon(Icons.location_on), border: OutlineInputBorder()),
                validator: (v) => v!.isEmpty ? 'Required' : null,
              ),
              const SizedBox(height: 16),
              
              DropdownButtonFormField<String>(
                value: _selectedDepartment,
                decoration: const InputDecoration(labelText: 'Target Department', prefixIcon: Icon(Icons.business), border: OutlineInputBorder()),
                items: _departments.map((d) => DropdownMenuItem(value: d, child: Text(d))).toList(),
                onChanged: (v) {
                  setState(() {
                    _selectedDepartment = v;
                    _selectedTeacherId = null; // Reset teacher selection
                  });
                },
                validator: (v) => v == null ? 'Required' : null,
              ),
              const SizedBox(height: 16),
              
              // Event Head Selection
              if (_selectedDepartment != null) ...[
                 DropdownButtonFormField<String>(
                  value: _selectedTeacherId,
                  decoration: InputDecoration(
                    labelText: 'Event Head (Teacher)', 
                    prefixIcon: const Icon(Icons.person), 
                    border: const OutlineInputBorder(),
                    helperText: filteredTeachers.isEmpty ? 'No teachers found in this department' : null
                  ),
                  items: filteredTeachers.map((t) => DropdownMenuItem(
                    value: t['id'].toString(), 
                    child: Text('${t['name']} (${t['department']})', overflow: TextOverflow.ellipsis)
                  )).toList(),
                  onChanged: (v) => setState(() => _selectedTeacherId = v),
                  validator: (v) => _selectedDepartment != 'All' && v == null ? 'Required' : null,
                ),
                const SizedBox(height: 16),
              ],
              
              TextFormField(
                controller: _whatsappController,
                decoration: const InputDecoration(
                  labelText: 'WhatsApp Group Link', 
                  prefixIcon: Icon(Icons.link), 
                  border: OutlineInputBorder(),
                  hintText: 'https://chat.whatsapp.com/...'
                ),
                validator: (v) => v!.isEmpty ? 'Required' : null,
              ),
              const SizedBox(height: 32),
              
              ElevatedButton(
                onPressed: _isLoading ? null : _submit,
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  backgroundColor: theme.primaryColor,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))
                ),
                child: _isLoading ? const CircularProgressIndicator(color: Colors.white) : const Text('Create Event', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
