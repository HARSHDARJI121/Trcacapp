import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:frontend/providers/auth_provider.dart';
import 'package:frontend/services/api_service.dart';
import 'package:intl/intl.dart';

class TeacherUploadsScreen extends StatefulWidget {
  const TeacherUploadsScreen({super.key});

  @override
  State<TeacherUploadsScreen> createState() => _TeacherUploadsScreenState();
}

class _TeacherUploadsScreenState extends State<TeacherUploadsScreen> {
  List<dynamic> _uploads = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchUploads();
  }

  Future<void> _fetchUploads() async {
    final user = Provider.of<AuthProvider>(context, listen: false).user;
    try {
      final response = await ApiService.get('/teacher/uploads/${user!['id']}');
      if (mounted) {
        setState(() {
          _uploads = response;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('My Uploads')),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _uploads.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.cloud_upload_outlined, size: 64, color: Colors.grey[400]),
                      const SizedBox(height: 16),
                      Text('No uploads yet', style: TextStyle(color: Colors.grey[600])),
                    ],
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: _uploads.length,
                  itemBuilder: (context, index) {
                    final item = _uploads[index];
                    final date = DateTime.parse(item['created_at']).toLocal();
                    
                    return Card(
                      elevation: 0,
                      margin: const EdgeInsets.only(bottom: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                        side: BorderSide(color: Colors.grey.withOpacity(0.2)),
                      ),
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: Theme.of(context).primaryColor.withOpacity(0.1),
                          child: Icon(Icons.description, color: Theme.of(context).primaryColor),
                        ),
                        title: Text(item['title'], style: const TextStyle(fontWeight: FontWeight.bold)),
                        subtitle: Text('${item['subject_name']} • ${DateFormat('MMM d, y').format(date)}'),
                        trailing: Chip(
                          label: Text(item['type'].toString().toUpperCase(), style: const TextStyle(fontSize: 10)),
                          visualDensity: VisualDensity.compact,
                        ),
                      ),
                    );
                  },
                ),
    );
  }
}
