import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../main.dart';
import '../../theme/app_theme.dart';

/// Priority levels for a todo
enum Priority { low, medium, high }

extension PriorityExt on Priority {
  String get label => ['Low', 'Medium', 'High'][index];
  Color get color => [
        AppTheme.info,
        AppTheme.warning,
        AppTheme.accent,
      ][index];
  IconData get icon => [
        Icons.arrow_downward_rounded,
        Icons.remove_rounded,
        Icons.arrow_upward_rounded,
      ][index];
  int get value => index; // stored as 0,1,2
}

class TodoFormPage extends StatefulWidget {
  /// Pass an existing todo map to edit, or null to add a new one.
  final Map<String, dynamic>? todo;

  const TodoFormPage({super.key, this.todo});

  @override
  State<TodoFormPage> createState() => _TodoFormPageState();
}

class _TodoFormPageState extends State<TodoFormPage> {
  final _formKey   = GlobalKey<FormState>();
  late final TextEditingController _titleCtrl;
  late final TextEditingController _descCtrl;

  Priority _priority = Priority.medium;
  bool _loading      = false;
  bool get _isEdit   => widget.todo != null;

  @override
  void initState() {
    super.initState();
    _titleCtrl = TextEditingController(text: widget.todo?['title'] ?? '');
    _descCtrl  = TextEditingController(text: widget.todo?['description'] ?? '');
    // Restore priority from stored int (defaults to medium=1)
    final storedPriority = widget.todo?['priority'] as int? ?? 1;
    _priority = Priority.values[storedPriority.clamp(0, 2)];
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _descCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _loading = true);

    final userId = supabase.auth.currentUser!.id;
    final now    = DateTime.now().toUtc().toIso8601String();

