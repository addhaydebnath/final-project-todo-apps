import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:flutter_animate/flutter_animate.dart';
import 'package:intl/intl.dart';

import '../../main.dart';
import '../../theme/app_theme.dart';
import '../auth/login_page.dart';
import '../todos/todo_form_page.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  List<Map<String, dynamic>> _todos = [];
  bool _loading = true;
  String? _userEmail;
  String _filter = 'all'; // 'all' | 'active' | 'done'

  @override
  void initState() {
    super.initState();
    _userEmail = supabase.auth.currentUser?.email;
    _fetchTodos();
  }

  // ── Data ────────────────────────────────────────────────────
  Future<void> _fetchTodos() async {
    setState(() => _loading = true);
    try {
      final data = await supabase
          .from('todos')
          .select()
          .order('created_at', ascending: false);
      if (mounted) {
        setState(() => _todos = List<Map<String, dynamic>>.from(data));
      }
    } catch (e) {
      _showSnack('Failed to load tasks: $e', isError: true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _toggleDone(Map<String, dynamic> todo) async {
    final newDone = !(todo['is_done'] as bool? ?? false);
    try {
      await supabase.from('todos').update({
        'is_done': newDone,
        'updated_at': DateTime.now().toUtc().toIso8601String()
      }).eq('id', todo['id']);
      _fetchTodos();
    } catch (e) {
      _showSnack('Update failed: $e', isError: true);
    }
  }

  Future<void> _deleteTodo(String id) async {
    final confirmed = await _confirmDelete();
    if (!confirmed) return;
    try {
      await supabase.from('todos').delete().eq('id', id);
      _showSnack('Task deleted');
      _fetchTodos();
    } catch (e) {
      _showSnack('Delete failed: $e', isError: true);
    }
  }

  Future<bool> _confirmDelete() async {
    return await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            backgroundColor: AppTheme.darkCard,
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            title: Text('Delete Task?',
                style: GoogleFonts.inter(
                    fontWeight: FontWeight.w700, color: Colors.white)),
            content: Text('This action cannot be undone.',
                style: GoogleFonts.inter(color: Colors.white54)),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: Text('Cancel',
                    style: GoogleFonts.inter(color: Colors.white38)),
              ),
              TextButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: Text('Delete',
                    style: GoogleFonts.inter(
                        color: AppTheme.accent, fontWeight: FontWeight.w700)),
              ),
            ],
          ),
        ) ??
        false;
  }

  Future<void> _logout() async {
    final confirmed = await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            backgroundColor: AppTheme.darkCard,
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            title: Text('Logout?',
                style: GoogleFonts.inter(
                    fontWeight: FontWeight.w700, color: Colors.white)),
            content: Text('You will be signed out.',
                style: GoogleFonts.inter(color: Colors.white54)),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: Text('Cancel',
                    style: GoogleFonts.inter(color: Colors.white38)),
              ),
              TextButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: Text('Logout',
                    style: GoogleFonts.inter(
                        color: AppTheme.accent, fontWeight: FontWeight.w700)),
              ),
            ],
          ),
        ) ??
        false;

    if (!confirmed) return;
    await supabase.auth.signOut();
    if (mounted) {
      Navigator.pushReplacement(
        context,
        PageRouteBuilder(
          pageBuilder: (_, __, ___) => const LoginPage(),
          transitionDuration: const Duration(milliseconds: 500),
          transitionsBuilder: (_, anim, __, child) =>
              FadeTransition(opacity: anim, child: child),
        ),
      );
    }
  }

  void _openTodoForm({Map<String, dynamic>? todo}) async {
    final result = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => TodoFormPage(todo: todo)),
    );
    if (result == true) _fetchTodos();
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

  String _formatDate(String? dateStr) {
    if (dateStr == null) return '';
    try {
      final dt = DateTime.parse(dateStr).toLocal();
      return DateFormat('MMM d · h:mm a').format(dt);
    } catch (_) {
      return '';
    }
  }

  List<Map<String, dynamic>> get _filteredTodos {
    if (_filter == 'active') {
      return _todos.where((t) => !(t['is_done'] as bool? ?? false)).toList();
    }
    if (_filter == 'done') {
      return _todos.where((t) => t['is_done'] as bool? ?? false).toList();
    }
    return _todos;
  }

  int get _doneCount =>
      _todos.where((t) => t['is_done'] as bool? ?? false).length;
  int get _totalCount => _todos.length;

  // ── Build ────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(gradient: AppTheme.bgGradient),
        child: SafeArea(
          child: Column(
            children: [
              _buildHeader(),
              if (_todos.isNotEmpty) _buildProgressBar(),
              _buildFilterBar(),
              Expanded(
                child: _loading
                    ? const Center(
                        child:
                            CircularProgressIndicator(color: AppTheme.primary),
                      )
                    : _filteredTodos.isEmpty
                        ? _buildEmpty()
                        : _buildTodoList(),
              ),
            ],
          ),
        ),
      ),
      floatingActionButton: _buildFAB(),
    );
  }

  // ── Header ───────────────────────────────────────────────────
  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.fromLTRB(24, 20, 24, 16),
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(color: AppTheme.darkBorder.withOpacity(0.5)),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              gradient: AppTheme.primaryGradient,
              shape: BoxShape.circle,
            ),
            child: Center(
              child: Text(
                (_userEmail?.isNotEmpty == true)
                    ? _userEmail![0].toUpperCase()
                    : '?',
                style: GoogleFonts.inter(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                ),
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'My Tasks',
                  style: GoogleFonts.inter(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
                Text(
                  '$_doneCount of $_totalCount completed',
                  style: GoogleFonts.inter(
                    fontSize: 12,
                    color: Colors.white38,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: _logout,
            tooltip: 'Logout',
            icon: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AppTheme.accent.withOpacity(0.12),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                    color: AppTheme.accent.withOpacity(0.3), width: 1),
              ),
              child: const Icon(Icons.logout_rounded,
                  color: AppTheme.accent, size: 20),
            ),
          ),
        ],
      ),
    ).animate().fadeIn(duration: 400.ms);
  }

  // ── Progress bar ─────────────────────────────────────────────
  Widget _buildProgressBar() {
    final progress = _totalCount == 0 ? 0.0 : _doneCount / _totalCount;
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 12, 24, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Progress',
                  style:
                      GoogleFonts.inter(fontSize: 12, color: Colors.white38)),
              Text('${(progress * 100).round()}%',
                  style: GoogleFonts.inter(
                      fontSize: 12,
                      color: AppTheme.primary,
                      fontWeight: FontWeight.w600)),
            ],
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 6,
              backgroundColor: AppTheme.darkBorder,
              valueColor: const AlwaysStoppedAnimation<Color>(AppTheme.primary),
            ),
          ),
        ],
      ),
    ).animate().fadeIn(delay: 100.ms);
  }

  // ── Filter bar ───────────────────────────────────────────────
  Widget _buildFilterBar() {
    const filters = [
      ('all', 'All'),
      ('active', 'Active'),
      ('done', 'Done'),
    ];
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 14, 24, 4),
      child: Row(
        children: filters.map((f) {
          final selected = _filter == f.$1;
          return Expanded(
            child: GestureDetector(
              onTap: () => setState(() => _filter = f.$1),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                margin: const EdgeInsets.only(right: 8),
                padding: const EdgeInsets.symmetric(vertical: 9),
                decoration: BoxDecoration(
                  color: selected
                      ? AppTheme.primary.withOpacity(0.15)
                      : AppTheme.darkCard,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: selected
                        ? AppTheme.primary.withOpacity(0.5)
                        : AppTheme.darkBorder,
                    width: selected ? 1.5 : 1,
                  ),
                ),
                child: Text(
                  f.$2,
                  textAlign: TextAlign.center,
                  style: GoogleFonts.inter(
                    fontSize: 13,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w400,
                    color: selected ? AppTheme.primary : Colors.white38,
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    ).animate().fadeIn(delay: 150.ms);
  }

  // ── Empty state ──────────────────────────────────────────────
  Widget _buildEmpty() {
    final msg = _filter == 'done'
        ? ('No completed tasks yet', 'Finish something to see it here!')
        : _filter == 'active'
            ? ('All done!', 'You have no pending tasks 🎉')
            : ('No tasks yet', 'Tap + to add your first task');

    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 90,
            height: 90,
            decoration: BoxDecoration(
              color: AppTheme.primary.withOpacity(0.1),
              shape: BoxShape.circle,
              border: Border.all(
                  color: AppTheme.primary.withOpacity(0.2), width: 1.5),
            ),
            child: const Icon(Icons.checklist_rounded,
                color: AppTheme.primary, size: 42),
          ).animate().scale(duration: 600.ms, curve: Curves.elasticOut),
          const SizedBox(height: 24),
          Text(
            msg.$1,
            style: GoogleFonts.inter(
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: Colors.white70,
            ),
          ).animate().fadeIn(delay: 200.ms),
          const SizedBox(height: 10),
          Text(
            msg.$2,
            style: GoogleFonts.inter(fontSize: 13, color: Colors.white30),
          ).animate().fadeIn(delay: 300.ms),
        ],
      ),
    );
  }

  // ── Todo list ─────────────────────────────────────────────────
  Widget _buildTodoList() {
    final list = _filteredTodos;
    return RefreshIndicator(
      color: AppTheme.primary,
      backgroundColor: AppTheme.darkCard,
      onRefresh: _fetchTodos,
      child: ListView.builder(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 100),
        itemCount: list.length,
        itemBuilder: (ctx, i) => _buildTodoCard(list[i], i),
      ),
    );
  }

  Widget _buildTodoCard(Map<String, dynamic> todo, int index) {
    final title = todo['title'] as String? ?? 'Untitled';
    final desc = todo['description'] as String? ?? '';
    final isDone = todo['is_done'] as bool? ?? false;
    final priority = (todo['priority'] as int? ?? 1).clamp(0, 2);
    final pEnum = Priority.values[priority];
    final createdAt = todo['created_at'] as String?;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        gradient: AppTheme.cardGradient,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isDone
              ? AppTheme.darkBorder.withOpacity(0.5)
              : AppTheme.darkBorder,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.15),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(18),
        child: Column(
          children: [
            // Priority accent bar
            Container(
              height: 3,
              decoration: BoxDecoration(
                color: isDone ? AppTheme.darkBorder : pEnum.color,
                boxShadow: isDone
                    ? []
                    : [
                        BoxShadow(
                            color: pEnum.color.withOpacity(0.4), blurRadius: 6),
                      ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 14, 10, 14),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Checkbox
                  GestureDetector(
                    onTap: () => _toggleDone(todo),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 250),
                      width: 26,
                      height: 26,
                      margin: const EdgeInsets.only(top: 2),
                      decoration: BoxDecoration(
                        color: isDone
                            ? AppTheme.primary.withOpacity(0.2)
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color:
                              isDone ? AppTheme.primary : AppTheme.darkBorder,
                          width: 2,
                        ),
                      ),
                      child: isDone
                          ? const Icon(Icons.check_rounded,
                              color: AppTheme.primary, size: 16)
                          : null,
                    ),
                  ),
                  const SizedBox(width: 14),
                  // Content
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: GoogleFonts.inter(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: isDone ? Colors.white38 : Colors.white,
                            decoration:
                                isDone ? TextDecoration.lineThrough : null,
                            decorationColor: Colors.white38,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        if (desc.isNotEmpty) ...[
                          const SizedBox(height: 4),
                          Text(
                            desc,
                            style: GoogleFonts.inter(
                              fontSize: 13,
                              color: isDone ? Colors.white24 : Colors.white38,
                              height: 1.4,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            // Priority badge
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 8, vertical: 3),
                              decoration: BoxDecoration(
                                color: pEnum.color.withOpacity(0.1),
                                borderRadius: BorderRadius.circular(6),
                                border: Border.all(
                                    color: pEnum.color.withOpacity(0.3)),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(pEnum.icon,
                                      size: 10, color: pEnum.color),
                                  const SizedBox(width: 3),
                                  Text(
                                    pEnum.label,
                                    style: GoogleFonts.inter(
                                      fontSize: 10,
                                      color: pEnum.color,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            Icon(Icons.access_time_rounded,
                                size: 11, color: Colors.white70),
                            const SizedBox(width: 3),
                            Text(
                              _formatDate(createdAt),
                              style: GoogleFonts.inter(
                                  fontSize: 11, color: Colors.white70),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  // Actions column
                  Column(
                    children: [
                      _actionBtn(
                        icon: Icons.edit_rounded,
                        color: AppTheme.primary,
                        onTap: () => _openTodoForm(todo: todo),
                        tooltip: 'Edit',
                      ),
                      const SizedBox(height: 6),
                      _actionBtn(
                        icon: Icons.delete_rounded,
                        color: AppTheme.accent,
                        onTap: () => _deleteTodo(todo['id']),
                        tooltip: 'Delete',
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    )
        .animate(delay: (index * 50).ms)
        .fadeIn(duration: 350.ms)
        .slideY(begin: 0.12);
  }

  Widget _actionBtn({
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
    required String tooltip,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Tooltip(
        message: tooltip,
        child: Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            color: color.withOpacity(0.1),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: color.withOpacity(0.25)),
          ),
          child: Icon(icon, color: color, size: 17),
        ),
      ),
    );
  }

  // ── FAB ──────────────────────────────────────────────────────
  Widget _buildFAB() {
    return Container(
      decoration: BoxDecoration(
        gradient: AppTheme.primaryGradient,
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: AppTheme.primary.withOpacity(0.45),
            blurRadius: 24,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: FloatingActionButton(
        onPressed: () => _openTodoForm(),
        backgroundColor: Colors.transparent,
        elevation: 0,
        child: const Icon(Icons.add_rounded, size: 28),
      ),
    );
  }
}
