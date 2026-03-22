import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../services/firebase_service.dart';
import '../services/cloudinary_service.dart';

class ProfileEditScreen extends StatefulWidget {
  final String userId;
  final Map<String, dynamic> userData;

  const ProfileEditScreen({
    super.key,
    required this.userId,
    required this.userData,
  });

  @override
  State<ProfileEditScreen> createState() => _ProfileEditScreenState();
}

class _ProfileEditScreenState extends State<ProfileEditScreen> {
  late TextEditingController _nameController;
  late TextEditingController _bioController;
  XFile? _selectedImage;
  Uint8List? _selectedImageBytes;
  bool _isUploading = false;
  String? _profilePictureUrl;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(
      text: widget.userData['fullName'] ?? '',
    );
    _bioController = TextEditingController(
      text: widget.userData['bio'] ?? '',
    );
    _profilePictureUrl = widget.userData['profilePictureUrl'] as String?;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _bioController.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    final picker = ImagePicker();
    final pickedFile = await picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 512,
      maxHeight: 512,
      imageQuality: 85,
    );

    if (pickedFile != null) {
      final bytes = await pickedFile.readAsBytes();
      setState(() {
        _selectedImage = pickedFile;
        _selectedImageBytes = bytes;
      });
    }
  }

  Future<void> _uploadProfilePicture() async {
    if (_selectedImageBytes == null || _selectedImage == null) return;

    setState(() => _isUploading = true);

    try {
      final imageUrl = await CloudinaryService.uploadFile(
        fileBytes: _selectedImageBytes!,
        fileName: _selectedImage!.name,
        folderName: 'profile_pictures',
        publicId: 'user_${widget.userId}',
      );

      if (imageUrl != null) {
        // Save profile picture URL to Firestore
        await FirebaseService.updateProfilePicture(widget.userId, imageUrl);

        setState(() {
          _profilePictureUrl = imageUrl;
          _selectedImage = null;
          _selectedImageBytes = null;
        });

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Profile picture updated successfully!')),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error uploading image: $e')),
        );
      }
    } finally {
      setState(() => _isUploading = false);
    }
  }

  Future<void> _saveProfile() async {
    try {
      await FirebaseService.updateUserProfile(widget.userId, {
        'fullName': _nameController.text.trim(),
        'bio': _bioController.text.trim(),
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Profile updated successfully!')),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error updating profile: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Edit Profile'),
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            // Profile Picture Section
            GestureDetector(
              onTap: _isUploading ? null : _pickImage,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Container(
                    width: 150,
                    height: 150,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: Colors.white30,
                        width: 2,
                      ),
                    ),
                    child: _selectedImageBytes != null
                        ? ClipRRect(
                            borderRadius: BorderRadius.circular(75),
                            child: Image.memory(
                              _selectedImageBytes!,
                              fit: BoxFit.cover,
                            ),
                          )
                        : _profilePictureUrl != null
                            ? ClipRRect(
                                borderRadius: BorderRadius.circular(75),
                                child: CachedNetworkImage(
                                  imageUrl: _profilePictureUrl!,
                                  fit: BoxFit.cover,
                                  placeholder: (context, url) =>
                                      const CircularProgressIndicator(),
                                  errorWidget: (context, url, error) =>
                                      const Icon(Icons.person, size: 75),
                                ),
                              )
                            : Icon(
                                Icons.person,
                                size: 75,
                                color: Colors.grey[400],
                              ),
                  ),
                  if (_isUploading)
                    const CircularProgressIndicator()
                  else
                    Container(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.black54,
                      ),
                      padding: const EdgeInsets.all(8),
                      child: const Icon(
                        Icons.camera_alt,
                        color: Colors.white,
                        size: 24,
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            if (_selectedImage != null)
              ElevatedButton.icon(
                onPressed: _isUploading ? null : _uploadProfilePicture,
                icon: const Icon(Icons.upload),
                label: const Text('Upload Picture'),
              ),
            const SizedBox(height: 32),
            // Name Field
            TextField(
              controller: _nameController,
              decoration: InputDecoration(
                labelText: 'Full Name',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
                prefixIcon: const Icon(Icons.person),
              ),
            ),
            const SizedBox(height: 16),
            // Bio Field
            TextField(
              controller: _bioController,
              decoration: InputDecoration(
                labelText: 'Bio',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
                prefixIcon: const Icon(Icons.info),
              ),
              minLines: 3,
              maxLines: 5,
            ),
            const SizedBox(height: 32),
            // Save Button
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _saveProfile,
                child: const Text('Save Changes'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
