import 'package:flutter/material.dart';

import '../database/database_helper.dart';
import '../models/game.dart';
import 'add_game_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  List<Game> _games = [];
  bool _isLoading = true;
  String _statusFilter = 'Todos';
  int _ratingFilter = 0;

  @override
  void initState() {
    super.initState();
    _loadGames();
  }

  Future<void> _loadGames() async {
    setState(() => _isLoading = true);
    final games = await DatabaseHelper.instance.getAllGames();
    if (!mounted) {
      return;
    }
    setState(() {
      _games = games;
      _isLoading = false;
    });
  }

  List<Game> _filteredGames() {
    return _games.where((game) {
      final matchesStatus = _statusFilter == 'Todos' || game.status == _statusFilter;
      final matchesRating = _ratingFilter == 0 || game.rating.round() == _ratingFilter;
      return matchesStatus && matchesRating;
    }).toList();
  }

  Color _ratingColor(double rating) {
    switch (rating.round()) {
      case 1:
        return Colors.red;
      case 2:
        return Colors.deepOrange;
      case 3:
        return Colors.orange;
      case 4:
        return Colors.lightGreen;
      case 5:
        return Colors.green;
      default:
        return Colors.grey;
    }
  }

  Future<void> _deleteGame(int id, String title) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Eliminar'),
        content: Text('¿Eliminar "$title"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text(
              'Eliminar',
              style: TextStyle(color: Colors.red),
            ),
          ),
        ],
      ),
    );

    if (confirm == true) {
      await DatabaseHelper.instance.deleteGame(id);
      await _loadGames();
    }
  }

  Future<void> _openGameForm({Game? game}) async {
    final saved = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => AddGameScreen(game: game)),
    );
    if (saved == true) {
      await _loadGames();
    }
  }

  @override
  Widget build(BuildContext context) {
    final games = _filteredGames();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Mis Videojuegos'),
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
        actions: [
          IconButton(
            onPressed: _loadGames,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _openGameForm(),
        child: const Icon(Icons.add),
      ),
      body: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  Theme.of(context).colorScheme.primaryContainer,
                  Theme.of(context).colorScheme.secondaryContainer,
                ],
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Colección personal',
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  value: _statusFilter,
                  decoration: const InputDecoration(
                    labelText: 'Filtrar por estado',
                    border: OutlineInputBorder(),
                    filled: true,
                  ),
                  items: const ['Todos', 'Pending', 'Playing', 'Completed']
                      .map((status) => DropdownMenuItem(value: status, child: Text(status)))
                      .toList(),
                  onChanged: (value) => setState(() => _statusFilter = value ?? 'Todos'),
                ),
                const SizedBox(height: 12),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      ChoiceChip(
                        label: const Text('Todas las estrellas'),
                        selected: _ratingFilter == 0,
                        onSelected: (_) => setState(() => _ratingFilter = 0),
                      ),
                      const SizedBox(width: 8),
                      ...List.generate(5, (index) {
                        final star = index + 1;
                        return Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: ChoiceChip(
                            label: Text('$star ★'),
                            selected: _ratingFilter == star,
                            onSelected: (_) => setState(() => _ratingFilter = star),
                          ),
                        );
                      }),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : games.isEmpty
                    ? RefreshIndicator(
                        onRefresh: _loadGames,
                        child: ListView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          children: const [
                            SizedBox(height: 120),
                            Center(
                              child: Text(
                                'No hay videojuegos.\nPresiona + para agregar uno.',
                                textAlign: TextAlign.center,
                                style: TextStyle(fontSize: 16, color: Colors.grey),
                              ),
                            ),
                          ],
                        ),
                      )
                    : RefreshIndicator(
                        onRefresh: _loadGames,
                        child: ListView.builder(
                          physics: const AlwaysScrollableScrollPhysics(),
                          itemCount: games.length,
                          itemBuilder: (context, index) {
                            final game = games[index];
                            return _GameCard(
                              game: game,
                              accentColor: _ratingColor(game.rating),
                              onEdit: () => _openGameForm(game: game),
                              onDelete: () => _deleteGame(game.id!, game.title),
                            );
                          },
                        ),
                      ),
          ),
        ],
      ),
    );
  }
}

class _GameCard extends StatelessWidget {
  const _GameCard({
    required this.game,
    required this.accentColor,
    required this.onEdit,
    required this.onDelete,
  });

  final Game game;
  final Color accentColor;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  String _statusLabel(String status) {
    switch (status) {
      case 'Pending':
        return 'Pendiente';
      case 'Playing':
        return 'Jugando';
      case 'Completed':
        return 'Completado';
      default:
        return status;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      elevation: 5,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          border: Border(left: BorderSide(color: accentColor, width: 6)),
        ),
        child: ListTile(
          leading: CircleAvatar(
            backgroundColor: accentColor,
            child: Text(
              game.rating.toStringAsFixed(0),
              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
            ),
          ),
          title: Text(
            game.title,
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
          subtitle: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 4),
              Text('${game.platform}  •  ${game.genre ?? 'Sin género'}'),
              const SizedBox(height: 6),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  Chip(
                    label: Text(_statusLabel(game.status)),
                    backgroundColor: accentColor,
                    labelStyle: const TextStyle(color: Colors.white),
                    padding: EdgeInsets.zero,
                  ),
                  Chip(
                    label: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: List.generate(5, (index) {
                        final filled = index < game.rating.round();
                        return Icon(
                          filled ? Icons.star : Icons.star_border,
                          color: accentColor,
                          size: 16,
                        );
                      }),
                    ),
                  ),
                ],
              ),
            ],
          ),
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                onPressed: onEdit,
                icon: const Icon(Icons.edit),
              ),
              IconButton(
                onPressed: onDelete,
                icon: const Icon(Icons.delete_outline, color: Colors.redAccent),
              ),
            ],
          ),
        ),
      ),
    );
  }
}