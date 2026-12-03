import 'package:flutter/material.dart';
import '../services/cache_service.dart';
import 'accueil_screen.dart';
import 'ajout_screen.dart';
import 'contributions_screen.dart';
import 'admin/admin_dashboard_screen.dart';

class MainScreen extends StatefulWidget {
  const MainScreen({Key? key}) : super(key: key);

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  int _currentIndex = 0;
  String? _role;

  @override
  void initState() {
    super.initState();
    _loadRole();
  }

  Future<void> _loadRole() async {
    final role = await CacheService.getRole();
    setState(() => _role = role);
  }

  @override
  Widget build(BuildContext context) {
    if (_role == null)
      return const Scaffold(body: Center(child: CircularProgressIndicator()));

    final isAdmin = _role == 'admin' || _role == 'moderateur';

    final screens = [
      const AccueilScreen(),
      const AjoutScreen(),
      const ContributionsScreen(),
      if (isAdmin) const AdminDashboardScreen(),
    ];

    return Scaffold(
      body: screens[_currentIndex],
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: (i) => setState(() => _currentIndex = i),
        type: BottomNavigationBarType.fixed,
        selectedItemColor: Colors.blue,
        unselectedItemColor: Colors.grey,
        items: [
          const BottomNavigationBarItem(icon: Icon(Icons.map), label: 'Carte'),
          const BottomNavigationBarItem(
              icon: Icon(Icons.add_location), label: 'Ajouter'),
          const BottomNavigationBarItem(
              icon: Icon(Icons.person), label: 'Profil'),
          if (isAdmin)
            const BottomNavigationBarItem(
                icon: Icon(Icons.admin_panel_settings), label: 'Admin'),
        ],
      ),
    );
  }
}
