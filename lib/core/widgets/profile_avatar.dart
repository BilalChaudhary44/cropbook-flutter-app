import 'package:flutter/material.dart';

import '../../app/app_theme.dart';
import '../services/cloud_image_store.dart';
import '../utils/photo_store.dart';
import '../utils/user_store.dart';

class ProfileAvatar extends StatefulWidget {
  final double size;
  final bool editable;

  const ProfileAvatar({
    super.key,
    this.size = 100,
    this.editable = true,
  });

  @override
  State<ProfileAvatar> createState() => _ProfileAvatarState();
}

class _ProfileAvatarState extends State<ProfileAvatar> {
  ImageProvider? _image;
  String? _phone;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    _phone = await UserStore.getLoggedInPhone();
    if (_phone == null) {
      if (mounted) setState(() {});
      return;
    }
    final path = await ProfileImageStore.loadPath(_phone!);
    if (mounted) {
      setState(() => _image = path == null ? null : CloudImageStore.provider(path));
    }
  }

  Future<void> _pickFromGallery() async {
    if (!widget.editable) return;
    if (_phone == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please log in first')),
      );
      return;
    }

    final path = await PhotoStore.pickAndSave(prefix: 'profile');
    if (path == null || !mounted) return;
    await ProfileImageStore.savePath(_phone!, path);
    setState(() => _image = CloudImageStore.provider(path));
  }

  Future<void> _remove() async {
    if (_phone == null) return;
    await ProfileImageStore.removePath(_phone!);
    setState(() => _image = null);
  }

  void _onTap() {
    if (!widget.editable) return;
    showModalBottomSheet(
      context: context,
      builder: (_) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Choose from gallery'),
              onTap: () {
                Navigator.pop(context);
                _pickFromGallery();
              },
            ),
            if (_image != null)
              ListTile(
                leading: const Icon(Icons.delete_outline, color: AppTheme.red),
                title: const Text('Remove photo',
                    style: TextStyle(color: AppTheme.red)),
                onTap: () {
                  Navigator.pop(context);
                  _remove();
                },
              ),
            const SizedBox(height: AppSpacing.sm),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: _onTap,
      child: Stack(
        children: [
          Container(
            width: widget.size,
            height: widget.size,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppTheme.softAccent(context, AppTheme.lightGreen),
              border: Border.all(color: AppTheme.surface(context), width: 3),
              image: _image != null
                  ? DecorationImage(image: _image!, fit: BoxFit.cover)
                  : null,
            ),
            child: _image == null
                ? Icon(
                    Icons.person,
                    size: widget.size * 0.6,
                    color: AppTheme.primary,
                  )
                : null,
          ),
          if (widget.editable)
            PositionedDirectional(
              bottom: 0,
              end: 0,
              child: Container(
                width: widget.size * 0.3,
                height: widget.size * 0.3,
                decoration: BoxDecoration(
                  color: AppTheme.primary,
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 2),
                ),
                child: Icon(
                  Icons.camera_alt,
                  size: widget.size * 0.15,
                  color: Colors.white,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
