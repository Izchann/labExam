import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../services/firebase_service.dart';
import '../services/cloudinary_service.dart';
import 'gallery_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _nameController = TextEditingController();
  final _bioController = TextEditingController();
  bool _isLoading = true;
  bool _isSaving = false;
  bool _isUploadingPicture = false;
  String? _errorMessage;
  String? _userId;
  String? _profilePictureUrl;
  XFile? _selectedImage;
  Uint8List? _selectedImageBytes;

  @override
  void initState() {
    super.initState();
    _loadUserProfile();
  }

  Future<void> _loadUserProfile() async {
    try {
      _userId = FirebaseService.currentUser?.uid;
      if (_userId != null) {
        final doc = await FirebaseService.getUserProfile(_userId!);
        final data = doc.data() as Map<String, dynamic>?;
        if (mounted) {
          setState(() {
            _nameController.text = data?['fullName'] ?? '';
            _bioController.text = data?['bio'] ?? '';
            _profilePictureUrl = data?['profilePictureUrl'] as String?;
            _isLoading = false;
          });
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = 'Failed to load profile';
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _reloadProfilePicture() async {
    try {
      if (_userId != null) {
        final doc = await FirebaseService.getUserProfile(_userId!);
        final data = doc.data() as Map<String, dynamic>?;
        final savedUrl = data?['profilePictureUrl'] as String?;
        
        if (mounted) {
          setState(() {
            if (savedUrl != null && savedUrl.isNotEmpty) {
              _profilePictureUrl = savedUrl;
            }
          });
        }
      }
    } catch (e) {
      // Silent fail - profile picture still visible from previous load
    }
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
    if (_selectedImageBytes == null || _userId == null || _selectedImage == null) return;

    setState(() => _isUploadingPicture = true);

    try {
      final imageUrl = await CloudinaryService.uploadFile(
        fileBytes: _selectedImageBytes!,
        fileName: _selectedImage!.name,
        folderName: 'profile_pictures',
        publicId: 'user_$_userId',
      );

      if (imageUrl != null && imageUrl.isNotEmpty) {
        // Save profile picture URL to Firestore
        await FirebaseService.updateProfilePicture(_userId!, imageUrl);

        setState(() {
          _profilePictureUrl = imageUrl;
          _selectedImage = null;
          _selectedImageBytes = null;
        });

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Profile picture updated successfully!'),
              backgroundColor: Colors.green,
            ),
          );
        }
        
        // Reload profile to ensure persistence from Firestore
        await Future.delayed(const Duration(milliseconds: 500));
        await _reloadProfilePicture();
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Upload failed. Please check your internet connection and try again.'),
              backgroundColor: Colors.red,
            ),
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
      setState(() => _isUploadingPicture = false);
    }
  }

  Future<void> _updateProfile() async {
    if (_nameController.text.isEmpty) {
      setState(() => _errorMessage = 'Name cannot be empty');
      return;
    }

    setState(() {
      _isSaving = true;
      _errorMessage = null;
    });

    try {
      if (_userId != null) {
        await FirebaseService.updateUserProfile(_userId!, {
          'fullName': _nameController.text.trim(),
          'bio': _bioController.text.trim(),
        });

        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Profile updated successfully!'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      setState(() => _errorMessage = 'Failed to update profile: $e');
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _bioController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('My Profile'),
        centerTitle: false,
        elevation: 0,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              child: Padding(
                padding: const EdgeInsets.all(24.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Profile Picture Section
                    Center(
                      child: GestureDetector(
                        onTap: _isUploadingPicture ? null : _pickImage,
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
                                  width: 3,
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
                                          borderRadius:
                                              BorderRadius.circular(75),
                                          child: CachedNetworkImage(
                                            imageUrl: _profilePictureUrl!,
                                            fit: BoxFit.cover,
                                            placeholder: (context, url) =>
                                                const CircularProgressIndicator(),
                                            errorWidget:
                                                (context, url, error) =>
                                                    Icon(
                                              Icons.person,
                                              size: 75,
                                              color: Colors.grey[400],
                                            ),
                                          ),
                                        )
                                      : Icon(
                                          Icons.person,
                                          size: 75,
                                          color: Colors.grey[400],
                                        ),
                            ),
                            if (_isUploadingPicture)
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
                    ),
                    const SizedBox(height: 16),
                    if (_selectedImage != null)
                      Center(
                        child: ElevatedButton.icon(
                          onPressed: _isUploadingPicture
                              ? null
                              : _uploadProfilePicture,
                          icon: const Icon(Icons.upload),
                          label: const Text('Upload Picture'),
                        ),
                      ),
                    const SizedBox(height: 32),
                    // Error Message
                    if (_errorMessage != null) ...[
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.red[900],
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          children: [
                            Icon(Icons.error, color: Colors.red[300]),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                _errorMessage!,
                                style: TextStyle(color: Colors.red[300]),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                    ],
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
                        hintText: 'Tell us about yourself',
                      ),
                      minLines: 3,
                      maxLines: 5,
                    ),
                    const SizedBox(height: 32),
                    // Gallery Button
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) =>
                                  GalleryScreen(userId: _userId!),
                            ),
                          );
                        },
                        icon: const Icon(Icons.photo_library),
                        label: const Text('My Gallery'),
                      ),
                    ),
                    const SizedBox(height: 12),
                    // Save Button
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: _isSaving ? null : _updateProfile,
                        child: _isSaving
                            ? const SizedBox(
                                height: 20,
                                width: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Text('Save Changes'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}
