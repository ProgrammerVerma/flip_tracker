import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:geolocator/geolocator.dart';
import 'package:sensors_plus/sensors_plus.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;
import 'package:intl/intl.dart';
import '../database/database_helper.dart';
import '../models/item.dart';
import '../models/category.dart';
import '../models/pickup_location.dart';

class AddEditItemScreen extends StatefulWidget {
  final Item? item;

  const AddEditItemScreen({super.key, this.item});

  @override
  State<AddEditItemScreen> createState() => _AddEditItemScreenState();
}

class _AddEditItemScreenState extends State<AddEditItemScreen> {
  final _formKey = GlobalKey<FormState>();

  final _nameController = TextEditingController();
  final _priceController = TextEditingController();
  final _dateController = TextEditingController();
  final _platformController = TextEditingController();
  final _notesController = TextEditingController();

  List<Category> _categories = [];
  int? _selectedCategoryId;
  String? _photoPath;
  double? _lat;
  double? _lng;
  bool _saving = false;
  bool _isShowingDialog = false;

  StreamSubscription? _accelSubscription;

  @override
  void initState() {
    super.initState();
    _loadCategories();
    _initShakeDetection();

    // If editing, pre-fill fields
    if (widget.item != null) {
      final item = widget.item!;
      _nameController.text = item.name;
      _priceController.text = item.buyPrice.toString();
      _dateController.text = item.buyDate;
      _platformController.text = item.buyPlatform;
      _notesController.text = item.notes ?? '';
      _selectedCategoryId = item.categoryId;
      _photoPath = item.photoPath;
      _lat = item.pickupLat;
      _lng = item.pickupLng;
    }
  }

  Future<void> _loadCategories() async {
    final cats = await DatabaseHelper.instance.getAllCategories();
    setState(() => _categories = cats);
  }

