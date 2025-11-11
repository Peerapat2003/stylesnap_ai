import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show debugPrint;
import 'package:image_picker/image_picker.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:stylesnap_ai/screens/home_screen.dart';
import '../../services/tflite_service.dart';
// ...existing code...

class ScanScreen extends StatefulWidget {
  const ScanScreen({super.key});
  @override
  State<ScanScreen> createState() => _ScanScreenState();
}

class _ScanScreenState extends State<ScanScreen> {
  final _service = TFLiteService();
  File? _image;
  Map<String, dynamic>? _result;
  bool _loading = false;
  // explicit bucket used by the Save button (for debugging/targeting)
  static const String _explicitBucket =
      'gs://stylesnap-ai-cc2c1.firebasestorage.app';

  @override
  void initState() {
    super.initState();
    // Start loading model (log any errors)
    _service
        .loadModel()
        .then((_) {
          debugPrint('ScanScreen: Model preloaded');
          // model loaded; ready to scan. (UI will show shutter and gallery buttons)
        })
        .catchError((e, st) {
          debugPrint('ScanScreen: Error preloading model: $e');
          debugPrint(st.toString());
        });
    // Ensure we're signed in (anonymous) so storage writes allowed for authenticated users
    _ensureSignedIn();
    // Log Firebase app options and current auth user to help diagnose upload failures
    Future.microtask(() {
      try {
        final app = Firebase.app();
        final opts = app.options;
        debugPrint(
          'ScanScreen: Firebase.app name=${app.name} projectId=${opts.projectId} storageBucket=${opts.storageBucket}',
        );
        final user = FirebaseAuth.instance.currentUser;
        debugPrint(
          'ScanScreen: currentUser at init: ${user == null ? 'null' : user.uid}',
        );
      } catch (e, st) {
        debugPrint('ScanScreen: error reading Firebase.app/options: $e');
        debugPrint(st.toString());
      }
    });
  }

  Future<bool> _ensureSignedIn() async {
    try {
      final auth = FirebaseAuth.instance;
      final user = auth.currentUser;
      if (user != null) {
        debugPrint('ScanScreen: already signed in uid=${user.uid}');
        return true;
      }
      debugPrint('ScanScreen: signing in anonymously');
      final cred = await auth.signInAnonymously();
      debugPrint('ScanScreen: anonymous sign-in success uid=${cred.user?.uid}');
      return true;
    } catch (e, st) {
      debugPrint('ScanScreen: anonymous sign-in failed: $e');
      debugPrint(st.toString());
      return false;
    }
  }

  // Simple descriptions for common style labels. Add or override as needed.
  final Map<String, String> _styleDescriptions = {
    'Business Casual':
        'การแต่งตัวที่ผสมผสานความเป็นทางการและความสบาย เหมาะกับออฟฟิศที่ไม่เข้มงวด',
    'Casual':
        'ลุคสบาย ๆ ใส่ได้ทุกวัน มักเลือกผ้าที่สบายและเป็นมิตรกับการใช้งาน',
    'Sport':
        'เสื้อผ้าที่เน้นความคล่องตัวและการเคลื่อนไหว เหมาะกับกิจกรรมทางร่างกาย',
    'Streetwear': 'แฟชั่นสตรีทที่โดดเด่น มีลวดลายและการมิกซ์ซ้ำอย่างสร้างสรรค์',
    'Vintage': 'สไตล์ย้อนยุค ผสมผสานชิ้นงานที่ได้แรงบันดาลใจจากอดีต',
  };

  // (previously had a dialog-based scan action; new flow is full-screen shutter UI)

