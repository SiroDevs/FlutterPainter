// Dart imports:
import 'dart:async';
import 'dart:developer' as developer;

// Flutter imports:
import 'package:flutter/widgets.dart';

// Package imports:
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

// Project imports:
import '../../../common/constants/pref_constants.dart';
import '../../../core/utils/app_util.dart';
import '../../../core/utils/copy_with_util.dart';
import '../../../core/utils/default_names.dart';
import '../../../domain/models/drawing/draft.dart';
import '../../../domain/models/drawing/drawing.dart';
import '../../../domain/models/export/export_options.dart';
import '../../../domain/repos/draft_repo.dart';
import '../../../domain/repos/prefs_repo.dart';
import '../../../domain/repos/project_repo.dart';
import '../../editor/bloc/editor_bloc.dart';
import '../../editor/logic/drawing/operations/exports.dart';
import '../../editor/models/editor_seed.dart';
import 'project_saver.dart';

part 'workspace_state.dart';

/// The set of open projects (tabs) and the rules for keeping their work safe.
///
/// - Every edit schedules a write of a side copy (draft), so nothing is lost.
/// - With auto-save on, edits go straight into the project's own file instead,
///   once that file has been confirmed as safe to overwrite.
/// - [commitSave] promotes the latest state into the real file and removes the
///   side copy.
@lazySingleton
class WorkspaceCubit extends Cubit<WorkspaceState> {
  WorkspaceCubit(
    this._projects,
    this._drafts,
    this._saver,
    this._prefs,
    this._factory,
  ) : super(const WorkspaceState());

  final ProjectRepo _projects;
  final DraftRepo _drafts;
  final ProjectSaver _saver;
  final PrefsRepo _prefs;
  final EditorBlocFactory _factory;

  final List<EditorBloc> _editors = [];
  final Map<EditorBloc, StreamSubscription<EditorState>> _subs = {};
  final Map<EditorBloc, Timer> _timers = {};
  final Map<EditorBloc, int> _seen = {};
  final Set<EditorBloc> _failing = {};
  int _untitled = 0;

  List<EditorBloc> get editors => List.unmodifiable(_editors);

  /// The tab being edited. There is always at least one once [init] has run.
  EditorBloc get current =>
      _editors[state.active.clamp(0, _editors.length - 1).toInt()];

  void init() {
    emit(
      state.copyWith(autoSave: _prefs.getPrefBool(PrefConstants.autoSaveKey)),
    );
    if (_editors.isEmpty) addBlank();
  }

  // ---- tabs ----------------------------------------------------------------

  EditorBloc addBlank() => addDrawing(Drawing(name: _nextUntitled()));

  EditorBloc addDrawing(
    Drawing drawing, {
    String? path,
    bool recovered = false,
    String? tabId,
  }) => _addTab(
    EditorSeed(
      tabId: tabId ?? newTabId(),
      drawing: drawing,
      filePath: path,
      recovered: recovered,
    ),
  );

  EditorBloc restore(Draft d) =>
      addDrawing(d.drawing, path: d.path, recovered: true, tabId: d.tabId);

  /// Opens a project file in a new tab, or switches to the tab already showing it.
  Future<void> openProject(String path) async {
    final existing = _tabFor(path);
    if (existing != null) return activate(_editors.indexOf(existing));
    addDrawing(await _projects.open(path), path: path);
  }

  void activate(int i) {
    if (i < 0 || i >= _editors.length) return;
    emit(state.copyWith(active: i));
  }

  /// Closes a tab and discards its side copy. Callers handle save prompts.
  /// Closing the last tab leaves a fresh blank one so the editor is never empty.
  Future<void> removeTab(EditorBloc bloc) async {
    final i = _editors.indexOf(bloc);
    if (i < 0) return;
    _editors.removeAt(i);
    _timers.remove(bloc)?.cancel();
    final subscription = _subs.remove(bloc);
    _seen.remove(bloc);
    _failing.remove(bloc);
    if (_editors.isEmpty) {
      addBlank();
    } else {
      final active = i < state.active ? state.active - 1 : state.active;
      _syncTabs(active: active.clamp(0, _editors.length - 1).toInt());
    }
    await subscription?.cancel();
    await _drafts.delete(bloc.state.tabId);
    // Close after the frame so widgets still showing it can unsubscribe first.
    WidgetsBinding.instance.addPostFrameCallback((_) => bloc.close());
  }

