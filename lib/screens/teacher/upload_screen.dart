import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:frontend/providers/auth_provider.dart';
import 'package:frontend/services/api_service.dart';
import 'package:file_picker/file_picker.dart';
import 'package:http/http.dart' as http; // For multipart request

class UploadScreen extends StatefulWidget {
  final Map<String, dynamic> subject;
  const UploadScreen({super.key, required this.subject});

  @override
  State<UploadScreen> createState() => _UploadScreenState();
}

class _UploadScreenState extends State<UploadScreen> {
  final _titleController = TextEditingController();
  final _descController = TextEditingController();
  String _type = 'note';
  PlatformFile? _selectedFile;
  bool _isLoading = false;

  Future<void> _pickFile() async {
    final result = await FilePicker.platform.pickFiles();
    if (result != null) {
      setState(() => _selectedFile = result.files.first);
    }
  }

  Future<void> _upload() async {
    if (_titleController.text.isEmpty || _selectedFile == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Please fill all fields and select a file')));
      return;
    }

    setState(() => _isLoading = true);
    final user = Provider.of<AuthProvider>(context, listen: false).user;

    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Error: User not logged in')));
      setState(() => _isLoading = false);
      return;
    }

    try {
      // Manual multipart request since ApiService.post is JSON
      var request = http.MultipartRequest('POST', Uri.parse('${ApiService.baseUrl}/teacher/upload'));
      request.headers.addAll(await ApiService.getHeaders());
      request.headers.remove('Content-Type'); // Multipart takes care of boundary

      request.fields['subject_id'] = widget.subject['id'].toString();
      request.fields['teacher_id'] = user['id'].toString();
      request.fields['title'] = _titleController.text;
      request.fields['description'] = _descController.text;
      request.fields['type'] = _type;
      
      if (_selectedFile!.path != null) {
        request.files.add(await http.MultipartFile.fromPath('file', _selectedFile!.path!));
      }

      final response = await request.send();
      
      if (response.statusCode == 201) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Uploaded Successfully!')));
        Navigator.pop(context);
      } else {
        throw Exception('Upload failed');
      }

    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red));
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: Text('Upload Material: ${widget.subject['name']}')),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
               Text(
                'Share Resources',
                style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold, color: theme.primaryColor),
              ),
              const SizedBox(height: 8),
              Text(
                'Upload notes, assignments, or question papers for your students.',
                style: theme.textTheme.bodyMedium?.copyWith(color: Colors.grey[600]),
              ),
              const SizedBox(height: 32),

              TextFormField(
                controller: _titleController,
                decoration: const InputDecoration(
                  labelText: 'Title',
                  prefixIcon: Icon(Icons.title),
                  hintText: 'e.g. Chapter 1 Notes'
                ),
              ),
              const SizedBox(height: 20),
              TextFormField(
                controller: _descController,
                decoration: const InputDecoration(
                  labelText: 'Description',
                  prefixIcon: Icon(Icons.description_outlined),
                  hintText: 'Brief description of the content'
                ),
                maxLines: 3,
              ),
              const SizedBox(height: 20),
              DropdownButtonFormField<String>(
                value: _type,
                decoration: const InputDecoration(
                  labelText: 'Type',
                  prefixIcon: Icon(Icons.category_outlined),
                ),
                items: const [
                  DropdownMenuItem(value: 'note', child: Text('Notes')),
                  DropdownMenuItem(value: 'assignment', child: Text('Assignment')),
                  DropdownMenuItem(value: 'paper', child: Text('Question Paper')),
                  DropdownMenuItem(value: 'other', child: Text('Other')),
                ],
                onChanged: (v) => setState(() => _type = v!),
              ),
              const SizedBox(height: 32),
              
              // FILE PICKER AREA
              InkWell(
                onTap: _pickFile,
                borderRadius: BorderRadius.circular(16),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(32),
                  decoration: BoxDecoration(
                    color: Colors.blue[50],
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: Colors.blue[200]!, width: 2, style: BorderStyle.solid), // Dashed border needs package, using solid for now
                  ),
                  child: Column(
                    children: [
                       Icon(Icons.cloud_upload_outlined, size: 48, color: theme.primaryColor),
                       const SizedBox(height: 16),
                       Text(
                         _selectedFile != null ? _selectedFile!.name : 'Click to Select File',
                         style: TextStyle(
                           color: _selectedFile != null ? Colors.black : theme.primaryColor,
                           fontWeight: FontWeight.bold,
                           fontSize: 16
                         ),
                         textAlign: TextAlign.center,
                       ),
                       if (_selectedFile == null)
                        Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: Text(
                            'Supported formats: PDF, DOC, IMG',
                            style: TextStyle(color: Colors.grey[600], fontSize: 12),
                          ),
                        ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 40),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _isLoading ? null : _upload,
                  child: _isLoading 
                    ? const SizedBox(height: 24, width: 24, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2)) 
                    : const Text('Upload Material'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