  Future<void> _pickImage(ImageSource src) async {
    final picked = await ImagePicker().pickImage(source: src);
    if (picked == null) return;
    setState(() {
      _image = File(picked.path);
      _loading = true;
    });

    try {
      debugPrint('ScanScreen: Calling predict for ${_image!.path}');
      final res = await _service.predict(_image!);
      debugPrint('ScanScreen: Predict returned: $res');

      debugPrint('ScanScreen: Uploading image to Firebase');
      final uploadedUrl = await _saveResultToFirebase(_image!, res);
      debugPrint('ScanScreen: Upload finished, url=$uploadedUrl');

      HomeScreen.lastImage = _image;
      HomeScreen.lastResult = res;
      if (mounted) {
        setState(() {
          _result = res;
        });
        // Show animated popup with result details
        _showResultPopup(res);
        if (uploadedUrl == null) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                'อัปโหลดล้มเหลว — แสดงผลเฉพาะเครื่อง (ยังไม่ได้บันทึกบนคลาวด์)',
              ),
            ),
          );
        } else {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(const SnackBar(content: Text('อัปโหลดรูปสำเร็จ')));
        }
      }
    } catch (e, st) {
      debugPrint('ScanScreen: Error during predict/save - $e');
      debugPrint(st.toString());
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error: ${e.toString()}')));
      }
    } finally {
      if (mounted) {
        setState(() {
          _loading = false;
        });
      }
    }
  }

  void _showResultPopup(Map<String, dynamic> res) {
    final label = res['label']?.toString() ?? 'Unknown';
    final confidence = (res['confidence'] is num)
        ? (res['confidence'] as num).toDouble()
        : 0.0;
    final desc = _styleDescriptions.entries
        .firstWhere(
          (e) => label.toLowerCase().contains(e.key.toLowerCase()),
          orElse: () =>
              const MapEntry('Unknown', 'ไม่พบคำอธิบายสำหรับสไตล์นี้'),
        )
        .value;

    showGeneralDialog(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Result',
      transitionDuration: const Duration(milliseconds: 300),
      pageBuilder: (ctx, anim1, anim2) {
        final theme = Theme.of(ctx);
        return Center(
          child: Material(
            color: Colors.transparent,
            child: Container(
              width: MediaQuery.of(context).size.width * 0.85,
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 22),
              decoration: BoxDecoration(
                color: theme.dialogTheme.backgroundColor ?? theme.colorScheme.surface,
                borderRadius: BorderRadius.circular(18),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.15),
                    blurRadius: 20,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // 🔹 ชื่อสไตล์
                  Text(
                    label,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.titleLarge?.copyWith(
                      color: theme.brightness == Brightness.dark
                          ? Colors.white
                          : theme.colorScheme.primary,
                      fontWeight: FontWeight.bold,
                      height: 1.3,
                    ),
                  ),
                  const SizedBox(height: 10),

                  // 🔹 คำอธิบาย
                  Text(
                    desc,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurface.withOpacity(0.9),
                      fontSize: 14.5,
                      height: 1.6,
                    ),
                  ),
                  const SizedBox(height: 14),

                  // 🔹 Confidence
                  Text(
                    'Confidence: ${(confidence * 100).toStringAsFixed(2)}%',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: theme.colorScheme.onSurface.withOpacity(0.9),
                      fontSize: 15,
                    ),
                  ),
                  const SizedBox(height: 18),

                  // 🔹 ปุ่ม
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => Navigator.of(context).pop(),
                          style: OutlinedButton.styleFrom(
                            side: BorderSide(
                              color: theme.colorScheme.primary,
                              width: 1.5,
                            ),
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: Text(
                            'Close',
                            style: theme.textTheme.labelLarge?.copyWith(
                              color: theme.colorScheme.primary,
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () async {
                            Navigator.of(context).pop();
                            if (_image == null) {
                              if (mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text('ไม่มีรูปภาพให้บันทึก', style: theme.textTheme.bodySmall),
                                  ),
                                );
                              }
                              return;
                            }
                            final resultMsg = await _saveImageToBucket(
                              _image!,
                              res,
                            );
                            if (resultMsg == null ||
                                resultMsg.startsWith('ERROR:')) {
                              if (mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text('บันทึกไม่สำเร็จ', style: theme.textTheme.bodySmall),
                                  ),
                                );
                              }
                            } else {
                              if (mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text('บันทึกผลลัพธ์สำเร็จ', style: theme.textTheme.bodySmall),
                                  ),
                                );
                              }
                            }
                          },
                          style: OutlinedButton.styleFrom(
                            side: BorderSide(
                              color: theme.colorScheme.primary,
                              width: 1.5,
                            ),
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: Text(
                            'Save',
                            style: theme.textTheme.labelLarge?.copyWith(
                              color: theme.colorScheme.primary,
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () async {
                            // Open feedback dialog on top of this result popup
                            await _showFeedbackDialog(label, confidence, res);
                          },
                          style: OutlinedButton.styleFrom(
                            side: BorderSide(
                              color: theme.colorScheme.primary,
                              width: 1.0,
                            ),
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: Text(
                            'Feedback',
                            style: theme.textTheme.labelLarge?.copyWith(
                              color: theme.colorScheme.primary,
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
      transitionBuilder: (ctx, anim1, anim2, child) {
        return ScaleTransition(
          scale: CurvedAnimation(parent: anim1, curve: Curves.easeOutBack),
          child: FadeTransition(opacity: anim1, child: child),
        );
      },
    );
  }

  // Returns the public download URL on success, or null on failure.
  Future<String?> _saveResultToFirebase(
    File image,
    Map<String, dynamic> result,
  ) async {
    try {
      debugPrint('ScanScreen: _saveResultToFirebase - starting upload');
      final storageRef = FirebaseStorage.instance.ref();
      final imgRef = storageRef.child(
        'scans/${DateTime.now().millisecondsSinceEpoch}.jpg',
      );

      final uploadTask = imgRef.putFile(image);
      // Wait for completion and get snapshot
      final snapshot = await uploadTask.whenComplete(() {});
      debugPrint(
        'ScanScreen: uploadTask state=${snapshot.state} bytesTransferred=${snapshot.bytesTransferred}',
      );

      // After upload complete, get download URL
      final url = await imgRef.getDownloadURL();
      debugPrint('ScanScreen: getDownloadURL succeeded: $url');

      final docRef = await FirebaseFirestore.instance.collection('scans').add({
        'label': result['label'],
        'confidence': result['confidence'],
        'imageUrl': url,
        'createdAt': FieldValue.serverTimestamp(),
      });
      debugPrint('ScanScreen: Firestore document added id=${docRef.id}');
      // Attach scan document id and image url back into result when possible
      try {
        result['scanDocId'] = docRef.id;
        result['imageUrl'] = url;
      } catch (_) {}
      return url;
    } on FirebaseException catch (e) {
      // Firebase-specific errors (storage rules, network, permission, etc.)
      debugPrint(
        'ScanScreen: FirebaseException during upload: code=${e.code} message=${e.message}',
      );
      // Don't rethrow - return null so caller can continue and show local result
      return null;
    } catch (e, st) {
      debugPrint('ScanScreen: Unknown error during upload: $e');
      debugPrint(st.toString());
      return null;
    }
  }

  // Uploads image to a specific storage bucket and writes Firestore document.
  // Returns the public download URL string on success, or an error message (starting with "ERROR:") on failure.
  Future<String?> _saveImageToBucket(
    File image,
    Map<String, dynamic> result,
  ) async {
    const bucketUrl = _explicitBucket;

    // Ensure we are signed in before attempting upload
    final signed = await _ensureSignedIn();
    if (!signed) {
      debugPrint(
        'ScanScreen: aborting upload because anonymous sign-in failed',
      );
      return 'ERROR: not signed in (anonymous sign-in failed)';
    }

    // Helper to write Firestore record. Returns the created DocumentReference.
    Future<DocumentReference> writeDoc(String url) async {
      final docRef = await FirebaseFirestore.instance.collection('scans').add({
        'label': result['label'],
        'confidence': result['confidence'],
        'imageUrl': url,
        'createdAt': FieldValue.serverTimestamp(),
      });
      return docRef;
    }

    try {
      debugPrint('ScanScreen: _saveImageToBucket attempting bucket $bucketUrl');
      final storage = FirebaseStorage.instanceFor(bucket: bucketUrl);
      final imgRef = storage.ref().child(
        'scans/${DateTime.now().millisecondsSinceEpoch}.jpg',
      );
      final uploadTask = imgRef.putFile(image);
      final snapshot = await uploadTask.whenComplete(() {});
      debugPrint(
        'ScanScreen: bucket upload state=${snapshot.state} bytesTransferred=${snapshot.bytesTransferred}',
      );
      final url = await imgRef.getDownloadURL();
      final docRef = await writeDoc(url);
      try {
        result['scanDocId'] = docRef.id;
        result['imageUrl'] = url;
      } catch (_) {}
      debugPrint('ScanScreen: saved doc for bucket image, id=${docRef.id} url=$url');
      return url;
    } on FirebaseException catch (e) {
      // If the bucket is invalid, permission denied, or network error, try a fallback to the default storage instance.
      debugPrint(
        'ScanScreen: FirebaseException for explicit bucket: code=${e.code} message=${e.message}',
      );
      // Attempt fallback to default storage (could be same project)
      try {
        debugPrint(
          'ScanScreen: attempting fallback upload to default storage instance',
        );
        final imgRef = FirebaseStorage.instance.ref().child(
          'scans/${DateTime.now().millisecondsSinceEpoch}.jpg',
        );
        final uploadTask = imgRef.putFile(image);
        final snapshot = await uploadTask.whenComplete(() {});
        debugPrint(
          'ScanScreen: fallback upload state=${snapshot.state} bytesTransferred=${snapshot.bytesTransferred}',
        );
        final url = await imgRef.getDownloadURL();
        await writeDoc(url);
        debugPrint('ScanScreen: saved doc for fallback image, url=$url');
        return url;
      } on FirebaseException catch (e2) {
        debugPrint(
          'ScanScreen: FirebaseException during fallback upload: code=${e2.code} message=${e2.message}',
        );
        final err =
            'ERROR: explicit bucket failed (${e.code}: ${e.message}); fallback failed (${e2.code}: ${e2.message})';
        debugPrint(err);
        return err;
      } catch (e2, st2) {
        debugPrint('ScanScreen: Unknown error during fallback upload: $e2');
        debugPrint(st2.toString());
        final err =
            'ERROR: explicit bucket failed (${e.code}: ${e.message}); fallback unknown error: $e2';
        debugPrint(err);
        return err;
      }
    } catch (e, st) {
      debugPrint('ScanScreen: Unknown error saving to bucket: $e');
      debugPrint(st.toString());
      final err = 'ERROR: unknown error: $e';
      debugPrint(err);
      return err;
    }
  }

  // Feedback dialog: collect correctness, star rating, and comment; save to Firestore
  Future<void> _showFeedbackDialog(String label, double confidence, Map<String, dynamic> rawResult) async {
    int rating = 5;
    bool? isCorrect;
    final commentCtrl = TextEditingController();

    await showDialog<void>(
      context: context,
      barrierDismissible: true,
      builder: (ctx) {
        final theme = Theme.of(ctx);

        // Button style for the Send button that clearly shows disabled/enabled states
        final ButtonStyle sendButtonStyle = ButtonStyle(
          backgroundColor: WidgetStateProperty.resolveWith<Color?>((states) {
            if (states.contains(WidgetState.disabled)) return theme.disabledColor.withOpacity(0.12);
            return theme.colorScheme.primary;
          }),
          foregroundColor: WidgetStateProperty.resolveWith<Color?>((states) {
            if (states.contains(WidgetState.disabled)) return theme.colorScheme.onSurface.withOpacity(0.38);
            return theme.colorScheme.onPrimary;
          }),
        );

        return AlertDialog(
          // Use themed dialog background so it respects dark mode
          backgroundColor: theme.dialogTheme.backgroundColor ?? theme.colorScheme.surface,
          // Title with back-arrow placed on the left to behave like a top-left back action for this dialog
          title: Row(
            mainAxisAlignment: MainAxisAlignment.start,
            children: [
              IconButton(
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
                icon: Icon(
                  Icons.arrow_back,
                  size: 20,
                  color: theme.brightness == Brightness.dark ? Colors.white : theme.iconTheme.color,
                ),
                onPressed: () => Navigator.of(ctx).pop(),
                tooltip: 'Back',
              ),
              const SizedBox(width: 8),
              Text(
                'Feedback',
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w600,
                  color: theme.brightness == Brightness.dark ? Colors.white : theme.colorScheme.onSurface,
                ),
              ),
            ],
          ),
          content: StatefulBuilder(builder: (ctx2, setState) {
            return Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Prediction: $label (${(confidence * 100).toStringAsFixed(1)}%)',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.brightness == Brightness.dark
                        ? Colors.white.withOpacity(0.85)
                        : theme.colorScheme.onSurface,
                  ),
                ),
                const SizedBox(height: 12),
                Row(children: [
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () => setState(() => isCorrect = true),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: isCorrect == true ? theme.colorScheme.primary : theme.cardColor,
                        foregroundColor: isCorrect == true ? theme.colorScheme.onPrimary : theme.colorScheme.onSurface,
                      ),
                      child: const Text('ทำนายถูก'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () => setState(() => isCorrect = false),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: isCorrect == false ? theme.colorScheme.primary : theme.cardColor,
                        foregroundColor: isCorrect == false ? theme.colorScheme.onPrimary : theme.colorScheme.onSurface,
                      ),
                      child: const Text('ทำนายไม่ถูก'),
                    ),
                  ),
                ]),
                const SizedBox(height: 12),
                // Star rating
                Row(mainAxisAlignment: MainAxisAlignment.center, children: List.generate(5, (i) {
                  final starColor = theme.colorScheme.secondary;
                  return IconButton(
                    icon: Icon(i < rating ? Icons.star : Icons.star_border, color: starColor),
                    onPressed: () => setState(() => rating = i + 1),
                  );
                })),
                const SizedBox(height: 8),
                // Allow multilingual (Thai/English) input. Increase maxLines and add a maxLength
                // so users can type longer comments; the default Flutter TextField supports UTF-8.
                TextField(
                  controller: commentCtrl,
                  autofocus: true,
                  keyboardType: TextInputType.multiline,
                  textInputAction: TextInputAction.newline,
                  enableSuggestions: true,
                  enableInteractiveSelection: true,
                  maxLines: 5,
                  maxLength: 500,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.brightness == Brightness.dark
                        ? Colors.white.withOpacity(0.90)
                        : theme.colorScheme.onSurface,
                  ),
                  decoration: InputDecoration(
                    hintText: 'Comments (optional) — พิมพ์ภาษาไทยหรืออังกฤษได้',
                    hintStyle: theme.textTheme.bodySmall?.copyWith(
                      color: theme.brightness == Brightness.dark
                          ? Colors.white70
                          : theme.colorScheme.onSurface.withOpacity(0.7),
                    ),
                    border: const UnderlineInputBorder(),
                  ),
                ),
              ],
            );
          }),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
            ElevatedButton(
              style: sendButtonStyle,
              onPressed: () async {
                // Allow sending even if isCorrect is not selected (will be saved as null)
                Navigator.pop(ctx);
                try {
                  final user = FirebaseAuth.instance.currentUser;

                  // Heuristic language detection: prefer 'th' if Thai characters present,
                  // 'en' if Latin letters present, otherwise 'unknown'.
                  String detectLang(String s) {
                    final thaiReg = RegExp(r'[\u0E00-\u0E7F]');
                    if (thaiReg.hasMatch(s)) return 'th';
                    final latinReg = RegExp(r'[A-Za-z]');
                    if (latinReg.hasMatch(s)) return 'en';
                    return 'unknown';
                  }

                  final rawComment = commentCtrl.text.trim();
                  // Enforce server-side safe max length as well (500 chars)
                  final comment = rawComment.length > 500 ? rawComment.substring(0, 500) : rawComment;
                  final commentLang = detectLang(comment);

                  final fbDoc = await FirebaseFirestore.instance.collection('feedbacks').add({
                    'label': label,
                    'confidence': confidence,
                    'isCorrect': isCorrect,
                    'rating': rating,
                    'comment': comment,
                    'commentLang': commentLang,
                    'createdAt': FieldValue.serverTimestamp(),
                    'rawResult': rawResult,
                    'userId': user?.uid,
                    'userEmail': user?.email,
                  });

                  // If we have a link to the original scan document, update it so scans
                  // can be queried by correctness. Use a best-effort update.
                  try {
                    final scanId = (rawResult['scanDocId'] ?? rawResult['scanId'] ?? rawResult['scan_doc_id']);
                    if (scanId is String && scanId.isNotEmpty) {
                      await FirebaseFirestore.instance.collection('scans').doc(scanId).update({
                        'isCorrect': isCorrect,
                        'feedbackAt': FieldValue.serverTimestamp(),
                        'feedbackId': fbDoc.id,
                      });
                    }
                  } catch (e) {
                    // ignore update failures; feedback record still exists
                    debugPrint('ScanScreen: failed to update scan doc with feedback metadata: $e');
                  }

                  if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Thanks for your feedback')));
                } catch (e) {
                  debugPrint('Failed to save feedback: $e');
                  if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Failed to save feedback')));
                }
              },
              child: const Text('Send'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
  final accent = Theme.of(context).colorScheme.primary;
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: SafeArea(
        child: Stack(
          children: [
            Column(
              children: [
                // Top spacer / title
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16.0,
                    vertical: 12.0,
                  ),
                  child: Row(
                    children: [
                      Text(
                        '',
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const Spacer(),
                    ],
                  ),
                ),

                // Main content: image preview area
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16.0,
                      vertical: 8.0,
                    ),
                    child: Center(
                      child: _image == null
                          ? DottedPlaceholder(icon: Icons.camera_alt, label: '')
                          : Card(
                              elevation: 6,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                              clipBehavior: Clip.antiAlias,
                              child: AspectRatio(
                                aspectRatio: 3 / 4,
                                child: Image.file(_image!, fit: BoxFit.cover),
                              ),
                            ),
                    ),
                  ),
                ),

                // Result card
                if (_result != null)
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16.0,
                      vertical: 8.0,
                    ),
                    child: Card(
                      elevation: 4,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(14.0),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              _result!['label'] ?? 'Unknown',
                              style: Theme.of(context).textTheme.titleLarge
                                  ?.copyWith(
                                    color: accent,
                                    fontWeight: FontWeight.w700,
                                  ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Confidence: ${((_result!['confidence'] ?? 0.0) * 100).toStringAsFixed(2)}%',
                              style: Theme.of(context).textTheme.bodyMedium,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),

                // Bottom action bar
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      _ActionCircle(
                        icon: Icons.photo_library,
                        label: 'Gallery',
                        onTap: () => _pickImage(ImageSource.gallery),
                        background: Theme.of(context).cardColor,
                      ),
                      _ActionCircle(
                        icon: Icons.camera_alt,
                        label: 'Camera',
                        onTap: () => _pickImage(ImageSource.camera),
                        background: Colors.white,
                        border: Border.all(color: accent, width: 3),
                        iconColor: accent,
                        size: 86,
                      ),
                      SizedBox(width: 72),
                    ],
                  ),
                ),
              ],
            ),

            // Loading overlay (fullscreen modal)
            if (_loading)
              Positioned.fill(
                child: Container(
                  color: Colors.black45,
                  child: Center(
                    child: Container(
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        color: Colors.grey.shade900,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const CircularProgressIndicator(
                            valueColor: AlwaysStoppedAnimation(
                              Color(0xFF0CC0DF),
                            ),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            'กำลังวิเคราะห์...',
                            style: Theme.of(context).textTheme.titleMedium
                                ?.copyWith(color: Colors.white),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

// Small reusable widgets for the new layout
class DottedPlaceholder extends StatelessWidget {
  final IconData icon;
  final String label;
  const DottedPlaceholder({super.key, required this.icon, required this.label});
  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      height: 380,
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Theme.of(context).scaffoldBackgroundColor,
              ),
              child: Icon(icon, size: 52, color: Colors.black26),
            ),
            const SizedBox(height: 14),
            Text(
              label,
              style: Theme.of(context).textTheme.bodyLarge,
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

class _ActionCircle extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final double size;
  final Color background;
  final Border? border;
  final Color? iconColor;
  const _ActionCircle({
    required this.icon,
    required this.label,
    required this.onTap,
    this.size = 56,
    this.background = Colors.white,
    this.border,
    this.iconColor,
  });
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    // Decide effective icon color: explicit iconColor wins, otherwise
    // for dark mode make icons/labels light for readability.
    final effectiveIconColor = iconColor ??
        (theme.brightness == Brightness.dark ? Colors.white : Colors.black54);
    final effectiveLabelColor = theme.brightness == Brightness.dark
        ? Colors.white
        : Colors.black54;

    return Column(
      children: [
        GestureDetector(
          onTap: onTap,
          child: Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: background,
              border: border ?? Border.all(color: Colors.transparent),
              boxShadow: [
                BoxShadow(color: Colors.black.withOpacity(0.08), blurRadius: 8),
              ],
            ),
            child: Icon(
              icon,
              color: effectiveIconColor,
              size: size * 0.45,
            ),
          ),
        ),
        const SizedBox(height: 6),
        Text(label, style: Theme.of(context).textTheme.bodySmall?.copyWith(color: effectiveLabelColor)),
      ],
    );
  }
}
