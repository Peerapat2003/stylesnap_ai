import 'package:flutter/material.dart';
import 'package:stylesnap_ai/screens/favourites_screen.dart';
import 'package:stylesnap_ai/screens/home_screen.dart';
import 'package:stylesnap_ai/screens/scan_screen.dart';
import 'package:stylesnap_ai/screens/search_screen.dart';
import 'package:stylesnap_ai/screens/settings_screen.dart';

class CustomNavigationBar extends StatelessWidget {
  final int currentIndex;
  final void Function(int)? onTap;
  const CustomNavigationBar({super.key, required this.currentIndex, this.onTap});

  void onTabTapped(BuildContext context, int index) {
    if (onTap != null) return onTap!(index);
    final screens = [
      const HomeScreen(),
      const SearchScreen(),
      const ScanScreen(),
      const FavouritesScreen(),
      SettingsScreen(onThemeChanged: (bool dark) {},)
    ];
    Navigator.pushReplacement(
        context, MaterialPageRoute(builder: (_) => screens[index]));
  }

  @override
  Widget build(BuildContext context) {
    return BottomNavigationBar(
      type: BottomNavigationBarType.fixed,
      currentIndex: currentIndex,
      onTap: (i) => onTabTapped(context, i),
      elevation: 6,
      items: const [
        BottomNavigationBarItem(icon: Icon(Icons.home), label: 'Home'),
        BottomNavigationBarItem(icon: Icon(Icons.search), label: 'Search'),
        BottomNavigationBarItem(icon: Icon(Icons.camera_alt), label: 'Scan'),
        BottomNavigationBarItem(icon: Icon(Icons.favorite), label: 'Fav'),
        BottomNavigationBarItem(icon: Icon(Icons.settings), label: 'Setting'),
      ],
    );
  }
}