  void _initShakeDetection() {
    _accelSubscription = accelerometerEventStream().listen((event) async {
      if (event.x.abs() > 15 || event.y.abs() > 15 || event.z.abs() > 15) {
        if (_isShowingDialog || !mounted) return;
        _isShowingDialog = true;

        final shouldClear = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Clear Form?'),
            content: const Text('Are you sure you want to discard all entered data?'),
            backgroundColor: Colors.white,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Cancel', style: TextStyle(color: Color(0xFF64748B))),
              ),
              TextButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text('Discard', style: TextStyle(color: Colors.red)),
              ),
            ],
          ),
        );

        _isShowingDialog = false;

        if (shouldClear == true) {
          _formKey.currentState?.reset();
          _nameController.clear();
          _priceController.clear();
          _dateController.clear();
          _platformController.clear();
          _notesController.clear();
          setState(() {
            _photoPath = null;
            _lat = null;
            _lng = null;
            _selectedCategoryId = null;
          });
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Form cleared!')),
            );
          }
        }
      }
    });
  }

  @override
  void dispose() {
    _accelSubscription?.cancel();
    _nameController.dispose();
    _priceController.dispose();
    _dateController.dispose();
    _platformController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime.now(),
    );
    if (picked != null) {
      _dateController.text = DateFormat('yyyy-MM-dd').format(picked);
    }
  }

  Future<void> _takePicture() async {
    final picker = ImagePicker();
    final xfile = await picker.pickImage(
      source: ImageSource.camera,
      maxWidth: 800,
      imageQuality: 80,
    );
    if (xfile == null) return;

    // Copy to app documents directory so path persists
    final docsDir = await getApplicationDocumentsDirectory();
    final fileName = 'item_${DateTime.now().millisecondsSinceEpoch}.jpg';
    final savedPath = p.join(docsDir.path, fileName);
    await File(xfile.path).copy(savedPath);

    setState(() => _photoPath = savedPath);
  }

  Future<void> _captureLocation() async {
    LocationPermission perm = await Geolocator.checkPermission();
    if (perm == LocationPermission.denied) {
      perm = await Geolocator.requestPermission();
    }
    if (perm == LocationPermission.deniedForever ||
        perm == LocationPermission.denied) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Location permission denied. Cannot capture location.'),
          ),
        );
      }
      return;
    }

    try {
      final pos = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );
      setState(() {
        _lat = pos.latitude;
        _lng = pos.longitude;
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not get location: $e')),
        );
      }
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _saving = true);
    final db = DatabaseHelper.instance;
    final now = DateTime.now().toIso8601String();

    final item = Item(
      id: widget.item?.id,
      name: _nameController.text.trim(),
      categoryId: _selectedCategoryId!,
      buyPrice: double.parse(_priceController.text.trim()),
      buyDate: _dateController.text.trim(),
      buyPlatform: _platformController.text.trim(),
      photoPath: _photoPath,
      pickupLat: _lat,
      pickupLng: _lng,
      notes: _notesController.text.trim().isEmpty
          ? null
          : _notesController.text.trim(),
      status: widget.item?.status ?? 'active',
      createdAt: widget.item?.createdAt ?? now,
    );

    if (widget.item == null) {
      // Insert
      final newId = await db.insertItem(item);

      // Insert pickup location if coordinates captured
      if (_lat != null && _lng != null) {
        final loc = PickupLocation(
          itemId: newId,
          label: _nameController.text.trim(),
          lat: _lat!,
          lng: _lng!,
          createdAt: now,
        );
        await db.insertPickupLocation(loc);
      }
    } else {
      // Update
      await db.updateItem(item);

      // Update or insert pickup location
      if (_lat != null && _lng != null) {
        final existing =
            await db.getPickupLocationByItemId(widget.item!.id!);
        if (existing != null) {
          existing.lat = _lat!;
          existing.lng = _lng!;
          await db.updatePickupLocation(existing);
        } else {
          final loc = PickupLocation(
            itemId: widget.item!.id!,
            label: _nameController.text.trim(),
            lat: _lat!,
            lng: _lng!,
            createdAt: now,
          );
          await db.insertPickupLocation(loc);
        }
      }
    }

    setState(() => _saving = false);
    if (mounted) Navigator.pop(context);
  }

  InputDecoration _buildInputDecoration(String label, IconData icon) {
    return InputDecoration(
      labelText: label,
      prefixIcon: Icon(icon, color: const Color(0xFF10B981)),
      filled: true,
      fillColor: Colors.white,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: Color(0xFFE2E8F0), width: 1),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: Color(0xFF10B981), width: 2),
      ),
      labelStyle: const TextStyle(color: Color(0xFF64748B)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.item != null;

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: Text(isEdit ? 'Edit Item' : 'Add Item'),
      ),
      body: _saving
          ? const Center(child: CircularProgressIndicator(color: Color(0xFF10B981)))
          : SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Shake hint
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      decoration: BoxDecoration(
                        color: const Color(0xFF10B981).withOpacity(0.1),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Row(
                        children: [
                          Icon(Icons.vibration, size: 20, color: Color(0xFF10B981)),
                          SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              'Shake the device to clear the form',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: Color(0xFF10B981),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),

                    // Item name
                    TextFormField(
                      controller: _nameController,
                      decoration: _buildInputDecoration('Item Name *', Icons.label_outline),
                      validator: (val) {
                        if (val == null || val.trim().isEmpty) {
                          return 'Item name is required';
                        }
                        if (val.trim().length < 2) {
                          return 'Name must be at least 2 characters';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),

                    // Buy price
                    TextFormField(
                      controller: _priceController,
                      decoration: _buildInputDecoration('Buy Price (\$) *', Icons.attach_money),
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      validator: (val) {
                        if (val == null || val.trim().isEmpty) {
                          return 'Buy price is required';
                        }
                        final d = double.tryParse(val.trim());
                        if (d == null || d <= 0) {
                          return 'Enter a valid price greater than 0';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),

                    // Buy date
                    TextFormField(
                      controller: _dateController,
                      readOnly: true,
                      decoration: _buildInputDecoration('Buy Date *', Icons.calendar_today),
                      onTap: _pickDate,
                      validator: (val) {
                        if (val == null || val.trim().isEmpty) {
                          return 'Buy date is required';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),

                    // Platform
                    TextFormField(
                      controller: _platformController,
                      decoration: _buildInputDecoration('Platform *', Icons.storefront),
                      validator: (val) {
                        if (val == null || val.trim().isEmpty) {
                          return 'Platform is required';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),

                    // Category dropdown
                    DropdownButtonFormField<int>(
                      initialValue: _selectedCategoryId,
                      dropdownColor: Colors.white,
                      decoration: _buildInputDecoration('Category *', Icons.category),
                      items: _categories.map((cat) {
                        return DropdownMenuItem<int>(
                          value: cat.id,
                          child: Text('${cat.icon} ${cat.name}'),
                        );
                      }).toList(),
                      onChanged: (val) =>
                          setState(() => _selectedCategoryId = val),
                      validator: (val) {
                        if (val == null) return 'Please select a category';
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),

                    // Notes
                    TextFormField(
                      controller: _notesController,
                      decoration: _buildInputDecoration('Notes (optional)', Icons.notes),
                      maxLines: 3,
                    ),
                    const SizedBox(height: 28),

                    // Camera button
                    const Text(
                      'Item Photo',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 16,
                        color: Color(0xFF0F172A),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        ElevatedButton.icon(
                          onPressed: _takePicture,
                          icon: const Icon(Icons.camera_alt_outlined),
                          label: const Text('Take Photo'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.white,
                            foregroundColor: const Color(0xFF0F172A),
                            elevation: 0,
                            side: const BorderSide(color: Color(0xFFE2E8F0)),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                          ),
                        ),
                        const SizedBox(width: 16),
                        if (_photoPath != null)
                          ClipRRect(
                            borderRadius: BorderRadius.circular(12),
                            child: Image.file(
                              File(_photoPath!),
                              width: 60,
                              height: 60,
                              fit: BoxFit.cover,
                              errorBuilder: (context, error, stackTrace) =>
                                  const Icon(Icons.broken_image, color: Color(0xFF94A3B8)),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 28),

                    // Location button
                    const Text(
                      'Pickup Location',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 16,
                        color: Color(0xFF0F172A),
                      ),
                    ),
                    const SizedBox(height: 12),
                    ElevatedButton.icon(
                      onPressed: _captureLocation,
                      icon: const Icon(Icons.location_on_outlined),
                      label: const Text('Capture Location'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.white,
                        foregroundColor: const Color(0xFF0F172A),
                        elevation: 0,
                        side: const BorderSide(color: Color(0xFFE2E8F0)),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      ),
                    ),
                    if (_lat != null && _lng != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 12),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.check_circle_rounded,
                              color: Color(0xFF10B981),
                              size: 20,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              'Location captured ✓ (${_lat!.toStringAsFixed(4)}, ${_lng!.toStringAsFixed(4)})',
                              style: const TextStyle(color: Color(0xFF10B981), fontWeight: FontWeight.w600),
                            ),
                          ],
                        ),
                      ),
                    const SizedBox(height: 40),

                    // Save button
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: _save,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF10B981),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          elevation: 4,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                        child: Text(
                          isEdit ? 'UPDATE ITEM' : 'SAVE ITEM',
                          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, letterSpacing: 0.5),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}
