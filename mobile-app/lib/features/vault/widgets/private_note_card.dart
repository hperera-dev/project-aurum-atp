import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../data/private_note_repository.dart';
import '../models/jewellery_item.dart';

class PrivateNoteCard extends StatefulWidget {
  const PrivateNoteCard({super.key, required this.item, required this.notes});
  final JewelleryItem item;
  final PrivateNoteRepository notes;

  @override
  State<PrivateNoteCard> createState() => _PrivateNoteCardState();
}

enum _Mode { viewing, editing, saving, failed, saved }

class _PrivateNoteCardState extends State<PrivateNoteCard> {
  final _draft = TextEditingController();
  late String _note = widget.notes.read(widget.item);
  _Mode _mode = _Mode.viewing;

  @override
  void dispose() {
    _draft.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    FocusScope.of(context).unfocus();
    setState(() => _mode = _Mode.saving);
    try {
      final saved = await widget.notes.updatePrivateNote(
        assetUuid: widget.item.assetUuid,
        privateNote: _draft.text,
      );
      if (!mounted) return;
      setState(() {
        _note = saved;
        _mode = _Mode.saved;
      });
    } catch (_) {
      if (mounted) setState(() => _mode = _Mode.failed);
    }
  }

  @override
  Widget build(BuildContext context) {
    final saving = _mode == _Mode.saving;
    return PopScope(
      canPop: !saving,
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: const Color(0xFFFFF0E9),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.softBlush),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(Icons.lock_outline, color: AppColors.burgundy, size: 21),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Private note',
                    style: TextStyle(
                      color: AppColors.burgundy,
                      fontSize: 19,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            const Text('For you only. Never shared with retailers.'),
            const SizedBox(height: 16),
            if (_mode == _Mode.viewing || _mode == _Mode.saved) ...[
              Text(
                _note.isEmpty ? 'No note yet' : _note,
                style: const TextStyle(fontSize: 16, height: 1.45),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 12,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  OutlinedButton.icon(
                    icon: const Icon(Icons.edit_outlined, size: 18),
                    label: Text(_note.isEmpty ? 'Add note' : 'Edit note'),
                    onPressed: () {
                      _draft.text = _note;
                      setState(() => _mode = _Mode.editing);
                    },
                  ),
                  if (_mode == _Mode.saved)
                    Semantics(
                      liveRegion: true,
                      child: Text(
                        'Note saved',
                        style: TextStyle(color: AppColors.burgundy),
                      ),
                    ),
                ],
              ),
            ] else ...[
              TextField(
                controller: _draft,
                autofocus: true,
                enabled: !saving,
                minLines: 3,
                maxLines: 6,
                keyboardType: TextInputType.multiline,
                scrollPadding: const EdgeInsets.only(bottom: 100),
                decoration: const InputDecoration(
                  hintText: 'Write a private note',
                ),
              ),
              if (_mode == _Mode.failed)
                Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: Semantics(
                    liveRegion: true,
                    child: Text(
                      'Could not save your note. Please try again.',
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                  ),
                ),
              const SizedBox(height: 12),
              Align(
                alignment: Alignment.centerRight,
                child: Wrap(
                  spacing: 12,
                  children: [
                    TextButton(
                      onPressed: saving
                          ? null
                          : () {
                              _draft.clear();
                              setState(() => _mode = _Mode.viewing);
                            },
                      child: const Text('Cancel'),
                    ),
                    FilledButton(
                      onPressed: saving ? null : _save,
                      child: Text(saving ? 'Saving…' : 'Save'),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
