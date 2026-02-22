import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:frontend/providers/auth_provider.dart';
import 'package:frontend/services/api_service.dart';
import 'package:intl/intl.dart';

class StudentMaterialsScreen extends StatefulWidget {
  const StudentMaterialsScreen({super.key});

  @override
  State<StudentMaterialsScreen> createState() => _StudentMaterialsScreenState();
}

class _StudentMaterialsScreenState extends State<StudentMaterialsScreen> {
  List<dynamic> _materials = [];
  bool _isLoading = true;
  String _selectedFilter = 'All';

  @override
  void initState() {
    super.initState();
    _fetchMaterials();
  }

  Future<void> _fetchMaterials() async {
    final user = Provider.of<AuthProvider>(context, listen: false).user;
    try {
      final response = await ApiService.get(
        '/student/materials?semester=${user!['current_semester']}&department=${user['department']}'
      );
      if (mounted) {
        setState(() {
          _materials = response;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    // Filter logic
    final filteredMaterials = _selectedFilter == 'All' 
        ? _materials 
        : _materials.where((m) {
            String type = m['type'].toString().toLowerCase();
            if (_selectedFilter == 'Notes') return type == 'note';
            if (_selectedFilter == 'Assignments') return type == 'assignment';
            if (_selectedFilter == 'Papers') return type == 'paper'; // Assuming 'paper' is the type key
            return true;
          }).toList();

    return Scaffold(
      appBar: AppBar(title: const Text('Study Materials')),
      body: Column(
        children: [
          // Filter Chips
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              children: [
                _buildFilterChip('All'),
                const SizedBox(width: 8),
                _buildFilterChip('Notes'),
                const SizedBox(width: 8),
                _buildFilterChip('Assignments'),
                const SizedBox(width: 8),
                _buildFilterChip('Papers'),
              ],
            ),
          ),
          
          Expanded(
            child: _isLoading
              ? const Center(child: CircularProgressIndicator())
              : filteredMaterials.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.folder_open, size: 64, color: Colors.grey[400]),
                          const SizedBox(height: 16),
                          Text('No ${_selectedFilter == 'All' ? 'materials' : _selectedFilter.toLowerCase()} found.', style: TextStyle(color: Colors.grey[600])),
                        ],
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      itemCount: filteredMaterials.length,
                      itemBuilder: (context, index) {
                        final item = filteredMaterials[index];
                        final isNote = item['type'] == 'note';
                        final isAssignment = item['type'] == 'assignment';
                        final theme = Theme.of(context);

                        return Container(
                          margin: const EdgeInsets.only(bottom: 16),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: Colors.grey.shade100),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.grey.withOpacity(0.05),
                                blurRadius: 10,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: ListTile(
                            contentPadding: const EdgeInsets.all(16),
                            leading: Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: isNote 
                                    ? Colors.blue.withOpacity(0.1) 
                                    : (isAssignment ? Colors.orange.withOpacity(0.1) : Colors.purple.withOpacity(0.1)),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Icon(
                                isNote ? Icons.description : (isAssignment ? Icons.assignment : Icons.insert_drive_file),
                                color: isNote ? Colors.blue : (isAssignment ? Colors.orange : Colors.purple),
                              ),
                            ),
                            title: Text(
                              item['title'],
                              style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
                            ),
                            subtitle: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const SizedBox(height: 4),
                                Text(
                                  '${item['subject_name']} • By ${item['teacher_name']}',
                                  style: theme.textTheme.bodySmall?.copyWith(color: Colors.grey[600]),
                                ),
                                if (item['description'] != null && item['description'].toString().isNotEmpty)
                                  Padding(
                                    padding: const EdgeInsets.only(top: 4),
                                    child: Text(
                                      item['description'],
                                      style: theme.textTheme.bodySmall?.copyWith(color: Colors.grey[500]),
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                              ],
                            ),
                            trailing: IconButton(
                              icon: const Icon(Icons.download_rounded),
                              color: theme.primaryColor,
                              onPressed: () {
                                 ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text('Download started...'),
                                    behavior: SnackBarBehavior.floating,
                                  ),
                                );
                              },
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

  Widget _buildFilterChip(String label) {
    final isSelected = _selectedFilter == label;
    return FilterChip(
      label: Text(label),
      selected: isSelected,
      onSelected: (bool selected) {
        setState(() {
          _selectedFilter = label;
        });
      },
      selectedColor: Theme.of(context).primaryColor.withOpacity(0.2),
      checkmarkColor: Theme.of(context).primaryColor,
      labelStyle: TextStyle(
        color: isSelected ? Theme.of(context).primaryColor : Colors.black87,
        fontWeight: isSelected ? FontWeight.bold : FontWeight.normal
      ),
    );
  }
}