  /// Startup: drop the initial blank tab if other projects were opened.
  void dropPristineFirstTab() {
    if (_editors.length > 1 && _editors.first.state.isPristine) {
      removeTab(_editors.first);
    }
  }

  String _nextUntitled() {
    _untitled++;
    final settings = _prefs.getAppSettings();
    final l10n = appLocalizationsFor(
      settings.usesSystemLanguage ? null : settings.languageCode,
    );
    return _untitled == 1
        ? l10n.untitledProject
        : l10n.untitledProjectNumbered(_untitled);
  }

  EditorBloc? _tabFor(String path) {
    for (final b in _editors) {
      if (b.state.filePath == path) return b;
    }
    return null;
  }

  EditorBloc _addTab(EditorSeed seed) {
    final bloc = _factory.create(seed);
    _editors.add(bloc);
    _seen[bloc] = bloc.state.revision;
    _subs[bloc] = bloc.stream.listen((s) => _onEditorChanged(bloc, s));
    _syncTabs(active: _editors.length - 1);
    return bloc;
  }

  void _syncTabs({int? active}) => emit(
    state.copyWith(
      active: active,
      tabs: [
        for (final b in _editors)
          TabInfo(
            id: b.state.tabId,
            title: b.state.drawing.name,
            path: b.state.filePath,
            dirty: b.state.dirty,
          ),
      ],
    ),
  );

  // ---- keeping work safe -------------------------------------------------

  Future<void> setAutoSave(bool on) async {
    _prefs.setPrefBool(PrefConstants.autoSaveKey, on);
    emit(state.copyWith(autoSave: on));
    if (on) {
      for (final b in List.of(_editors)) {
        await persist(b);
      }
    }
  }

  void _onEditorChanged(EditorBloc bloc, EditorState s) {
    _syncTabs();
    if (s.revision == _seen[bloc]) return;
    _seen[bloc] = s.revision;
    _timers[bloc]?.cancel();
    _timers[bloc] = Timer(
      const Duration(milliseconds: 900),
      () => persist(bloc),
    );
  }

  /// Writes the tab's pending work somewhere safe: its own file if auto-save is
  /// on and allowed, otherwise the side copy.
  Future<void> persist(EditorBloc bloc) async {
    _timers.remove(bloc)?.cancel();
    if (!_editors.contains(bloc) || bloc.isClosed) return;
    final s = bloc.state;
    var ok = true;
    try {
      if (!s.dirty) {
        await _drafts.delete(s.tabId);
      } else if (state.autoSave && s.filePath != null && s.overwriteConfirmed) {
        await commitSave(bloc, s.filePath!);
      } else {
        ok = await _saver.writeDraft(s);
      }
    } on Exception catch (e, st) {
      // Runs from a timer: an error here would otherwise go unreported.
      developer.log(
        'Could not persist ${s.tabId}',
        name: 'WorkspaceCubit',
        error: e,
        stackTrace: st,
      );
      ok = false;
    }
    if (isClosed) return;
    if (ok) {
      _failing.remove(bloc);
    } else {
      _failing.add(bloc);
    }
    final failed = _failing.isNotEmpty;
    if (failed != state.persistFailed) {
      emit(state.copyWith(persistFailed: failed));
    }
  }

  /// Saves the tab to [path] (see [ProjectSaver.save]) and refreshes the tabs.
  Future<String> commitSave(
    EditorBloc bloc,
    String path, {
    String? name,
  }) async {
    _timers.remove(bloc)?.cancel();
    final savedPath = await _saver.save(
      bloc,
      path,
      name: name,
      options: ExportOptions.fromSettings(_prefs.getAppSettings()),
    );
    _syncTabs();
    return savedPath;
  }

  Future<List<Draft>> pendingDrafts() => _drafts.pending();

  Future<void> discardDraft(String tabId) => _drafts.delete(tabId);

  @override
  Future<void> close() async {
    for (final t in _timers.values) {
      t.cancel();
    }
    for (final s in _subs.values) {
      await s.cancel();
    }
    return super.close();
  }
}
