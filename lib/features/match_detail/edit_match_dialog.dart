import 'package:material_ui/material_ui.dart';

import '../../data/local/database.dart';
import '../../data/repository.dart';
import '../../domain/models/attack_direction.dart';

class EditMatchDialog extends StatefulWidget {
  final Match match;

  const EditMatchDialog({super.key, required this.match});

  @override
  State<EditMatchDialog> createState() => _EditMatchDialogState();
}

class _EditMatchDialogState extends State<EditMatchDialog> {
  late final TextEditingController _title;
  late final TextEditingController _position;
  late final TextEditingController _scoreFor;
  late final TextEditingController _scoreAgainst;
  late final TextEditingController _goals;
  late final TextEditingController _assists;
  late final TextEditingController _rating;
  late final TextEditingController _notes;

  @override
  void initState() {
    super.initState();
    final m = widget.match;
    _title = TextEditingController(text: m.title);
    _position = TextEditingController(text: m.position);
    _scoreFor = TextEditingController(text: m.hasScore ? '${m.scoreFor}' : '');
    _scoreAgainst = TextEditingController(
      text: m.hasScore ? '${m.scoreAgainst}' : '',
    );
    _goals = TextEditingController(text: '${m.goals}');
    _assists = TextEditingController(text: '${m.assists}');
    _rating = TextEditingController(
      text: m.rating == null ? '' : '${m.rating}',
    );
    _notes = TextEditingController(text: m.notes);
  }

  @override
  void dispose() {
    // Disposing in State ensures controllers outlive the dialog exit transition.
    _title.dispose();
    _position.dispose();
    _scoreFor.dispose();
    _scoreAgainst.dispose();
    _goals.dispose();
    _assists.dispose();
    _rating.dispose();
    _notes.dispose();
    super.dispose();
  }

  void _save() {
    int parse(TextEditingController c) =>
        (int.tryParse(c.text.trim()) ?? 0).clamp(0, 999).toInt();
    final ratingText = _rating.text.trim().replaceAll(',', '.');
    final parsedRating = ratingText.isEmpty
        ? null
        : double.tryParse(ratingText)?.clamp(1, 10).toDouble();
    Navigator.pop(
      context,
      MatchFormData(
        title: _title.text.trim().isEmpty
            ? widget.match.title
            : _title.text.trim(),
        position: _position.text.trim(),
        scoreRecorded:
            _scoreFor.text.trim().isNotEmpty ||
            _scoreAgainst.text.trim().isNotEmpty,
        scoreFor: parse(_scoreFor),
        scoreAgainst: parse(_scoreAgainst),
        goals: parse(_goals),
        assists: parse(_assists),
        rating: parsedRating,
        notes: _notes.text.trim(),
        attackDirection: attackDirectionFromCode(widget.match.attackDirection),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Edit Match'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _title,
              decoration: const InputDecoration(labelText: 'Judul match'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _position,
              decoration: const InputDecoration(labelText: 'Posisi'),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _scoreFor,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Skor tim',
                      hintText: '—',
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    controller: _scoreAgainst,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Skor lawan',
                      hintText: '—',
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _goals,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Gol'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    controller: _assists,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Assist'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _rating,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: const InputDecoration(
                labelText: 'Rating pribadi (1–10)',
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _notes,
              maxLines: 2,
              decoration: const InputDecoration(labelText: 'Catatan'),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Batal'),
        ),
        FilledButton(onPressed: _save, child: const Text('Simpan')),
      ],
    );
  }
}
