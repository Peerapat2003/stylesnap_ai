import 'dart:async';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final _controller = TextEditingController();
  String _filter = '';
  // accent color will be taken from the current theme in build()

  final List<Map<String, dynamic>> _styles = [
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

  Future<void> _saveSearch(String q) async {
    if (q.trim().isEmpty) return;
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) await _ensureSignedIn();
    await FirebaseFirestore.instance.collection('searches').add({
      'uid': FirebaseAuth.instance.currentUser?.uid,
      'query': q.trim(),
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  @override
  Widget build(BuildContext context) {
    final filteredStyles = _filter.isEmpty
        ? []
        : _styles
            .where((s) =>
                s['title'].toLowerCase().contains(_filter.toLowerCase()) ||
                s['subtitle'].toLowerCase().contains(_filter.toLowerCase()))
            .toList();

    final theme = Theme.of(context);
    final accent = theme.colorScheme.primary;
    final onBg = theme.colorScheme.onSurface;
    final muted = theme.colorScheme.onSurface.withOpacity(0.75);

    return SafeArea(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 🔹 Search bar
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: TextField(
              controller: _controller,
              textInputAction: TextInputAction.search,
              onChanged: (v) => setState(() => _filter = v.trim()),
              onSubmitted: (v) {
                _saveSearch(v);
                setState(() => _filter = v.trim());
              },
              decoration: InputDecoration(
                hintText: 'ค้นหา style ที่ใช่ในตัวคุณ...',
                prefixIcon: const Icon(Icons.search),
                filled: true,
                fillColor: theme.inputDecorationTheme.fillColor ?? Colors.grey[100],
                contentPadding: const EdgeInsets.symmetric(vertical: 14),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),

          // 🔹 เนื้อหา
          Expanded(
            child: _filter.isEmpty
                ? Center(
                    child: Text(
                      'ค้นหาสไตล์ที่คุณต้องการ...',
                      style: TextStyle(fontSize: 15, color: onBg.withOpacity(0.6)),
                    ),
                  )
                : filteredStyles.isEmpty
                    ? Center(
                        child: Text(
                          'ไม่พบสไตล์ที่ค้นหา',
                          style: TextStyle(fontSize: 15, color: onBg.withOpacity(0.6)),
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 10),
                        itemCount: filteredStyles.length,
                        itemBuilder: (context, i) {
                          final s = filteredStyles[i];
                          return GestureDetector(
                            onTap: () {
                              // ✅ เมื่อผู้ใช้กดดูสไตล์ จะบันทึกคำค้นล่าสุดด้วย
                              _saveSearch(_filter.isEmpty
                                  ? s['title']
                                  : _filter);
                              _showStyleDetail(context, s);
                            },
                            child: Container(
                              margin: const EdgeInsets.only(bottom: 14),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(16),
                                color: theme.cardColor,
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black12.withOpacity(0.05),
                                    blurRadius: 6,
                                    spreadRadius: 1,
                                  ),
                                ],
                              ),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  ClipRRect(
                                    borderRadius: const BorderRadius.only(
                                      topLeft: Radius.circular(16),
                                      bottomLeft: Radius.circular(16),
                                    ),
                                    child: Image.network(
                                      s['image'],
                                      height: 120,
                                      width: 110,
                                      fit: BoxFit.cover,
                                    ),
                                  ),
                                  Expanded(
                                    child: Padding(
                                      padding: const EdgeInsets.all(12),
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            s['title'],
                                            style: theme.textTheme.bodyLarge?.copyWith(
                                              fontSize: 15.5,
                                              fontWeight: FontWeight.w700,
                                              color: onBg,
                                            ),
                                          ),
                                          const SizedBox(height: 4),
                                          Text(
                                            s['subtitle'],
                                            style: TextStyle(
                                              fontSize: 13,
                                              color: muted,
                                            ),
                                          ),
                                          const SizedBox(height: 6),
                                          Text(
                                            s['desc'],
                                            style: TextStyle(
                                              fontSize: 12.5,
                                              color: onBg.withOpacity(0.85),
                                              height: 1.3,
                                            ),
                                            maxLines: 3,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                          const SizedBox(height: 8),
                                          Align(
                                            alignment: Alignment.bottomRight,
                                              child: Text(
                                                'ดูเพิ่มเติม ›',
                                                style: TextStyle(
                                                  color: accent,
                                                  fontWeight: FontWeight.w600,
                                                ),
                                              ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
          ),
        ],
      ),
    );
  }

  // 🔹 Popup แสดงรายละเอียด
  void _showStyleDetail(BuildContext context, Map<String, dynamic> style) {
    final gallery = (style['gallery'] as List<dynamic>).cast<String>();
    final controller = PageController();
    Timer? autoScroll;

    autoScroll = Timer.periodic(const Duration(seconds: 3), (_) {
      if (controller.hasClients) {
        final next = (controller.page?.round() ?? 0) + 1;
        controller.animateToPage(
          next % gallery.length,
          duration: const Duration(milliseconds: 500),
          curve: Curves.easeInOut,
        );
      }
    });

    final theme = Theme.of(context);
    final accent = theme.colorScheme.primary;
    final onBg = theme.colorScheme.onSurface;

    showGeneralDialog(
      context: context,
      barrierDismissible: true,
      barrierLabel: '',
      transitionDuration: const Duration(milliseconds: 300),
      pageBuilder: (_, __, ___) => const SizedBox(),
      transitionBuilder: (context, anim, _, child) {
        return BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 5, sigmaY: 5),
          child: Opacity(
            opacity: anim.value,
            child: Dialog(
              backgroundColor: theme.dialogTheme.backgroundColor ?? theme.colorScheme.surface,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
              child: SingleChildScrollView(
                child: Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
                  child: Column(
                    children: [
                      SizedBox(
                        height: 230,
                        child: PageView.builder(
                          controller: controller,
                          itemCount: gallery.length,
                          itemBuilder: (context, i) {
                            return ClipRRect(
                              borderRadius: BorderRadius.circular(14),
                              child: Image.network(
                                gallery[i],
                                fit: BoxFit.cover,
                              ),
                            );
                          },
                        ),
                      ),
                      const SizedBox(height: 14),
                                Text(
                                  style['title'],
                                  textAlign: TextAlign.center,
                                  style: theme.textTheme.headlineSmall?.copyWith(
                                    color: accent,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 18,
                                  ),
                                ),
                      const SizedBox(height: 6),
                                Text(
                                  style['subtitle'],
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 14,
                                    color: onBg.withOpacity(0.7),
                                  ),
                                ),
                      const SizedBox(height: 10),
                                Text(
                                  style['desc'],
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 14.5,
                                    color: onBg.withOpacity(0.9),
                                    height: 1.5,
                                  ),
                                ),
                      const SizedBox(height: 16),
                                TextButton.icon(
                                  onPressed: () => Navigator.pop(context),
                                  icon: Icon(Icons.close, color: theme.colorScheme.error),
                                  label: Text(
                                    'ปิด',
                                    style: TextStyle(
                                      fontSize: 15,
                                      color: theme.colorScheme.error,
                                    ),
                                  ),
                                ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    ).then((_) => autoScroll?.cancel());
  }
}
