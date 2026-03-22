import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:video_compress/video_compress.dart';
import '../services/firebase_service.dart';
import '../services/cloudinary_service.dart';
import 'video_player_screen.dart';

class GalleryScreen extends StatefulWidget {
  final String userId;

  const GalleryScreen({super.key, required this.userId});

  @override
  State<GalleryScreen> createState() => _GalleryScreenState();
}

class _GalleryScreenState extends State<GalleryScreen> {
  final ImagePicker _picker = ImagePicker();
  bool _isUploading = false;
  bool _isCompressing = false;
  String _uploadingMessage = '';
  double _uploadProgress = 0.0;

  @override
  void dispose() {
    _cancelCompressionIfNeeded();
    super.dispose();
  }

  Future<void> _cancelCompressionIfNeeded() async {
    try {
      // Cancel any pending video compression operations
      await VideoCompress.cancelCompression();
    } catch (e) {
      debugPrint('Error cancelling compression: $e');
    }
  }

  Future<void> _pickAndUploadMedia({required bool isVideo}) async {
    try {
      XFile? pickedFile;

      if (isVideo) {
        pickedFile = await _picker.pickVideo(source: ImageSource.gallery);
      } else {
        pickedFile = await _picker.pickImage(
          source: ImageSource.gallery,
          maxWidth: 1920,
          maxHeight: 1920,
          imageQuality: 85,
        );
      }

      if (pickedFile == null) return;

      setState(() {
        _isUploading = true;
        _uploadingMessage = isVideo ? 'Compressing video...' : 'Uploading...';
        _uploadProgress = 0.0;
      });

      var fileBytes = await pickedFile.readAsBytes();
      var fileName = pickedFile.name;
      
      debugPrint('Picked file: $fileName, size: ${fileBytes.lengthInBytes ~/ 1024}KB');

      // Compress video before upload
      if (isVideo) {
        try {
          // Ensure no other compression is running
          if (_isCompressing) {
            debugPrint('Compression already in progress, cancelling previous...');
            await _cancelCompressionIfNeeded();
          }

          setState(() => _isCompressing = true);
          debugPrint('Starting video compression...');
          
          // Clear any cached compression data
          try {
            await VideoCompress.deleteAllCache();
          } catch (e) {
            debugPrint('Cache clear warning: $e');
          }

          final info = await VideoCompress.compressVideo(
            pickedFile.path,
            quality: VideoQuality.DefaultQuality,
            deleteOrigin: false,
            includeAudio: true,
          );

          setState(() => _isCompressing = false);

          if (info != null && info.file != null) {
            fileBytes = await info.file!.readAsBytes();
            fileName = info.file!.path.split('/').last;
            debugPrint(
              'Video compressed: ${(fileBytes.lengthInBytes / (1024 * 1024)).toStringAsFixed(2)}MB',
            );
            setState(() {
              _uploadingMessage = 'Uploading compressed video...';
            });
          } else {
            debugPrint(
              'Video compression returned null, using original file (${(fileBytes.lengthInBytes / (1024 * 1024)).toStringAsFixed(2)}MB)',
            );
          }
        } catch (e) {
          setState(() => _isCompressing = false);
          // If compression fails, use original video
          debugPrint(
            'Video compression failed: $e, using original file (${(fileBytes.lengthInBytes / (1024 * 1024)).toStringAsFixed(2)}MB)',
          );
        }
      }

      // Upload to Cloudinary with progress tracking
      final mediaUrl = await CloudinaryService.uploadFile(
        fileBytes: fileBytes,
        fileName: fileName,
        folderName: 'gallery',
        publicId: null,
        isVideo: isVideo,
        onProgress: (sent, total) {
          if (total > 0) {
            setState(() {
              _uploadProgress = sent / total;
              final percent = (_uploadProgress * 100).toStringAsFixed(0);
              _uploadingMessage = isVideo 
                  ? 'Uploading video... $percent%'
                  : 'Uploading image... $percent%';
            });
          }
        },
      );

      if (mediaUrl != null && mediaUrl.isNotEmpty) {
        // Save media info to Firestore
        await FirebaseService.addMediaToGallery(
          uid: widget.userId,
          mediaUrl: mediaUrl,
          mediaType: isVideo ? 'video' : 'image',
          caption: '',
        );

        setState(() {
          _isUploading = false;
          _uploadingMessage = '';
          _uploadProgress = 0.0;
        });

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                isVideo
                    ? 'Video uploaded successfully!'
                    : 'Image uploaded successfully!',
              ),
              backgroundColor: Colors.green,
            ),
          );
        }
      } else {
        debugPrint('Upload returned null, possible causes: compression failed, network issue, file too large, or invalid Cloudinary credentials');
        setState(() {
          _isUploading = false;
          _uploadingMessage = '';
          _uploadProgress = 0.0;
        });
        
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                isVideo
                    ? 'Video upload failed. Check:\n- Internet connection\n- Video size (max 500MB)\n- Cloudinary credentials'
                    : 'Image upload failed. Check:\n- Internet connection\n- Image size (max 100MB)',
              ),
              backgroundColor: Colors.red,
              duration: const Duration(seconds: 4),
            ),
          );
        }
      }
    } catch (e) {
      setState(() {
        _isUploading = false;
        _uploadingMessage = '';
        _uploadProgress = 0.0;
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error uploading media: $e')),
        );
      }
    }
  }

  void _showUploadOptions() {
    showModalBottomSheet(
      context: context,
      builder: (context) => Container(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.image),
              title: const Text('Upload Image'),
              onTap: () {
                Navigator.pop(context);
                _pickAndUploadMedia(isVideo: false);
              },
            ),
            ListTile(
              leading: const Icon(Icons.videocam),
              title: const Text('Upload Video'),
              onTap: () {
                Navigator.pop(context);
                _pickAndUploadMedia(isVideo: true);
              },
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Gallery'),
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.info_outline),
            onPressed: () {
              showDialog(
                context: context,
                builder: (context) => AlertDialog(
                  title: const Text('Gallery Info'),
                  content: const Text(
                    'Upload your photos and videos here. All media is stored securely on Cloudinary.',
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('OK'),
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
      body: Stack(
        children: [
          StreamBuilder<dynamic>(
            stream: FirebaseService.getGalleryStream(widget.userId),
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return Center(
                  child: Text('Error: ${snapshot.error}'),
                );
              }

              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(
                  child: CircularProgressIndicator(),
                );
              }

              final docs = snapshot.data?.docs ?? [];

              if (docs.isEmpty) {
                return Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.image_not_supported,
                        size: 64,
                        color: Colors.grey[600],
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'No media yet',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      const SizedBox(height: 8),
                      const Text('Upload photos or videos to get started'),
                    ],
                  ),
                );
              }

              return GridView.builder(
                padding: const EdgeInsets.all(8),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  crossAxisSpacing: 8,
                  mainAxisSpacing: 8,
                ),
                itemCount: docs.length,
                itemBuilder: (context, index) {
                  final doc = docs[index];
                  final mediaUrl = doc['mediaUrl'] as String;
                  final mediaType = doc['mediaType'] as String;
                  final docId = doc.id;

                  return GestureDetector(
                    onTap: () {
                      _showMediaDetails(docId, mediaUrl, mediaType);
                    },
                    onLongPress: () {
                      _showMediaOptions(docId, mediaUrl);
                    },
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: mediaType == 'video'
                              ? Container(
                                  color: Colors.grey[800],
                                  child: const Center(
                                    child: Icon(
                                      Icons.play_circle_fill,
                                      size: 48,
                                      color: Colors.white,
                                    ),
                                  ),
                                )
                              : CachedNetworkImage(
                                  imageUrl: mediaUrl,
                                  fit: BoxFit.cover,
                                  placeholder: (context, url) =>
                                      const CircularProgressIndicator(),
                                  errorWidget: (context, url, error) =>
                                      const Icon(Icons.error),
                                ),
                        ),
                        if (mediaType == 'video')
                          Center(
                            child: Container(
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: Colors.black54,
                              ),
                              padding: const EdgeInsets.all(12),
                              child: const Icon(
                                Icons.play_arrow,
                                color: Colors.white,
                                size: 28,
                              ),
                            ),
                          ),
                      ],
                    ),
                  );
                },
              );
            },
          ),
          if (_isUploading)
            Container(
              color: Colors.black54,
              child: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const CircularProgressIndicator(),
                    const SizedBox(height: 16),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 32.0),
                      child: Column(
                        children: [
                          Text(
                            _uploadingMessage,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 16,
                            ),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 16),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: LinearProgressIndicator(
                              value: _uploadProgress,
                              minHeight: 8,
                              backgroundColor: Colors.white24,
                              valueColor: AlwaysStoppedAnimation<Color>(
                                Colors.blue[400]!,
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            '${(_uploadProgress * 100).toStringAsFixed(0)}%',
                            style: const TextStyle(
                              color: Colors.white70,
                              fontSize: 14,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
      floatingActionButton: _isUploading
          ? null
          : FloatingActionButton(
              onPressed: _showUploadOptions,
              child: const Icon(Icons.add),
            ),
    );
  }

  void _showMediaDetails(String docId, String mediaUrl, String mediaType) {
    if (mediaType == 'video') {
      // Open video in full screen player
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => VideoPlayerScreen(
            videoUrl: mediaUrl,
            title: 'My Video',
            userId: widget.userId,
            mediaId: docId,
          ),
        ),
      );
    } else {
      // Show image in dialog
      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Image'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CachedNetworkImage(imageUrl: mediaUrl),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Close'),
            ),
            TextButton(
              onPressed: () {
                Navigator.pop(context);
                _deleteMedia(docId);
              },
              child: const Text(
                'Delete',
                style: TextStyle(color: Colors.red),
              ),
            ),
          ],
        ),
      );
    }
  }

  void _showMediaOptions(String docId, String mediaUrl) {
    showModalBottomSheet(
      context: context,
      builder: (context) => Container(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.delete, color: Colors.red),
              title: const Text('Delete'),
              onTap: () {
                Navigator.pop(context);
                _deleteMedia(docId);
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _deleteMedia(String docId) async {
    try {
      await FirebaseService.deleteMediaFromGallery(widget.userId, docId);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Media deleted successfully!')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error deleting media: $e')),
        );
      }
    }
  }
}
