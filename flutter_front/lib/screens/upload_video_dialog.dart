import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import '../config/colors.dart';
import '../services/api_service.dart';

/// Shared "Upload Match Video" dialog, used from the Analyze tab so coaches
/// upload match footage there instead of the Coach tab.
class UploadVideoDialog extends StatefulWidget {
  const UploadVideoDialog({super.key});

  @override
  State<UploadVideoDialog> createState() => _UploadVideoDialogState();
}

class _UploadVideoDialogState extends State<UploadVideoDialog> {
  final ApiService _apiService = ApiService();
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  bool _isUploading = false;
  String? _error;

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _pickAndUpload() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.video,
        withData: true,
      );
      if (result == null || result.files.isEmpty) return;

      final file = result.files.first;
      final fileName = file.name;
      final bytes = file.bytes;
      if (bytes == null) {
        setState(() => _error = 'Could not read file bytes.');
        return;
      }

      final title = _titleController.text.trim().isEmpty
          ? fileName
          : _titleController.text.trim();
      final description = _descriptionController.text.trim();

      setState(() {
        _isUploading = true;
        _error = null;
      });

      final uploaded = await _apiService.uploadVideo(
        fileBytes: bytes,
        fileName: fileName,
        title: title,
        description: description.isEmpty ? null : description,
      );

      if (!mounted) return;

      if (uploaded == null) {
        setState(() {
          _isUploading = false;
          _error = 'Upload failed. Please try again.';
        });
        return;
      }

      Navigator.pop(context, {'video': uploaded});
    } catch (e) {
      print('Error uploading video: $e');
      if (mounted) {
        setState(() {
          _isUploading = false;
          _error = 'Upload error: $e';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: KineticNoirColors.surfaceContainer,
      title: const Text(
        'Upload Match Video',
        style: TextStyle(color: KineticNoirColors.onSurface),
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _titleController,
              decoration: const InputDecoration(
                labelText: 'Title',
                labelStyle: TextStyle(color: KineticNoirColors.onSurfaceVariant),
              ),
              style: const TextStyle(color: KineticNoirColors.onSurface),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _descriptionController,
              decoration: const InputDecoration(
                labelText: 'Description (optional)',
                labelStyle: TextStyle(color: KineticNoirColors.onSurfaceVariant),
              ),
              style: const TextStyle(color: KineticNoirColors.onSurface),
            ),
            const SizedBox(height: 12),
            const Text(
              'Use the file picker to choose an MP4/MOV/AVI video.',
              style: TextStyle(
                fontSize: 12,
                color: KineticNoirColors.onSurfaceVariant,
              ),
            ),
            if (_error != null)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Text(
                  _error!,
                  style: const TextStyle(
                    fontSize: 12,
                    color: KineticNoirColors.errorContainer,
                  ),
                ),
              ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isUploading ? null : () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        ElevatedButton.icon(
          onPressed: _isUploading ? null : _pickAndUpload,
          icon: _isUploading
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.upload),
          label: Text(_isUploading ? 'Uploading...' : 'Choose & Upload'),
          style: ElevatedButton.styleFrom(
            backgroundColor: KineticNoirColors.primaryContainer,
            foregroundColor: KineticNoirColors.onPrimaryContainer,
          ),
        ),
      ],
    );
  }
}
