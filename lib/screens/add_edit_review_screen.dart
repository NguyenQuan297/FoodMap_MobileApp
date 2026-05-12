import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';

import '../app_theme.dart';
import '../models/review_model.dart';
import '../services/geocoding_service.dart';
import '../services/review_service.dart';

class AddEditReviewScreen extends StatefulWidget {
  final ReviewModel? review;

  const AddEditReviewScreen({super.key, this.review});

  @override
  State<AddEditReviewScreen> createState() => _AddEditReviewScreenState();
}

class _AddEditReviewScreenState extends State<AddEditReviewScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleCtrl = TextEditingController();
  final _restaurantCtrl = TextEditingController();
  final _addressCtrl = TextEditingController();
  final _descriptionCtrl = TextEditingController();
  final ImagePicker _picker = ImagePicker();

  int _rating = 4;
  String _categoryKey = AppTheme.categories.first.key;
  String? _imagePath;
  bool _saving = false;
  double? _latitude;
  double? _longitude;
  String _savingStatus = '';

  bool get _isEditing => widget.review != null;

  @override
  void initState() {
    super.initState();
    final ReviewModel? r = widget.review;
    if (r != null) {
      _titleCtrl.text = r.title;
      _restaurantCtrl.text = r.restaurant;
      _addressCtrl.text = r.address;
      _descriptionCtrl.text = r.description;
      _rating = r.rating;
      _categoryKey = r.category;
      _imagePath = r.imagePath;
      _latitude = r.latitude;
      _longitude = r.longitude;
    }
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _restaurantCtrl.dispose();
    _addressCtrl.dispose();
    _descriptionCtrl.dispose();
    super.dispose();
  }

  Future<String?> _persistImage(XFile picked) async {
    final Directory dir = await getApplicationDocumentsDirectory();
    final String reviewsDir = '${dir.path}/reviews';
    await Directory(reviewsDir).create(recursive: true);
    final String ext = _extOf(picked.path);
    final String filename =
        'review_${DateTime.now().millisecondsSinceEpoch}$ext';
    final String dest = '$reviewsDir/$filename';
    await File(picked.path).copy(dest);
    return dest;
  }

  String _extOf(String path) {
    final int dot = path.lastIndexOf('.');
    if (dot == -1) return '.jpg';
    return path.substring(dot);
  }

  Future<void> _pickImage() async {
    final _PickAction? action = await showModalBottomSheet<_PickAction>(
      context: context,
      builder: (BuildContext ctx) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              ListTile(
                leading: const Icon(Icons.camera_alt_outlined),
                title: const Text('Take a new photo'),
                onTap: () => Navigator.of(ctx).pop(_PickAction.camera),
              ),
              ListTile(
                leading: const Icon(Icons.photo_library_outlined),
                title: const Text('Choose from gallery'),
                onTap: () => Navigator.of(ctx).pop(_PickAction.gallery),
              ),
              if (_imagePath != null)
                ListTile(
                  leading: const Icon(
                    Icons.delete_outline,
                    color: AppTheme.error,
                  ),
                  title: const Text(
                    'Remove photo',
                    style: TextStyle(color: AppTheme.error),
                  ),
                  onTap: () => Navigator.of(ctx).pop(_PickAction.delete),
                ),
            ],
          ),
        );
      },
    );

    if (action == null || !mounted) return;

    if (action == _PickAction.delete) {
      setState(() => _imagePath = null);
      return;
    }

    final ImageSource source = action == _PickAction.camera
        ? ImageSource.camera
        : ImageSource.gallery;

    if (source == ImageSource.camera) {
      final PermissionStatus status = await Permission.camera.request();
      if (!status.isGranted) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Camera permission required'),
            backgroundColor: AppTheme.error,
          ),
        );
        return;
      }
    }

    final XFile? picked = await _picker.pickImage(
      source: source,
      maxWidth: 1600,
      imageQuality: 85,
    );
    if (picked == null || !mounted) return;

    final String? saved = await _persistImage(picked);
    if (saved == null || !mounted) return;
    setState(() => _imagePath = saved);
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _savingStatus = '';
    });

    final String address = _addressCtrl.text.trim();
    double? lat = _latitude;
    double? lng = _longitude;
    bool addressChanged = true;
    if (_isEditing && widget.review!.address.trim() == address) {
      addressChanged = false;
    }
    bool geocoded = false;
    bool geocodeFailed = false;

    if (address.isNotEmpty && (addressChanged || lat == null)) {
      setState(() => _savingStatus = 'Looking up location...');
      final GeoCoords? coords = await GeocodingService.geocode(address);
      if (!mounted) return;
      if (coords != null) {
        lat = coords.latitude;
        lng = coords.longitude;
        geocoded = true;
      } else {
        geocodeFailed = true;
      }
    }

    setState(() => _savingStatus = 'Saving...');

    bool ok;
    if (_isEditing) {
      ok = ReviewService.updateReview(
        widget.review!.id,
        title: _titleCtrl.text,
        restaurant: _restaurantCtrl.text,
        rating: _rating,
        description: _descriptionCtrl.text,
        category: _categoryKey,
        address: _addressCtrl.text,
        imagePath: _imagePath,
        clearImage: _imagePath == null,
        latitude: lat,
        longitude: lng,
        clearLocation: address.isEmpty,
      );
    } else {
      final ReviewModel? added = ReviewService.addReview(
        title: _titleCtrl.text,
        restaurant: _restaurantCtrl.text,
        rating: _rating,
        description: _descriptionCtrl.text,
        category: _categoryKey,
        address: _addressCtrl.text,
        imagePath: _imagePath,
        latitude: lat,
        longitude: lng,
      );
      ok = added != null;
    }

    if (!mounted) return;
    setState(() {
      _saving = false;
      _savingStatus = '';
    });

    if (ok) {
      final String msg = !ok
          ? ''
          : geocoded
              ? (_isEditing ? 'Updated · pin placed on map' : 'Added · pin placed on map')
              : geocodeFailed
                  ? (_isEditing ? 'Updated · address not found, no pin' : 'Added · address not found, no pin')
                  : (_isEditing ? 'Review updated' : 'Review added');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(msg),
          backgroundColor: geocodeFailed ? AppTheme.textSecondary : AppTheme.primary,
        ),
      );
      Navigator.of(context).pop(true);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Save failed — please sign in again'),
          backgroundColor: AppTheme.error,
        ),
      );
    }
  }

  Future<void> _confirmDelete() async {
    final bool? ok = await showDialog<bool>(
      context: context,
      builder: (BuildContext ctx) {
        return AlertDialog(
          title: const Text('Delete review?'),
          content: const Text('This action cannot be undone.'),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              style: TextButton.styleFrom(foregroundColor: AppTheme.error),
              child: const Text('Delete'),
            ),
          ],
        );
      },
    );

    if (ok != true || !mounted) return;
    final bool deleted = ReviewService.deleteReview(widget.review!.id);
    if (!mounted) return;
    if (deleted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Review deleted'),
          backgroundColor: AppTheme.primary,
        ),
      );
      Navigator.of(context).pop(true);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not delete'),
          backgroundColor: AppTheme.error,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? 'Edit review' : 'Add review'),
        actions: <Widget>[
          if (_isEditing)
            IconButton(
              icon: const Icon(Icons.delete_outline),
              tooltip: 'Delete',
              onPressed: _saving ? null : _confirmDelete,
            ),
        ],
      ),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
            children: <Widget>[
              _imageArea(),
              const SizedBox(height: 16),
              TextFormField(
                controller: _restaurantCtrl,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                  labelText: 'Restaurant name *',
                  prefixIcon: Icon(Icons.storefront_outlined),
                ),
                validator: (String? v) {
                  if ((v ?? '').trim().isEmpty) return 'Enter restaurant name';
                  return null;
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _titleCtrl,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  labelText: 'Review title (optional)',
                  prefixIcon: Icon(Icons.title),
                ),
              ),
              const SizedBox(height: 16),
              _ratingPicker(),
              const SizedBox(height: 12),
              _categoryPicker(),
              const SizedBox(height: 12),
              TextFormField(
                controller: _addressCtrl,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                  labelText: 'Address',
                  prefixIcon: Icon(Icons.location_on_outlined),
                  helperText:
                      'Used to place a pin on the map. Include city/country for better results.',
                  helperMaxLines: 2,
                ),
              ),
              if (_isEditing && _latitude != null && _longitude != null)
                Padding(
                  padding: const EdgeInsets.only(top: 6, left: 4),
                  child: Row(
                    children: <Widget>[
                      const Icon(
                        Icons.place,
                        size: 14,
                        color: AppTheme.primary,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        'Pinned at ${_latitude!.toStringAsFixed(4)}, ${_longitude!.toStringAsFixed(4)}',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppTheme.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _descriptionCtrl,
                maxLines: 4,
                minLines: 3,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  labelText: 'Notes',
                  alignLabelWithHint: true,
                  hintText: 'Notes about the food, ambience, price...',
                ),
              ),
              const SizedBox(height: 24),
              ElevatedButton.icon(
                onPressed: _saving ? null : _save,
                icon: _saving
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          color: Colors.white,
                          strokeWidth: 2,
                        ),
                      )
                    : const Icon(Icons.check),
                label: Text(
                  _saving
                      ? (_savingStatus.isEmpty
                          ? 'Saving...'
                          : _savingStatus)
                      : (_isEditing ? 'Save changes' : 'Add review'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _imageArea() {
    final bool hasImage = _imagePath != null;
    return GestureDetector(
      onTap: _pickImage,
      child: Container(
        height: 200,
        decoration: BoxDecoration(
          color: Colors.grey.shade100,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: hasImage ? Colors.transparent : Colors.grey.shade300,
            width: 1.5,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: hasImage
            ? Stack(
                fit: StackFit.expand,
                children: <Widget>[
                  Image.file(File(_imagePath!), fit: BoxFit.cover),
                  Positioned(
                    right: 8,
                    bottom: 8,
                    child: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: const BoxDecoration(
                        color: Colors.black54,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.edit,
                        color: Colors.white,
                        size: 18,
                      ),
                    ),
                  ),
                ],
              )
            : Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: <Widget>[
                  Icon(
                    Icons.add_a_photo_outlined,
                    size: 40,
                    color: AppTheme.textSecondary.withValues(alpha: 0.7),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Add a food photo',
                    style: TextStyle(color: AppTheme.textSecondary),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Take a new one or pick from gallery',
                    style: TextStyle(
                      color: AppTheme.textSecondary,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
      ),
    );
  }

  Widget _ratingPicker() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Row(
        children: <Widget>[
          const Icon(
            Icons.star_outline_rounded,
            size: 22,
            color: AppTheme.textSecondary,
          ),
          const SizedBox(width: 8),
          const Text(
            'Rating',
            style: TextStyle(
              color: AppTheme.textPrimary,
              fontWeight: FontWeight.w600,
            ),
          ),
          const Spacer(),
          ...List<Widget>.generate(5, (int i) {
            final bool active = i < _rating;
            return InkWell(
              borderRadius: BorderRadius.circular(20),
              onTap: () => setState(() => _rating = i + 1),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 2),
                child: Icon(
                  active ? Icons.star_rounded : Icons.star_outline_rounded,
                  color: AppTheme.star,
                  size: 32,
                ),
              ),
            );
          }),
          const SizedBox(width: 8),
          SizedBox(
            width: 26,
            child: Text(
              '$_rating',
              textAlign: TextAlign.right,
              style: const TextStyle(
                fontWeight: FontWeight.w700,
                color: AppTheme.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _categoryPicker() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 4, vertical: 4),
          child: Row(
            children: <Widget>[
              Icon(
                Icons.category_outlined,
                size: 20,
                color: AppTheme.textSecondary,
              ),
              SizedBox(width: 8),
              Text(
                'Category',
                style: TextStyle(
                  color: AppTheme.textPrimary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: AppTheme.categories.map((AppCategory c) {
            final bool selected = _categoryKey == c.key;
            return ChoiceChip(
              avatar: Icon(
                c.icon,
                size: 16,
                color: selected ? c.color : AppTheme.textSecondary,
              ),
              label: Text(c.label),
              selected: selected,
              selectedColor: c.color.withValues(alpha: 0.2),
              labelStyle: TextStyle(
                color: selected ? c.color : AppTheme.textPrimary,
                fontWeight: selected ? FontWeight.w600 : FontWeight.normal,
              ),
              onSelected: (_) => setState(() => _categoryKey = c.key),
            );
          }).toList(),
        ),
      ],
    );
  }
}

enum _PickAction { camera, gallery, delete }
