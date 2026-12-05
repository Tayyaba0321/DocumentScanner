
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../app_theme.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool notifications = true;
  bool darkMode = false;
  String selectedLanguage = 'English';

  bool isLoading = true;
  bool isSaving = false;

  final FirebaseFirestore firestore = FirebaseFirestore.instance;

  DocumentReference<Map<String, dynamic>>? get userDocument {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) return null;

    return firestore.collection('users').doc(user.uid);
  }

  @override
  void initState() {
    super.initState();
    loadSettings();
  }

  Future<void> loadSettings() async {
    try {
      final document = userDocument;

      if (document == null) {
        if (mounted) {
          setState(() {
            isLoading = false;
          });
        }
        return;
      }

      final snapshot = await document.get();

      if (snapshot.exists) {
        final data = snapshot.data();
        final settings =
        data?['settings'] as Map<String, dynamic>?;

        if (settings != null && mounted) {
          setState(() {
            notifications = settings['notifications'] ?? true;
            darkMode = settings['darkMode'] ?? false;
            selectedLanguage = settings['language'] ?? 'English';
          });
        }
      }
    } catch (e) {
      if (mounted) {
        showMessage('Unable to load settings. Please try again.');
      }
    } finally {
      if (mounted) {
        setState(() {
          isLoading = false;
        });
      }
    }
  }

  Future<bool> saveSetting(String field, dynamic value) async {
    final document = userDocument;

    if (document == null) {
      showMessage('Please login to save your settings.');
      return false;
    }

    setState(() {
      isSaving = true;
    });

    try {
      await document.set(
        {
          'settings.$field': value,
          'updatedAt': FieldValue.serverTimestamp(),
        },
        SetOptions(merge: true),
      );

      if (mounted) {
        showMessage('Settings saved successfully.');
      }

      return true;
    } on FirebaseException catch (e) {
      if (mounted) {
        showMessage('Unable to save settings: ${e.message ?? 'Please try again.'}');
      }
      return false;
    } catch (e) {
      if (mounted) {
        showMessage('Something went wrong while saving settings.');
      }
      return false;
    } finally {
      if (mounted) {
        setState(() {
          isSaving = false;
        });
      }
    }
  }

  void showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> updateNotification(bool value) async {
    final previousValue = notifications;

    setState(() {
      notifications = value;
    });

    final success = await saveSetting('notifications', value);

    if (!success && mounted) {
      setState(() {
        notifications = previousValue;
      });
    }
  }

  Future<void> updateDarkMode(bool value) async {
    final previousValue = darkMode;

    setState(() {
      darkMode = value;
    });

    final success = await saveSetting('darkMode', value);

    if (!success && mounted) {
      setState(() {
        darkMode = previousValue;
      });
    }
  }

  Future<void> showLanguageDialog() async {
    String temporaryLanguage = selectedLanguage;

    final result = await showDialog<String>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
              title: const Text(
                'Select Language',
                style: TextStyle(
                  color: AppColors.navy,
                  fontWeight: FontWeight.bold,
                ),
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  RadioListTile<String>(
                    value: 'English',
                    groupValue: temporaryLanguage,
                    activeColor: AppColors.blue,
                    title: const Text('English'),
                    onChanged: (value) {
                      if (value == null) return;

                      setDialogState(() {
                        temporaryLanguage = value;
                      });
                    },
                  ),
                  RadioListTile<String>(
                    value: 'Urdu',
                    groupValue: temporaryLanguage,
                    activeColor: AppColors.blue,
                    title: const Text('Urdu'),
                    onChanged: (value) {
                      if (value == null) return;

                      setDialogState(() {
                        temporaryLanguage = value;
                      });
                    },
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () {
                    Navigator.pop(dialogContext);
                  },
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  onPressed: () {
                    Navigator.pop(
                      dialogContext,
                      temporaryLanguage,
                    );
                  },
                  child: const Text('Done'),
                ),
              ],
            );
          },
        );
      },
    );

    if (result == null || result == selectedLanguage) return;

    final previousLanguage = selectedLanguage;

    setState(() {
      selectedLanguage = result;
    });

    final success = await saveSetting('language', result);

    if (!success && mounted) {
      setState(() {
        selectedLanguage = previousLanguage;
      });
    }
  }

  void showAboutApp() {
    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: AppColors.lightBlue,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: const Icon(
                  Icons.document_scanner_rounded,
                  size: 45,
                  color: AppColors.blue,
                ),
              ),
              const SizedBox(height: 15),
              const Text(
                'DocuScan',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: AppColors.navy,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Your smart document scanning companion. '
                    'Scan, organize, and save your documents '
                    'in PDF format.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.grey,
                  height: 1.5,
                  fontSize: 13,
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                'Version 1.0.0',
                style: TextStyle(
                  color: AppColors.blue,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Close'),
            ),
          ],
        );
      },
    );
  }

  void showPrivacyInfo() {
    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: const Text(
            'Privacy Information',
            style: TextStyle(
              color: AppColors.navy,
              fontWeight: FontWeight.bold,
            ),
          ),
          content: const Text(
            'Your account information and preferences are stored '
                'in Firebase Firestore. Scanned PDF files are currently '
                'stored locally on your device. They are not uploaded '
                'to cloud storage.',
            style: TextStyle(
              height: 1.6,
              fontSize: 13,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Close'),
            ),
          ],
        );
      },
    );
  }

  Widget sectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 13, top: 9),
      child: Text(
        title.toUpperCase(),
        style: const TextStyle(
          color: AppColors.grey,
          fontSize: 12,
          fontWeight: FontWeight.bold,
          letterSpacing: 1,
        ),
      ),
    );
  }

  Widget settingsTile({
    required IconData icon,
    required String title,
    required String subtitle,
    Widget? trailing,
    VoidCallback? onTap,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 11),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: const Color(0xFFE9EEF5),
        ),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 6,
        ),
        onTap: onTap,
        leading: Container(
          width: 43,
          height: 43,
          decoration: BoxDecoration(
            color: AppColors.lightBlue,
            borderRadius: BorderRadius.circular(13),
          ),
          child: Icon(
            icon,
            color: AppColors.blue,
            size: 22,
          ),
        ),
        title: Text(
          title,
          style: const TextStyle(
            fontWeight: FontWeight.w600,
            fontSize: 14,
            color: AppColors.navy,
          ),
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Text(
            subtitle,
            style: const TextStyle(
              fontSize: 11,
              color: Colors.grey,
            ),
          ),
        ),
        trailing: trailing ??
            const Icon(
              Icons.arrow_forward_ios_rounded,
              size: 15,
              color: Colors.grey,
            ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        automaticallyImplyLeading: false,
        backgroundColor: AppColors.navy,
        foregroundColor: Colors.white,
        elevation: 0,
        title: const Text(
          'Settings',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: [
          if (isSaving)
            const Padding(
              padding: EdgeInsets.only(right: 18),
              child: Center(
                child: SizedBox(
                  height: 19,
                  width: 19,
                  child: CircularProgressIndicator(
                    color: Colors.white,
                    strokeWidth: 2,
                  ),
                ),
              ),
            ),
        ],
      ),
      body: isLoading
          ? const Center(
        child: CircularProgressIndicator(
          color: AppColors.blue,
        ),
      )
          : ListView(
        padding: const EdgeInsets.all(18),
        children: [
          Container(
            padding: const EdgeInsets.all(19),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [
                  Color(0xFF123B68),
                  Color(0xFF2878C8),
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              children: [
                Container(
                  width: 54,
                  height: 54,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: const Icon(
                    Icons.document_scanner_rounded,
                    color: Colors.white,
                    size: 29,
                  ),
                ),
                const SizedBox(width: 14),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'DocuScan',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 19,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      SizedBox(height: 5),
                      Text(
                        'Personalize your app experience',
                        style: TextStyle(
                          color: Colors.white70,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(
                  Icons.settings_rounded,
                  color: Colors.white70,
                  size: 27,
                ),
              ],
            ),
          ),

          const SizedBox(height: 25),

          sectionTitle('Preferences'),

          settingsTile(
            icon: Icons.notifications_outlined,
            title: 'Notifications',
            subtitle: notifications
                ? 'Notifications preference is enabled'
                : 'Notifications preference is disabled',
            trailing: Switch(
              value: notifications,
              activeThumbColor: AppColors.blue,
              onChanged: isSaving ? null : updateNotification,
            ),
          ),

          settingsTile(
            icon: Icons.dark_mode_outlined,
            title: 'Dark Mode',
            subtitle: darkMode
                ? 'Dark appearance preference selected'
                : 'Light appearance preference selected',
            trailing: Switch(
              value: darkMode,
              activeThumbColor: AppColors.blue,
              onChanged: isSaving ? null : updateDarkMode,
            ),
          ),

          settingsTile(
            icon: Icons.language_rounded,
            title: 'Language',
            subtitle: selectedLanguage,
            onTap: isSaving ? null : showLanguageDialog,
          ),

          const SizedBox(height: 17),

          sectionTitle('Application'),

          settingsTile(
            icon: Icons.info_outline_rounded,
            title: 'About DocuScan',
            subtitle: 'Application information and version',
            onTap: showAboutApp,
          ),

          settingsTile(
            icon: Icons.privacy_tip_outlined,
            title: 'Privacy',
            subtitle: 'Learn how your documents are handled',
            onTap: showPrivacyInfo,
          ),

          const SizedBox(height: 25),

          Center(
            child: Column(
              children: [
                const Icon(
                  Icons.document_scanner_rounded,
                  color: AppColors.blue,
                  size: 27,
                ),
                const SizedBox(height: 7),
                const Text(
                  'DocuScan',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: AppColors.navy,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Version 1.0.0',
                  style: TextStyle(
                    color: AppColors.grey,
                    fontSize: 11,
                  ),
                ),
                const SizedBox(height: 5),
                const Text(
                  'Made for smarter document management',
                  style: TextStyle(
                    color: Colors.grey,
                    fontSize: 10,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 20),
        ],
      ),
    );
  }
}
