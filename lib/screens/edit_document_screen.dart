
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:cross_file/cross_file.dart';
import 'package:image_cropper/image_cropper.dart';

import '../app_theme.dart';

class EditDocumentScreen extends StatefulWidget {
  final List<XFile> images;

  const EditDocumentScreen({
    super.key,
    required this.images,
  });

  @override
  State<EditDocumentScreen> createState() =>
      _EditDocumentScreenState();
}

class _EditDocumentScreenState extends State<EditDocumentScreen> {
  late List<XFile> images;

  int selectedIndex = 0;
  int selectedFilter = 0;

  double brightness = 0;
  double contrast = 1;

  final List<String> filterNames = [
    'Original',
    'Grayscale',
    'Black & White',
    'Sepia',
  ];

  @override
  void initState() {
    super.initState();
    images = List<XFile>.from(widget.images);
  }

  ColorFilter get currentFilter {
    if (selectedFilter == 1) {
      return const ColorFilter.matrix([
        0.2126, 0.7152, 0.0722, 0, 0,
        0.2126, 0.7152, 0.0722, 0, 0,
        0.2126, 0.7152, 0.0722, 0, 0,
        0, 0, 0, 1, 0,
      ]);
    }

    if (selectedFilter == 2) {
      return const ColorFilter.matrix([
        0.299, 0.587, 0.114, 0, 0,
        0.299, 0.587, 0.114, 0, 0,
        0.299, 0.587, 0.114, 0, 0,
        0, 0, 0, 1, 0,
      ]);
    }

    if (selectedFilter == 3) {
      return const ColorFilter.matrix([
        0.393, 0.769, 0.189, 0, 0,
        0.349, 0.686, 0.168, 0, 0,
        0.272, 0.534, 0.131, 0, 0,
        0, 0, 0, 1, 0,
      ]);
    }

    return ColorFilter.matrix([
      contrast, 0, 0, 0, brightness,
      0, contrast, 0, 0, brightness,
      0, 0, contrast, 0, brightness,
      0, 0, 0, 1, 0,
    ]);
  }

