import 'dart:convert';
import 'dart:io';

import 'package:cross_file/cross_file.dart';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../app_theme.dart';

class FilesScreen extends StatefulWidget {
  const FilesScreen({super.key});

  @override
  State<FilesScreen> createState() => _FilesScreenState();
}

class _FilesScreenState extends State<FilesScreen> {
  final TextEditingController searchController = TextEditingController();

  List<File> documents = [];

  bool isLoading = true;
  String searchQuery = '';
  String sortOption = 'Newest First';

  User? get currentUser => FirebaseAuth.instance.currentUser;

  CollectionReference<Map<String, dynamic>>? get historyCollection {
    final user = currentUser;

    if (user == null) return null;

    return FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .collection('scanHistory');
  }

  @override
  void initState() {
    super.initState();
    loadFiles();
  }

  String getHistoryDocumentId(File file) {
    return base64Url
        .encode(utf8.encode(file.path))
        .replaceAll('=', '');
  }

  Future<void> syncFileMetadata(List<File> files) async {
    final collection = historyCollection;

    if (collection == null) return;

    for (final file in files) {
      final fileName = getFileName(file);
      final fileSize = await file.length();
      final modifiedDate = await file.lastModified();

      await collection.doc(getHistoryDocumentId(file)).set({
        'fileName': fileName,
        'localPath': file.path,
        'fileSizeBytes': fileSize,
        'fileType': 'PDF',
        'savedAt': Timestamp.fromDate(modifiedDate),
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    }
  }

  Future<void> loadFiles() async {
    if (mounted) {
      setState(() {
        isLoading = true;
      });
    }

    String? syncError;

    try {
      final directory = await getApplicationDocumentsDirectory();

      final entities = directory.listSync();

      final pdfFiles = entities
          .whereType<File>()
          .where(
            (file) => file.path.toLowerCase().endsWith('.pdf'),
      )
          .toList();

      if (sortOption == 'Name A–Z') {
        pdfFiles.sort(
              (a, b) => getFileName(a)
              .toLowerCase()
              .compareTo(getFileName(b).toLowerCase()),
        );
      } else if (sortOption == 'Name Z–A') {
        pdfFiles.sort(
              (a, b) => getFileName(b)
              .toLowerCase()
              .compareTo(getFileName(a).toLowerCase()),
        );
      } else {
        pdfFiles.sort(
              (a, b) => b.lastModifiedSync().compareTo(
            a.lastModifiedSync(),
          ),
        );
      }

      try {
        await syncFileMetadata(pdfFiles);
      } catch (e) {
        syncError = 'Local files loaded, but Firebase history could not sync.';
      }

      if (!mounted) return;

      setState(() {
        documents = pdfFiles;
        isLoading = false;
      });

      if (syncError != null && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(syncError),
            backgroundColor: Colors.orange.shade800,
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;

      setState(() {
        isLoading = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Unable to load documents: $e'),
        ),
      );
    }
  }

  List<File> get filteredDocuments {
    return documents.where((file) {
      final fileName = getFileName(file);

      return fileName.toLowerCase().contains(
        searchQuery.toLowerCase(),
      );
    }).toList();
  }

  String getFileName(File file) {
    return file.path.split(Platform.pathSeparator).last;
  }

  String getFileSize(File file) {
    final bytes = file.lengthSync();

    if (bytes < 1024) {
      return '$bytes B';
    }

    if (bytes < 1024 * 1024) {
      return '${(bytes / 1024).toStringAsFixed(1)} KB';
    }

    return '${(bytes / (1024 * 1024)).toStringAsFixed(2)} MB';
  }

  String getFormattedDate(File file) {
    final date = file.lastModifiedSync();

    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');
    final year = date.year;

    return '$day/$month/$year';
  }

  Future<void> shareDocument(File file) async {
    try {
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(file.path)],
          text: 'Document shared from DocuScan',
          subject: getFileName(file),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Unable to share document: $e'),
        ),
      );
    }
  }

