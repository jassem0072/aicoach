import 'package:flutter/material.dart';
import '../config/colors.dart';
import '../config/theme.dart';
import '../services/auth_service.dart';
import '../services/api_service.dart';
import '../widgets/glass_card.dart';
import 'login_screen.dart';


class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final ApiService _apiService = ApiService();
  final AuthService _authService = AuthService();
  Map<String, dynamic>? _profile;

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    final profile = await _apiService.getUserProfile();
    if (mounted) {
      setState(() {
        _profile = profile;
      });
    }
  }

  Future<void> _logout() async {
    await _authService.logout();
    if (mounted) {
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const LoginScreen()),
        (route) => false,
      );
    }
  }



  @override
  Widget build(BuildContext context) {
    final user = _authService.user;
    final displayName = user != null
        ? '${user['firstName'] ?? ''} ${user['lastName'] ?? ''}'.trim()
        : 'User';
    final email = user?['email'] ?? '';

    return Scaffold(
      body: Stack(
        children: [
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  KineticNoirColors.background,
                  KineticNoirColors.surfaceContainer,
                ],
              ),
            ),
          ),
          SafeArea(
            child: CustomScrollView(
              slivers: [
                SliverAppBar(
                  expandedHeight: 120,
                  pinned: true,
                  backgroundColor: KineticNoirColors.surface.withOpacity(0.85),
                  flexibleSpace: FlexibleSpaceBar(
                    title: const Text(
                      'PROFILE',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.2,
                      ),
                    ),
                  ),
                ),
                SliverPadding(
                  padding: const EdgeInsets.all(KineticNoirTheme.marginMobile),
                  sliver: SliverList(
                    delegate: SliverChildListDelegate([
                      const SizedBox(height: 16),
                      _buildAvatar(),
                      const SizedBox(height: 24),
                      _buildInfoCard(displayName, email),
                      const SizedBox(height: 24),
                      _buildActions(),
                    ]),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAvatar() {
    return Center(
      child: Container(
        width: 96,
        height: 96,
        decoration: BoxDecoration(
          color: KineticNoirColors.primaryContainer,
          shape: BoxShape.circle,
          border: Border.all(
            color: KineticNoirColors.glassBorder,
            width: 2,
          ),
        ),
        child: Icon(
          Icons.person,
          size: 48,
          color: KineticNoirColors.onPrimaryContainer,
        ),
      ),
    );
  }

  Widget _buildInfoCard(String displayName, String email) {
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            displayName.isNotEmpty ? displayName : 'User',
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: KineticNoirColors.onSurface,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              const Icon(
                Icons.email_outlined,
                size: 16,
                color: KineticNoirColors.onSurfaceVariant,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  email,
                  style: const TextStyle(
                    fontSize: 14,
                    color: KineticNoirColors.onSurfaceVariant,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          if (_profile != null) ...[
            const SizedBox(height: 12),
            const Divider(color: KineticNoirColors.glassBorder),
            const SizedBox(height: 12),
            Row(
              children: [
                const Icon(
                  Icons.badge_outlined,
                  size: 16,
                  color: KineticNoirColors.onSurfaceVariant,
                ),
                const SizedBox(width: 8),
                Text(
                  'ID: ${_profile!['id'] ?? 'N/A'}',
                  style: const TextStyle(
                    fontSize: 12,
                    color: KineticNoirColors.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildActions() {
    final user = _authService.user;
    final role = user?['role']?.toString() ?? '';
    final roleLabel = role == 'coach'
        ? 'Coach'
        : role == 'scouter'
            ? 'Scouter'
            : 'Player';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (role.isNotEmpty)
          GlassCard(
            child: Row(
              children: [
                const Icon(
                  Icons.shield_outlined,
                  size: 18,
                  color: KineticNoirColors.primaryContainer,
                ),
                const SizedBox(width: 12),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'ROLE',
                      style: const TextStyle(
                        fontSize: 10,
                        letterSpacing: 1.2,
                        color: KineticNoirColors.onSurfaceVariant,
                      ),
                    ),
                    Text(
                      roleLabel,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: KineticNoirColors.onSurface,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        if (role.isNotEmpty) const SizedBox(height: 12),
        OutlinedButton.icon(
          onPressed: _logout,
          icon: const Icon(Icons.logout_outlined),
          label: const Text('LOG OUT'),
          style: OutlinedButton.styleFrom(
            foregroundColor: KineticNoirColors.errorContainer,
            side: const BorderSide(color: KineticNoirColors.errorContainer),
            padding: const EdgeInsets.symmetric(vertical: 14),
            minimumSize: const Size.fromHeight(52),
          ),
        ),
      ],
    );
  }
}
