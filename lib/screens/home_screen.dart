import 'dart:async';
import 'dart:io';
import 'dart:ui'; // ✅ สำหรับ Blur Effect
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class HomeScreen extends StatefulWidget {
  static File? lastImage;
  static Map<String, dynamic>? lastResult;
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final Color _accent = const Color(0xFF0CC0DF);

  @override
  void initState() {
    super.initState();
    _ensureSignedIn();
  }

  Future<void> _ensureSignedIn() async {
    final auth = FirebaseAuth.instance;
    if (auth.currentUser == null) {
      await auth.signInAnonymously();
    }
  }

  // ✅ ตรวจสอบว่าผู้ใช้เคยกดใจสไตล์นี้ไว้หรือยัง (แบบเรียลไทม์)
  Stream<bool> _isFavouriteStream(String label) {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return Stream.value(false);

    return FirebaseFirestore.instance
        .collection('favourites')
        .where('uid', isEqualTo: uid)
        .where('label', isEqualTo: label)
        .snapshots()
        .map((snapshot) => snapshot.docs.isNotEmpty);
  }

  final List<Map<String, dynamic>> _suggestions = [
    {
      'title': 'Business Casual Style',
      'subtitle': 'ลุคสุภาพแต่ไม่ทางการเกินไป',
      'desc':
          'สไตล์นี้เหมาะกับการทำงานหรือออกงานที่ต้องการความสุภาพแต่ยังคงความสบาย เช่น เสื้อเชิ้ต\nกางเกงสแล็ค รองเท้าหนัง เสื้อเบลเซอร์\n\nเหมาะกับ: ออฟฟิศ สัมภาษณ์งาน งานประชุม',
      'image':
          'https://i.pinimg.com/736x/a7/42/46/a74246804b4b3ff7e115d2120c0d7b11.jpg',
      'gallery': [
        'https://i.pinimg.com/736x/5d/f3/e5/5df3e507df3b62bbacdc604dba88dd89.jpg',
        'https://i.pinimg.com/736x/ee/66/fa/ee66faabeadab147918c4bc3315d06a3.jpg',
        'https://i.pinimg.com/1200x/b8/4a/0b/b84a0b04e99ff25994aa18d9eaa06641.jpg',
        'https://i.pinimg.com/736x/26/5f/be/265fbeba596a1829734864cdb7f28272.jpg',
      ],
    },
    {
      'title': 'Casual Style',
      'subtitle': 'ลุคสบายๆ ในวันทั่วไป',
      'desc':
          'แต่งตัวง่ายๆ เน้นความเป็นตัวเอง เช่น เสื้อยืด กางเกงยีนส์ รองเท้าแตะหรือสนีกเกอร์\n\nเหมาะกับ: เดินเล่น ไปเรียน ช้อปปิ้ง',
      'image':
          'https://i.pinimg.com/736x/48/85/2d/48852dc28d367ea60d45612510447db0.jpg',
      'gallery': [
        'https://i.pinimg.com/736x/aa/e3/ec/aae3ec07103147509f6d92b6ba49f59e.jpg',
        'https://i.pinimg.com/736x/e3/fc/b1/e3fcb16829d0a5eeb1cde680c2bb01be.jpg',
        'https://i.pinimg.com/736x/c5/ae/aa/c5aeaad7f25511dd844954a3ad657e8a.jpg',
        'https://i.pinimg.com/736x/48/85/2d/48852dc28d367ea60d45612510447db0.jpg',
      ],
    },
    {
      'title': 'Sport Style',
      'subtitle': 'ลุคสปอร์ต เท่แบบแอคทีฟ',
      'desc':
          'เสื้อผ้าที่ให้ความคล่องตัว เช่น เสื้อกีฬา กางเกงวอร์ม หรือแจ็กเก็ตน้ำหนักเบา\n\nเหมาะกับ: ออกกำลังกาย วิ่ง เดินทางแบบลุยๆ',
      'image':
          'https://i.pinimg.com/736x/5d/0c/44/5d0c447d956a8d6f56d182177b5734b5.jpg',
      'gallery': [
        'https://i.pinimg.com/1200x/a6/ec/8f/a6ec8f52dc6063c1957e2b0d0322d64c.jpg',
        'https://i.pinimg.com/736x/37/bd/b7/37bdb734d15bf53bea02c7fdd7d54df6.jpg',
        'https://i.pinimg.com/1200x/ab/35/20/ab3520b669b14f84b1b396a625f01cbd.jpg',
        'https://i.pinimg.com/736x/f4/83/e2/f483e27962cdf93263181ff1748e7072.jpg',
      ],
    },
    {
      'title': 'Streetwear Style',
      'subtitle': 'ลุคแฟชั่นสายเท่แบบคนเมือง',
      'desc':
          'ผสมผสานความเป็นแฟชั่นกับความสบาย เช่น เสื้อ Oversized, กางเกงคาร์โก้, รองเท้าผ้าใบ และหมวกบีนนี่\n\nเหมาะกับ: ถ่ายรูปเท่ๆ เดินห้าง คอนเสิร์ต',
      'image':
          'https://i.pinimg.com/736x/f0/9d/97/f09d97e3dc48243b3fea2a08850af9c4.jpg',
      'gallery': [
        'https://i.pinimg.com/736x/7a/f7/2a/7af72a7f315f14e71fc83f83dcc8c898.jpg',
        'https://i.pinimg.com/736x/29/36/9a/29369a890c377beb6f3ba8558a24187f.jpg',
        'https://i.pinimg.com/736x/cd/d6/c4/cdd6c4a8ae9f721dd5a41277ebd90f41.jpg',
        'https://i.pinimg.com/736x/78/57/8e/78578ebc091c3102c36adf493307e6ad.jpg',
      ],
    },
    {
      'title': 'Vintage Style',
      'subtitle': 'ลุคย้อนยุค คลาสสิกแต่มีเสน่ห์',
      'desc':
          'เสื้อผ้าแนวยุคเก่า เช่น เสื้อเชิ้ตลายดอก ยีนส์เอวสูง แจ็กเก็ตหนัง หรือแว่นกลม\n\nเหมาะกับ: คาเฟ่ งานศิลปะ งานวินเทจแฟร์',
      'image':
          'https://i.pinimg.com/736x/67/7c/60/677c605083ad0764b96e9ed8dffd7e0a.jpg',
      'gallery': [
        'https://i.pinimg.com/736x/f4/9e/9b/f49e9b5758311dfcfad3af3c511993a3.jpg',
        'https://i.pinimg.com/736x/ac/c3/cd/acc3cd14326868381595c4fa53fbb32b.jpg',
        'https://i.pinimg.com/1200x/1d/5c/65/1d5c65a64aba8bcacf81addc12a1a357.jpg',
        'https://i.pinimg.com/1200x/c6/59/b8/c659b871cc0fdc20bfa19e5f26651c90.jpg',
      ],
    },
  ];

  @override
  Widget build(BuildContext context) {
    final res = HomeScreen.lastResult;
    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        children: [
          Builder(builder: (context) {
            final onBg = Theme.of(context).colorScheme.onSurface;
            return Text(
              'ผลการสแกนล่าสุด',
              style: TextStyle(
                color: onBg.withOpacity(0.85),
                fontWeight: FontWeight.w600,
                fontSize: 16,
              ),
            );
          }),
          const SizedBox(height: 8),

          if (res != null && HomeScreen.lastImage != null)
            Container(
              decoration: BoxDecoration(
                color: Theme.of(context).cardColor,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black12.withOpacity(0.05),
                    blurRadius: 8,
                    spreadRadius: 2,
                  ),
                ],
              ),
              padding: const EdgeInsets.all(12),
              child: Column(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: Image.file(
                      HomeScreen.lastImage!,
                      height: 180,
                      fit: BoxFit.cover,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    res['label'] ?? '',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      color: Theme.of(context).colorScheme.primary,
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            )
          else
            Builder(builder: (context) {
              return Text(
                'ยังไม่มีการสแกนล่าสุด',
                style: TextStyle(color: Theme.of(context).colorScheme.onSurface.withOpacity(0.6)),
              );
            }),

          const SizedBox(height: 20),
          Builder(builder: (context) {
            return Text(
              'Suggestion - Style for you',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 17,
                color: Theme.of(context).colorScheme.onSurface,
              ),
            );
          }),
          const SizedBox(height: 12),

          GridView.count(
            physics: const NeverScrollableScrollPhysics(),
            shrinkWrap: true,
            crossAxisCount: 2,
            crossAxisSpacing: 14,
            mainAxisSpacing: 14,
            childAspectRatio: 0.78,
            children: _suggestions.map((style) {
              return GestureDetector(
                onTap: () => _showStyleDetail(context, style),
                child: Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(16),
                    color: Theme.of(context).cardColor,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black12.withOpacity(0.05),
                        blurRadius: 6,
                        spreadRadius: 1,
                      ),
                    ],
                  ),
                  child: Column(
                    children: [
                      ClipRRect(
                        borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(16),
                        ),
                        child: Image.network(
                          style['image'],
                          height: 130,
                          width: double.infinity,
                          fit: BoxFit.cover,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        child: Column(
                          children: [
                            Text(
                              style['title'],
                              textAlign: TextAlign.center,
                              style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                                fontSize: 14.5,
                                fontWeight: FontWeight.w700,
                                color: Theme.of(context).colorScheme.onSurface,
                                height: 1.25,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              style['subtitle'],
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 12.5,
                                color: Theme.of(context).colorScheme.onSurface.withOpacity(0.75),
                                height: 1.3,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 10),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  // 🔹 Popup แสดงรายละเอียด
  void _showStyleDetail(BuildContext context, Map<String, dynamic> style) {
    final gallery = (style['gallery'] as List<dynamic>).cast<String>();
    final controller = PageController(viewportFraction: 0.9);
    int currentPage = 0;
    Timer? autoScrollTimer;

    void startAutoScroll(StateSetter setState) {
      autoScrollTimer = Timer.periodic(const Duration(seconds: 3), (timer) {
        if (controller.hasClients) {
          currentPage = (currentPage + 1) % gallery.length;
          controller.animateToPage(
            currentPage,
            duration: const Duration(milliseconds: 500),
            curve: Curves.easeInOut,
          );
          setState(() {});
        }
      });
    }

    showGeneralDialog(
      context: context,
      barrierDismissible: true,
      barrierLabel: '',
      transitionDuration: const Duration(milliseconds: 350),
      pageBuilder: (_, __, ___) => const SizedBox.shrink(),
      transitionBuilder: (context, animation, _, child) {
        return BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 6, sigmaY: 6),
          child: Transform.scale(
            scale: Curves.easeOutBack.transform(animation.value),
            child: Opacity(
              opacity: animation.value,
              child: StatefulBuilder(
                builder: (context, setState) {
                  final theme = Theme.of(context);
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    autoScrollTimer ?? startAutoScroll(setState);
                  });

                  return Dialog(
                    backgroundColor: theme.dialogTheme.backgroundColor ?? theme.colorScheme.surface,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                    ),
                    insetPadding:
                        const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: SingleChildScrollView(
                        physics: const BouncingScrollPhysics(),
                        child: Column(
                          children: [
                            // 🔹 รูปภาพ
                            SizedBox(
                              height: 230,
                              child: PageView.builder(
                                controller: controller,
                                itemCount: gallery.length,
                                onPageChanged: (i) =>
                                    setState(() => currentPage = i),
                                itemBuilder: (_, i) => Padding(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 8),
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(12),
                                    child: Image.network(
                                      gallery[i],
                                      fit: BoxFit.cover,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 12),

                            // 🔹 จุดแสดงหน้า
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: List.generate(
                                gallery.length,
                                (i) => AnimatedContainer(
                                  duration: const Duration(milliseconds: 250),
                                  margin:
                                      const EdgeInsets.symmetric(horizontal: 3),
                                  width: currentPage == i ? 9 : 6,
                                  height: currentPage == i ? 9 : 6,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: currentPage == i
                                        ? _accent
                                        : Theme.of(context).disabledColor,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 14),

                            Text(
                              style['title'],
                              textAlign: TextAlign.center,
                              style: theme.textTheme.titleLarge?.copyWith(
                                color: theme.colorScheme.primary,
                                fontSize: 18.5,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Padding(
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 20),
                                child: Text(
                                  style['desc'],
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 14.5,
                                    color: theme.colorScheme.onSurface,
                                    height: 1.5,
                                  ),
                                ),
                            ),
                            const SizedBox(height: 18),
                            const Divider(),

                            // ❤️ ปุ่ม Favourite (เรียลไทม์)
                            StreamBuilder<bool>(
                              stream: _isFavouriteStream(style['title']),
                              builder: (context, snapshot) {
                                final isFav = snapshot.data ?? false;
                                return TextButton.icon(
                                  onPressed: () async {
                                    final uid = FirebaseAuth
                                        .instance.currentUser
                                        ?.uid;
                                    if (uid == null) return;

                                    if (!isFav) {
                                      await FirebaseFirestore.instance
                                          .collection('favourites')
                                          .add({
                                        'uid': uid,
                                        'label': style['title'],
                                        'imageUrl': style['image'],
                                        'createdAt':
                                            FieldValue.serverTimestamp(),
                                      });
                                    } else {
                                      final query = await FirebaseFirestore
                                          .instance
                                          .collection('favourites')
                                          .where('uid', isEqualTo: uid)
                                          .where('label',
                                              isEqualTo: style['title'])
                                          .get();
                                      for (final doc in query.docs) {
                                        await doc.reference.delete();
                                      }
                                    }
                                  },
                                  icon: Icon(
                                    isFav
                                        ? Icons.favorite
                                        : Icons.favorite_border,
                                    color: isFav ? Colors.red : _accent,
                                  ),
                                  label: Text(
                                    isFav ? "บันทึกแล้ว" : "บันทึกสไตล์นี้",
                                    style: TextStyle(
                                      color:
                                          isFav ? Colors.red : _accent,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                );
                              },
                            ),

                            ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: _accent,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              onPressed: () {
                                autoScrollTimer?.cancel();
                                Navigator.pop(context);
                              },
                              child: const Padding(
                                padding: EdgeInsets.symmetric(
                                    horizontal: 10, vertical: 8),
                                child: Text(
                                  "ปิด",
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w600,
                                    fontSize: 14.5,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        );
      },
    ).then((_) => autoScrollTimer?.cancel());
  }
}
