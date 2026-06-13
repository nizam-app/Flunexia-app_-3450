import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flunexia_app/features/create_trip/data/trip_repository.dart';
import 'package:flunexia_app/features/favorites/data/favorites_repository.dart';
import 'package:flunexia_app/features/favorites/data/models/favorite_model.dart';

class FavoritesScreen extends StatefulWidget {
  const FavoritesScreen({super.key});

  static const String routeName = '/favorites';

  @override
  State<FavoritesScreen> createState() => _FavoritesScreenState();
}

class _FavoritesScreenState extends State<FavoritesScreen> {
  final _repository = FavoritesRepository();
  bool _isLoading = true;
  List<FavoriteProviderModel> _providers = const [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _isLoading = true);
    try {
      final providers = await _repository.fetchFavorites();
      if (!mounted) return;
      setState(() {
        _providers = providers;
        _isLoading = false;
      });
    } on TripException catch (error) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      _showMessage(error.message);
    } catch (_) {
      if (!mounted) return;
      setState(() => _isLoading = false);
    }
  }

  Future<void> _remove(String providerId) async {
    try {
      await _repository.removeFavorite(providerId);
      await _load();
    } on TripException catch (error) {
      _showMessage(error.message);
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FE),
      appBar: AppBar(
        title: Text(
          'Favorite providers',
          style: GoogleFonts.inter(fontWeight: FontWeight.w700),
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _load,
              child: _providers.isEmpty
                  ? ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      children: const [
                        SizedBox(height: 120),
                        Center(child: Text('No favorite providers yet.')),
                      ],
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.all(16),
                      itemCount: _providers.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 8),
                      itemBuilder: (context, index) {
                        final provider = _providers[index];
                        return ListTile(
                          tileColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                            side: const BorderSide(color: Color(0xFFE4E7EC)),
                          ),
                          leading: CircleAvatar(
                            backgroundImage: provider.avatar != null
                                ? NetworkImage(provider.avatar!)
                                : null,
                            child: provider.avatar == null
                                ? Text(provider.name.isNotEmpty
                                    ? provider.name[0].toUpperCase()
                                    : '?')
                                : null,
                          ),
                          title: Text(provider.name),
                          subtitle: Text(provider.providerType ?? ''),
                          trailing: IconButton(
                            icon: const Icon(Icons.favorite, color: Colors.red),
                            onPressed: () => _remove(provider.id),
                          ),
                        );
                      },
                    ),
            ),
    );
  }
}