  Future<void> cropImage() async {
    try {
      final CroppedFile? croppedFile =
      await ImageCropper().cropImage(
        sourcePath: images[selectedIndex].path,
        uiSettings: [
          AndroidUiSettings(
            toolbarTitle: 'Crop Document',
            toolbarColor: AppColors.navy,
            toolbarWidgetColor: Colors.white,
            activeControlsWidgetColor: AppColors.blue,
            lockAspectRatio: false,
            hideBottomControls: false,
          ),
          IOSUiSettings(
            title: 'Crop Document',
          ),
        ],
      );

      if (croppedFile != null && mounted) {
        setState(() {
          images[selectedIndex] = XFile(croppedFile.path);
        });
      }
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Crop error: $e')),
      );
    }
  }

  void deleteImage() {
    if (images.length == 1) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('At least one page is required'),
        ),
      );
      return;
    }

    setState(() {
      images.removeAt(selectedIndex);

      if (selectedIndex >= images.length) {
        selectedIndex = images.length - 1;
      }

      selectedFilter = 0;
      brightness = 0;
      contrast = 1;
    });
  }

  void continueEditing() {
    Navigator.pop(
      context,
      List<XFile>.from(images),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F8FC),
      appBar: AppBar(
        backgroundColor: AppColors.navy,
        foregroundColor: Colors.white,
        title: const Text(
          'Edit Document',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            onPressed: deleteImage,
            icon: const Icon(Icons.delete_outline),
            tooltip: 'Delete Page',
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(15),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Page ${selectedIndex + 1} of ${images.length}',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF123B68),
                  ),
                ),
                Text(
                  '${images.length} Pages Selected',
                  style: const TextStyle(
                    color: Colors.grey,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),

          Expanded(
            child: Container(
              width: double.infinity,
              margin: const EdgeInsets.symmetric(horizontal: 15),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(15),
                border: Border.all(color: const Color(0xFFDCE7F2)),
              ),
              clipBehavior: Clip.antiAlias,
              child: ColorFiltered(
                colorFilter: currentFilter,
                child: Image.file(
                  File(images[selectedIndex].path),
                  fit: BoxFit.contain,
                  width: double.infinity,
                  errorBuilder: (context, error, stackTrace) {
                    return const Center(
                      child: Text('Unable to display image'),
                    );
                  },
                ),
              ),
            ),
          ),

          const SizedBox(height: 12),

          SizedBox(
            height: 75,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              itemCount: images.length,
              itemBuilder: (context, index) {
                return GestureDetector(
                  onTap: () {
                    setState(() {
                      selectedIndex = index;
                      selectedFilter = 0;
                      brightness = 0;
                      contrast = 1;
                    });
                  },
                  child: Container(
                    width: 60,
                    margin: const EdgeInsets.only(right: 10),
                    decoration: BoxDecoration(
                      border: Border.all(
                        color: selectedIndex == index
                            ? AppColors.blue
                            : Colors.grey.shade300,
                        width: selectedIndex == index ? 3 : 1,
                      ),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: Image.file(
                      File(images[index].path),
                      fit: BoxFit.cover,
                    ),
                  ),
                );
              },
            ),
          ),

          Container(
            padding: const EdgeInsets.all(15),
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(
                top: Radius.circular(20),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: editButton(
                        icon: Icons.crop,
                        title: 'Crop / Rotate',
                        onTap: cropImage,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: editButton(
                        icon: Icons.tune,
                        title: 'Reset',
                        onTap: () {
                          setState(() {
                            selectedFilter = 0;
                            brightness = 0;
                            contrast = 1;
                          });
                        },
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 15),

                const Text(
                  'Filters',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF123B68),
                  ),
                ),

                const SizedBox(height: 10),

                SizedBox(
                  height: 38,
                  child: ListView.builder(
                    scrollDirection: Axis.horizontal,
                    itemCount: filterNames.length,
                    itemBuilder: (context, index) {
                      return Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: Text(filterNames[index]),
                          selected: selectedFilter == index,
                          selectedColor: const Color(0xFFE7F2FC),
                          onSelected: (_) {
                            setState(() {
                              selectedFilter = index;
                            });
                          },
                        ),
                      );
                    },
                  ),
                ),

                const SizedBox(height: 12),

                Row(
                  children: [
                    const Icon(
                      Icons.brightness_6_outlined,
                      color: Color(0xFF2878C8),
                    ),
                    const SizedBox(width: 8),
                    const SizedBox(
                      width: 85,
                      child: Text('Brightness'),
                    ),
                    Expanded(
                      child: Slider(
                        value: brightness,
                        min: -100,
                        max: 100,
                        onChanged: (value) {
                          setState(() {
                            brightness = value;
                            selectedFilter = 0;
                          });
                        },
                      ),
                    ),
                  ],
                ),

                Row(
                  children: [
                    const Icon(
                      Icons.contrast,
                      color: Color(0xFF2878C8),
                    ),
                    const SizedBox(width: 8),
                    const SizedBox(
                      width: 85,
                      child: Text('Contrast'),
                    ),
                    Expanded(
                      child: Slider(
                        value: contrast,
                        min: 0.5,
                        max: 1.5,
                        onChanged: (value) {
                          setState(() {
                            contrast = value;
                            selectedFilter = 0;
                          });
                        },
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 8),

                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: continueEditing,
                    icon: const Icon(Icons.arrow_forward),
                    label: const Text('Continue to Save & Share'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.blue,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.all(15),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget editButton({
    required IconData icon,
    required String title,
    required VoidCallback onTap,
  }) {
    return OutlinedButton.icon(
      onPressed: onTap,
      icon: Icon(icon),
      label: Text(title),
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.navy,
        side: const BorderSide(color: Color(0xFFDCE7F2)),
        padding: const EdgeInsets.symmetric(vertical: 12),
      ),
    );
  }
}
