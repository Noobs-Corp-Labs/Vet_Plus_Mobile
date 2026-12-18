import 'package:material_ui/material_ui.dart';
import 'package:vet_plus/components/async_state_panel.dart';
import 'package:vet_plus/components/local_data_notice.dart';
import 'package:vet_plus/models/user.dart';
import 'package:vet_plus/repositories/local_profile_repository.dart';
import 'package:vet_plus/services/local_store_exception.dart';

class LocalProfileScreen extends StatefulWidget {
  const LocalProfileScreen({required this.repository, super.key});

  final LocalProfileRepository repository;

  @override
  State<LocalProfileScreen> createState() => _LocalProfileScreenState();
}

class _LocalProfileScreenState extends State<LocalProfileScreen> {
  bool _isLoading = true;
  Object? _error;
  List<UserResponse> _profiles = [];

  @override
  void initState() {
    super.initState();
    _loadProfiles();
  }

  Future<void> _loadProfiles() async {
    setState(() => _isLoading = true);
    _error = null;
    try {
      _profiles = await widget.repository.listLocalProfiles();
    } catch (error) {
      _error = error;
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Perfis locais')),
    body: SafeArea(
      child: Column(
        children: [
          const Padding(padding: EdgeInsets.all(16), child: LocalDataNotice()),
          Expanded(child: _buildProfiles()),
        ],
      ),
    ),
  );

  Widget _buildProfiles() {
    if (_isLoading) {
      return const AsyncStatePanel(state: AsyncStatePanelState.loading);
    }
    if (_error != null) {
      return AsyncStatePanel(
        state: AsyncStatePanelState.error,
        message: switch (_error) {
          LocalStoreException(:final message) => message,
          _ => 'Não foi possível carregar os perfis locais.',
        },
        onRetry: _loadProfiles,
      );
    }
    if (_profiles.isEmpty) {
      return const AsyncStatePanel(
        state: AsyncStatePanelState.empty,
        emptyTitle: 'Nenhum perfil por aqui ainda',
        message: 'Nenhum perfil local encontrado.',
      );
    }
    return ListView(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      children: [
        const Text('Perfil local; nenhuma sessão foi iniciada.'),
        const SizedBox(height: 8),
        ..._profiles.map(
          (profile) => Card(
            child: ListTile(
              title: Text(profile.name),
              subtitle: Text(profile.email),
            ),
          ),
        ),
      ],
    );
  }
}
