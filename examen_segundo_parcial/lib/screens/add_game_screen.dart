import 'package:flutter/material.dart';

import '../database/database_helper.dart';
import '../models/game.dart';

class AddGameScreen extends StatefulWidget {
  const AddGameScreen({super.key, this.game});

  final Game? game;

  @override
  State<AddGameScreen> createState() => _AddGameScreenState();
}

class _AddGameScreenState extends State<AddGameScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _genreController = TextEditingController();
  final _imageUrlController = TextEditingController();

  static const _platforms = [
    'PC',
    'PlayStation',
    'Xbox',
    'Switch',
    'Mobile',
    'Other',
  ];

  static const _statuses = ['Pending', 'Playing', 'Completed'];

  String _platform = 'PC';
  String _status = 'Pending';
  int _rating = 3;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    final game = widget.game;
    if (game != null) {
      _titleController.text = game.title;
      _genreController.text = game.genre ?? '';
      _imageUrlController.text = game.imageUrl ?? '';
      _platform = game.platform;
      _status = game.status;
      _rating = game.rating.round().clamp(1, 5);
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _genreController.dispose();
    _imageUrlController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() => _isSaving = true);

    final game = Game(
      id: widget.game?.id,
      title: _titleController.text.trim(),
      platform: _platform,
      status: _status,
      rating: _rating.toDouble(),
      genre: _genreController.text.trim().isEmpty ? null : _genreController.text.trim(),
      imageUrl: _imageUrlController.text.trim().isEmpty ? null : _imageUrlController.text.trim(),
      createdAt: widget.game?.createdAt,
    );

    if (widget.game == null) {
      await DatabaseHelper.instance.insertGame(game);
    } else {
      await DatabaseHelper.instance.updateGame(game);
    }

    if (!mounted) {
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('"${game.title}" guardado correctamente.'),
        backgroundColor: Colors.green,
      ),
    );
    Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.game != null;

    return Scaffold(
      appBar: AppBar(
        title: Text(isEditing ? 'Editar Videojuego' : 'Agregar Videojuego'),
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextFormField(
                controller: _titleController,
                decoration: const InputDecoration(
                  labelText: 'Título *',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.videogame_asset),
                ),
                validator: (value) => value == null || value.trim().isEmpty ? 'El título es obligatorio' : null,
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                value: _platform,
                decoration: const InputDecoration(
                  labelText: 'Plataforma',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.devices),
                ),
                items: _platforms.map((platform) => DropdownMenuItem(value: platform, child: Text(platform))).toList(),
                onChanged: (value) => setState(() => _platform = value ?? 'PC'),
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                value: _status,
                decoration: const InputDecoration(
                  labelText: 'Estado',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.flag_outlined),
                ),
                items: _statuses.map((status) => DropdownMenuItem(value: status, child: Text(status))).toList(),
                onChanged: (value) => setState(() => _status = value ?? 'Pending'),
              ),
              const SizedBox(height: 16),
              const Text('Calificación', style: TextStyle(fontSize: 16)),
              const SizedBox(height: 8),
              Row(
                children: List.generate(5, (index) {
                  final star = index + 1;
                  return IconButton(
                    onPressed: () => setState(() => _rating = star),
                    icon: Icon(
                      star <= _rating ? Icons.star : Icons.star_border,
                      color: Colors.amber,
                      size: 36,
                    ),
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                  );
                }),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _genreController,
                decoration: const InputDecoration(
                  labelText: 'Género (opcional)',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.category_outlined),
                ),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _imageUrlController,
                decoration: const InputDecoration(
                  labelText: 'URL de imagen (opcional)',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.image_outlined),
                ),
                keyboardType: TextInputType.url,
              ),
              const SizedBox(height: 24),
              ElevatedButton.icon(
                onPressed: _isSaving ? null : _save,
                icon: _isSaving
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.save),
                label: const Text('Guardar'),
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}