    try {
      if (_isEdit) {
        await supabase.from('todos').update({
          'title':       _titleCtrl.text.trim(),
          'description': _descCtrl.text.trim(),
          'priority':    _priority.value,
          'updated_at':  now,
        }).eq('id', widget.todo!['id']);
        _showSnack('Task updated!');
      } else {
        await supabase.from('todos').insert({
          'user_id':     userId,
          'title':       _titleCtrl.text.trim(),
          'description': _descCtrl.text.trim(),
          'priority':    _priority.value,
          'is_done':     false,
          'created_at':  now,
          'updated_at':  now,
        });
        _showSnack('Task added!');
      }
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      _showSnack('Error: $e', isError: true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _showSnack(String msg, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(
              isError ? Icons.error_outline : Icons.check_circle_outline,
              color: isError ? AppTheme.accent : AppTheme.success,
              size: 20,
            ),
            const SizedBox(width: 10),
            Expanded(child: Text(msg)),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(gradient: AppTheme.bgGradient),
        child: SafeArea(
          child: Column(
            children: [
              _buildTopBar(),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(24),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Mode badge
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 6),
                          decoration: BoxDecoration(
                            color: (_isEdit ? AppTheme.warning : AppTheme.primary)
                                .withOpacity(0.12),
                            borderRadius: BorderRadius.circular(30),
                            border: Border.all(
                              color: (_isEdit ? AppTheme.warning : AppTheme.primary)
                                  .withOpacity(0.3),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                _isEdit
                                    ? Icons.edit_rounded
                                    : Icons.add_task_rounded,
                                size: 14,
                                color: _isEdit ? AppTheme.warning : AppTheme.primary,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                _isEdit ? 'Editing Task' : 'New Task',
                                style: GoogleFonts.inter(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: _isEdit
                                      ? AppTheme.warning
                                      : AppTheme.primary,
                                ),
                              ),
                            ],
                          ),
                        ).animate().fadeIn().slideX(begin: -0.2),
                        const SizedBox(height: 28),

                        // Title
                        _buildLabel('Task Title *'),
                        TextFormField(
                          controller: _titleCtrl,
                          style: GoogleFonts.inter(
                            color: Colors.white,
                            fontSize: 17,
                            fontWeight: FontWeight.w600,
                          ),
                          decoration: const InputDecoration(
                            hintText: 'What needs to be done?',
                            prefixIcon: Icon(Icons.task_alt_rounded),
                          ),
                          validator: (v) {
                            if (v == null || v.trim().isEmpty) {
                              return 'Title is required';
                            }
                            if (v.trim().length < 2) {
                              return 'Title must be at least 2 characters';
                            }
                            return null;
                          },
                          textCapitalization: TextCapitalization.sentences,
                        ).animate().fadeIn(delay: 100.ms).slideY(begin: 0.2),
                        const SizedBox(height: 24),

                        // Description
                        _buildLabel('Description (optional)'),
                        TextFormField(
                          controller: _descCtrl,
                          style: GoogleFonts.inter(
                            color: Colors.white,
                            fontSize: 15,
                            height: 1.6,
                          ),
                          maxLines: 6,
                          minLines: 4,
                          decoration: const InputDecoration(
                            hintText:
                                'Add details about this task...',
                            alignLabelWithHint: true,
                            prefixIcon: Padding(
                              padding: EdgeInsets.only(bottom: 80),
                              child: Icon(Icons.notes_rounded),
                            ),
                            contentPadding:
                                EdgeInsets.fromLTRB(16, 18, 16, 18),
                          ),
                          textCapitalization: TextCapitalization.sentences,
                        ).animate().fadeIn(delay: 150.ms).slideY(begin: 0.2),
                        const SizedBox(height: 24),

                        // Priority picker
                        _buildLabel('Priority'),
                        Row(
                          children: Priority.values.map((p) {
                            final selected = _priority == p;
                            return Expanded(
                              child: GestureDetector(
                                onTap: () => setState(() => _priority = p),
                                child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 200),
                                  margin: const EdgeInsets.only(right: 8),
                                  padding: const EdgeInsets.symmetric(
                                      vertical: 12),
                                  decoration: BoxDecoration(
                                    color: selected
                                        ? p.color.withOpacity(0.18)
                                        : AppTheme.darkCard,
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                      color: selected
                                          ? p.color.withOpacity(0.6)
                                          : AppTheme.darkBorder,
                                      width: selected ? 1.5 : 1,
                                    ),
                                  ),
                                  child: Column(
                                    children: [
                                      Icon(p.icon,
                                          color: selected
                                              ? p.color
                                              : Colors.white30,
                                          size: 20),
                                      const SizedBox(height: 4),
                                      Text(
                                        p.label,
                                        style: GoogleFonts.inter(
                                          fontSize: 12,
                                          fontWeight: selected
                                              ? FontWeight.w700
                                              : FontWeight.w400,
                                          color: selected
                                              ? p.color
                                              : Colors.white38,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            );
                          }).toList(),
                        ).animate().fadeIn(delay: 200.ms).slideY(begin: 0.2),
                        const SizedBox(height: 36),

                        // Save button
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          decoration: BoxDecoration(
                            gradient: _isEdit
                                ? const LinearGradient(colors: [
                                    Color(0xFFFFB84D),
                                    Color(0xFFFF8C00)
                                  ])
                                : AppTheme.primaryGradient,
                            borderRadius: BorderRadius.circular(14),
                            boxShadow: [
                              BoxShadow(
                                color: (_isEdit
                                        ? AppTheme.warning
                                        : AppTheme.primary)
                                    .withOpacity(0.35),
                                blurRadius: 20,
                                offset: const Offset(0, 8),
                              ),
                            ],
                          ),
                          child: ElevatedButton.icon(
                            onPressed: _loading ? null : _save,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.transparent,
                              shadowColor: Colors.transparent,
                            ),
                            icon: _loading
                                ? const SizedBox(
                                    width: 20,
                                    height: 20,
                                    child: CircularProgressIndicator(
                                        color: Colors.white, strokeWidth: 2),
                                  )
                                : Icon(_isEdit
                                    ? Icons.save_rounded
                                    : Icons.add_task_rounded),
                            label: Text(
                              _loading
                                  ? 'Saving...'
                                  : (_isEdit ? 'Update Task' : 'Add Task'),
                            ),
                          ),
                        ).animate().fadeIn(delay: 250.ms).slideY(begin: 0.2),
                        const SizedBox(height: 16),

                        Center(
                          child: TextButton(
                            onPressed: () => Navigator.pop(context),
                            child: Text(
                              'Cancel',
                              style: GoogleFonts.inter(
                                color: Colors.white38,
                                fontSize: 14,
                              ),
                            ),
                          ),
                        ).animate().fadeIn(delay: 300.ms),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTopBar() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(color: AppTheme.darkBorder.withOpacity(0.5)),
        ),
      ),
      child: Row(
        children: [
          IconButton(
            onPressed: () => Navigator.pop(context),
            icon: Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: AppTheme.darkCard,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppTheme.darkBorder),
              ),
              child: const Icon(Icons.arrow_back_ios_new_rounded,
                  color: Colors.white, size: 18),
            ),
          ),
          Expanded(
            child: Text(
              _isEdit ? 'Edit Task' : 'Add Task',
              textAlign: TextAlign.center,
              style: GoogleFonts.inter(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: Colors.white,
              ),
            ),
          ),
          const SizedBox(width: 48),
        ],
      ),
    ).animate().fadeIn(duration: 300.ms);
  }

  Widget _buildLabel(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8, left: 4),
      child: Text(
        text,
        style: GoogleFonts.inter(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: Colors.white54,
          letterSpacing: 0.3,
        ),
      ),
    );
  }
}
