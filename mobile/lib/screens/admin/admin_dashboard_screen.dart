import 'package:flutter/material.dart';
import '../../services/cache_service.dart';
import 'admin_verifications_screen.dart';
import 'admin_toilettes_screen.dart';
import 'admin_utilisateurs_screen.dart';
import 'admin_stats_screen.dart';

class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({Key? key}) : super(key: key);

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  String? _role;

  @override
  void initState() {
    super.initState();
    _loadRole();
  }

  Future<void> _loadRole() async {
    final role = await CacheService.getRole();
    if (mounted) setState(() => _role = role);
  }

  @override
  Widget build(BuildContext context) {
    if (_role == null)
      return const Scaffold(body: Center(child: CircularProgressIndicator()));

    final isAdmin = _role == 'admin';

    // On prépare les listes dynamiquement selon le rôle
    final List<Tab> tabs = [
      const Tab(text: 'Stats'),
      const Tab(text: 'À valider'),
      const Tab(text: 'Toilettes'),
      if (isAdmin)
        const Tab(text: 'Utilisateurs'), // Ajouté uniquement si admin
    ];

    final List<Widget> views = [
      const AdminStatsScreen(),
      const AdminVerificationsScreen(),
      const AdminToilettesScreen(),
      if (isAdmin)
        const AdminUtilisateursScreen(), // Ajouté uniquement si admin
    ];

    return DefaultTabController(
      length: tabs
          .length, // Le nombre d'onglets s'adapte (3 pour modo, 4 pour admin)
      child: Scaffold(
        appBar: AppBar(
          title: Text(isAdmin ? 'Administration' : 'Modération'),
          bottom: TabBar(
            labelColor: Colors.blue,
            unselectedLabelColor: Colors.grey,
            indicatorColor: Colors.blue,
            isScrollable: true,
            tabs: tabs,
          ),
        ),
        body: TabBarView(
          children: views,
        ),
      ),
    );
  }
}