  Future<void> deleteDocument(File file) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
          title: const Text(
            'Delete Document?',
            style: TextStyle(
              color: AppColors.navy,
              fontWeight: FontWeight.bold,
            ),
          ),
          content: Text(
            'Are you sure you want to delete ${getFileName(file)}?',
            style: const TextStyle(
              color: AppColors.grey,
              height: 1.5,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, false);
              },
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, true);
              },
              child: const Text(
                'Delete',
                style: TextStyle(
                  color: Colors.red,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        );
      },
    );

    if (confirm != true) return;

    try {
      await file.delete();

      bool historyDeleted = true;

      try {
        await historyCollection
            ?.doc(getHistoryDocumentId(file))
            .delete();
      } catch (e) {
        historyDeleted = false;
      }

      if (!mounted) return;

      setState(() {
        documents.removeWhere(
              (document) => document.path == file.path,
        );
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            historyDeleted
                ? 'Document deleted successfully'
                : 'PDF deleted locally. Firebase history could not be updated.',
          ),
          backgroundColor:
          historyDeleted ? AppColors.navy : Colors.orange.shade800,
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Unable to delete document: $e'),
        ),
      );
    }
  }

  void clearSearch() {
    searchController.clear();

    setState(() {
      searchQuery = '';
    });
  }

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final files = filteredDocuments;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        scrolledUnderElevation: 0,
        automaticallyImplyLeading: false,
        title: const Text(
          'My Files',
          style: TextStyle(
            color: AppColors.navy,
            fontSize: 23,
            fontWeight: FontWeight.bold,
          ),
        ),
        actions: [
          IconButton(
            onPressed: loadFiles,
            tooltip: 'Refresh',
            icon: const Icon(
              Icons.refresh_rounded,
              color: AppColors.navy,
            ),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 15),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Your scanned documents, all in one place.',
                style: TextStyle(
                  fontSize: 13,
                  color: AppColors.grey,
                ),
              ),
              const SizedBox(height: 22),
              Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(15),
                  border: Border.all(
                    color: const Color(0xFFE5ECF3),
                  ),
                ),
                child: TextField(
                  controller: searchController,
                  onChanged: (value) {
                    setState(() {
                      searchQuery = value;
                    });
                  },
                  decoration: InputDecoration(
                    hintText: 'Search documents...',
                    hintStyle: const TextStyle(
                      color: Colors.grey,
                      fontSize: 14,
                    ),
                    prefixIcon: const Icon(
                      Icons.search_rounded,
                      color: AppColors.blue,
                    ),
                    suffixIcon: searchQuery.isNotEmpty
                        ? IconButton(
                      onPressed: clearSearch,
                      icon: const Icon(
                        Icons.close_rounded,
                        color: AppColors.grey,
                      ),
                    )
                        : null,
                    border: InputBorder.none,
                    contentPadding: const EdgeInsets.symmetric(
                      vertical: 16,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 25),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Your Documents',
                        style: TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.bold,
                          color: AppColors.navy,
                        ),
                      ),
                      SizedBox(height: 5),
                      Text(
                        'Manage your saved PDF files',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppColors.grey,
                        ),
                      ),
                    ],
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.lightBlue,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      '${files.length} Files',
                      style: const TextStyle(
                        color: AppColors.blue,
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 17),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'All Files',
                    style: TextStyle(
                      color: AppColors.navy,
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                    ),
                  ),
                  DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      value: sortOption,
                      icon: const Icon(
                        Icons.keyboard_arrow_down_rounded,
                        color: AppColors.blue,
                      ),
                      style: const TextStyle(
                        color: AppColors.navy,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                      items: const [
                        DropdownMenuItem(
                          value: 'Newest First',
                          child: Text('Newest First'),
                        ),
                        DropdownMenuItem(
                          value: 'Name A–Z',
                          child: Text('Name A–Z'),
                        ),
                        DropdownMenuItem(
                          value: 'Name Z–A',
                          child: Text('Name Z–A'),
                        ),
                      ],
                      onChanged: (value) {
                        if (value != null) {
                          setState(() {
                            sortOption = value;
                          });
                          loadFiles();
                        }
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Expanded(
                child: isLoading
                    ? const Center(
                  child: CircularProgressIndicator(
                    color: AppColors.blue,
                  ),
                )
                    : files.isEmpty
                    ? _buildEmptyState()
                    : RefreshIndicator(
                  color: AppColors.blue,
                  onRefresh: loadFiles,
                  child: ListView.separated(
                    physics:
                    const AlwaysScrollableScrollPhysics(),
                    itemCount: files.length,
                    separatorBuilder: (context, index) =>
                    const SizedBox(height: 12),
                    itemBuilder: (context, index) {
                      return _buildFileCard(files[index]);
                    },
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    final isSearching = searchQuery.isNotEmpty;

    return Center(
      child: SingleChildScrollView(
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(
            horizontal: 22,
            vertical: 35,
          ),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(
              color: const Color(0xFFE7EDF4),
            ),
          ),
          child: Column(
            children: [
              Container(
                height: 85,
                width: 85,
                decoration: BoxDecoration(
                  color: AppColors.lightBlue,
                  borderRadius: BorderRadius.circular(25),
                ),
                child: Icon(
                  isSearching
                      ? Icons.search_off_rounded
                      : Icons.folder_open_rounded,
                  size: 42,
                  color: AppColors.blue,
                ),
              ),
              const SizedBox(height: 20),
              Text(
                isSearching
                    ? 'No Matching Documents'
                    : 'No Documents Yet',
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                  color: AppColors.navy,
                ),
              ),
              const SizedBox(height: 9),
              Text(
                isSearching
                    ? 'Try searching with a different file name.'
                    : 'Your saved PDF documents will appear here. Scan and save a document to get started.',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 13,
                  height: 1.6,
                  color: AppColors.grey,
                ),
              ),
              if (isSearching) ...[
                const SizedBox(height: 18),
                OutlinedButton(
                  onPressed: clearSearch,
                  child: const Text('Clear Search'),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFileCard(File file) {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(
          color: const Color(0xFFE8EEF5),
        ),
      ),
      child: Row(
        children: [
          Container(
            height: 53,
            width: 53,
            decoration: BoxDecoration(
              color: const Color(0xFFFFEEEE),
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(
              Icons.picture_as_pdf_rounded,
              color: Color(0xFFD9534F),
              size: 29,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  getFileName(file),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.navy,
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'PDF  •  ${getFileSize(file)}',
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.grey,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Saved: ${getFormattedDate(file)}',
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.grey,
                  ),
                ),
              ],
            ),
          ),
          PopupMenuButton<String>(
            icon: const Icon(
              Icons.more_vert_rounded,
              color: AppColors.grey,
            ),
            onSelected: (value) {
              if (value == 'share') {
                shareDocument(file);
              } else if (value == 'delete') {
                deleteDocument(file);
              }
            },
            itemBuilder: (context) => const [
              PopupMenuItem(
                value: 'share',
                child: Row(
                  children: [
                    Icon(
                      Icons.share_outlined,
                      size: 19,
                    ),
                    SizedBox(width: 10),
                    Text('Share'),
                  ],
                ),
              ),
              PopupMenuItem(
                value: 'delete',
                child: Row(
                  children: [
                    Icon(
                      Icons.delete_outline_rounded,
                      color: Colors.red,
                      size: 19,
                    ),
                    SizedBox(width: 10),
                    Text('Delete'),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}