import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:firebase_auth/firebase_auth.dart' as fb_auth;
import 'package:image_picker/image_picker.dart';

import '../models/app_models.dart';
import '../services/api_service.dart';

class AppController extends ChangeNotifier {
  AppController({
    required this.apiService,
    this.firebaseInitError,
  }) {
    if (firebaseInitError != null) {
      isAuthReady = true;
      return;
    }

    _authSubscription = fb_auth.FirebaseAuth.instance.authStateChanges().listen(
          _handleAuthStateChange,
        );
    _handleAuthStateChange(fb_auth.FirebaseAuth.instance.currentUser);
  }

  final ApiService apiService;
  final String? firebaseInitError;

  String? token;
  UserModel? user;
  ProfileStatsModel? stats;
  List<HabitModel> habits = [];
  List<FeedEventModel> feed = [];
  String? feedNextCursor;
  bool hasMoreFeed = true;
  bool isLoadingFeed = false;
  bool isLoadingMoreFeed = false;
  List<JourneyEntryModel> journey = [];
  List<MissionModel> todayMissions = [];
  Plan30Model? plan30;
  List<DuelCandidateModel> duelCandidates = [];
  WeeklyDuelModel? weeklyDuel;
  String? selectedDuelOpponentId;

  StreamSubscription<fb_auth.User?>? _authSubscription;
  bool isAuthReady = false;
  bool isLoading = false;
  String? errorMessage;

  bool get isAuthenticated => token != null;

  void _setLoading(bool value) {
    isLoading = value;
    notifyListeners();
  }

  void _setError(Object error) {
    errorMessage = error.toString().replaceFirst('Exception: ', '');
    notifyListeners();
  }

  void clearError() {
    errorMessage = null;
    notifyListeners();
  }

  Future<void> register({
    required String name,
    required String email,
    required String password,
  }) async {
    if (firebaseInitError != null) return;

    _setLoading(true);
    clearError();

    try {
      final credential =
          await fb_auth.FirebaseAuth.instance.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );

      await credential.user?.updateDisplayName(name);
      await credential.user?.getIdToken(true);
      await refreshAll();
    } catch (e) {
      _setError(e);
    } finally {
      _setLoading(false);
    }
  }

  Future<void> login({
    required String email,
    required String password,
  }) async {
    if (firebaseInitError != null) return;

    _setLoading(true);
    clearError();

    try {
      await fb_auth.FirebaseAuth.instance.signInWithEmailAndPassword(
        email: email,
        password: password,
      );
      await refreshAll();
    } catch (e) {
      _setError(e);
    } finally {
      _setLoading(false);
    }
  }

  Future<void> refreshAll() async {
    final authToken = await _getToken();
    if (authToken == null) return;

    try {
      await Future.wait([
        loadProfile(),
        loadHabits(),
        loadFeed(),
        loadInsights(),
      ]);
    } catch (_) {
      // Erros individuais ja sao tratados em cada metodo.
    }
  }

  Future<void> loadProfile() async {
    final authToken = await _getToken();
    if (authToken == null) return;

    try {
      final data = await apiService.getProfile(authToken);
      user = UserModel.fromJson(data['user'] as Map<String, dynamic>);
      stats = ProfileStatsModel.fromJson(data['stats'] as Map<String, dynamic>);
      notifyListeners();
    } catch (e) {
      _setError(e);
    }
  }

  Future<void> loadHabits() async {
    final authToken = await _getToken();
    if (authToken == null) return;

    try {
      final data = await apiService.getHabits(authToken);
      final items = data['habits'] as List<dynamic>? ?? [];
      habits = items
          .map((item) => HabitModel.fromJson(item as Map<String, dynamic>))
          .toList();
      notifyListeners();
    } catch (e) {
      _setError(e);
    }
  }

  Future<void> createHabit({
    required String title,
    required String kind,
    double? targetValue,
    String? unit,
  }) async {
    final authToken = await _getToken();
    if (authToken == null) return;

    _setLoading(true);
    clearError();

    try {
      final data = await apiService.createHabit(
        token: authToken,
        title: title,
        kind: kind,
        targetValue: targetValue,
        unit: unit,
      );

      final habitJson = data['habit'] as Map<String, dynamic>?;
      if (habitJson != null) {
        final created = HabitModel.fromJson(habitJson);
        habits = [created, ...habits.where((h) => h.id != created.id)];
        notifyListeners();
      } else {
        await loadHabits();
      }

      // Sincroniza contadores sem bloquear a interacao.
      unawaited(loadProfile());
    } catch (e) {
      _setError(e);
    } finally {
      _setLoading(false);
    }
  }

  Future<void> completeHabit(
    String habitId, {
    XFile? proofImage,
    String? mood,
    int? energy,
  }) async {
    final authToken = await _getToken();
    if (authToken == null) return;

    _setLoading(true);
    clearError();

    try {
      final data = await apiService.completeHabit(
        token: authToken,
        habitId: habitId,
        proofImage: proofImage,
        mood: mood,
        energy: energy,
      );

      final userJson = data['user'] as Map<String, dynamic>?;
      if (userJson != null) {
        user = UserModel.fromJson(userJson);
      }

      final habitJson = data['habit'] as Map<String, dynamic>?;
      if (habitJson != null) {
        final updatedHabit = HabitModel.fromJson(habitJson);
        habits = habits
            .map((h) => h.id == updatedHabit.id ? updatedHabit : h)
            .toList();
      }

      notifyListeners();

      // Atualiza dados dependentes em background para manter a UI responsiva.
      unawaited(loadProfile());
      unawaited(loadHabits());
      unawaited(loadFeed());
    } catch (e) {
      _setError(e);
    } finally {
      _setLoading(false);
    }
  }

  Future<void> deleteHabit(String habitId) async {
    final authToken = await _getToken();
    if (authToken == null) return;

    final previousHabits = [...habits];
    habits = habits.where((habit) => habit.id != habitId).toList();
    notifyListeners();

    _setLoading(true);
    clearError();

    try {
      await apiService.deleteHabit(token: authToken, habitId: habitId);
      unawaited(loadProfile());
    } catch (e) {
      habits = previousHabits;
      notifyListeners();
      _setError(e);
    } finally {
      _setLoading(false);
    }
  }

  Future<void> loadFeed({bool reset = true}) async {
    final authToken = await _getToken();
    if (authToken == null) return;

    if (reset) {
      if (isLoadingFeed) return;
      isLoadingFeed = true;
      clearError();
      feedNextCursor = null;
      hasMoreFeed = true;
      notifyListeners();
    } else {
      if (isLoadingMoreFeed || isLoadingFeed || !hasMoreFeed) return;
      isLoadingMoreFeed = true;
      notifyListeners();
    }

    try {
      final data = await apiService.getFeed(
        authToken,
        cursor: reset ? null : feedNextCursor,
        limit: 20,
      );
      final items = data['events'] as List<dynamic>? ?? [];
      final parsed = items
          .map((item) => FeedEventModel.fromJson(item as Map<String, dynamic>))
          .toList();

      if (reset) {
        feed = parsed;
      } else {
        final existingIds = feed.map((event) => event.id).toSet();
        final appended = parsed.where((event) => !existingIds.contains(event.id)).toList();
        feed = [...feed, ...appended];
      }

      final pageInfo = data['pageInfo'] as Map<String, dynamic>? ?? const {};
      feedNextCursor = pageInfo['nextCursor'] as String?;
      hasMoreFeed = pageInfo['hasMore'] as bool? ?? false;
      notifyListeners();
    } catch (e) {
      _setError(e);
    } finally {
      if (reset) {
        isLoadingFeed = false;
      } else {
        isLoadingMoreFeed = false;
      }
      notifyListeners();
    }
  }

  Future<void> loadMoreFeed() async {
    await loadFeed(reset: false);
  }

  Future<void> loadInsights() async {
    final authToken = await _getToken();
    if (authToken == null) return;

    try {
      await Future.wait([
        loadJourney(),
        loadTodayMissions(),
        loadPlan30(),
        loadDuelCandidates(),
      ]);
      await loadWeeklyDuel(opponentId: selectedDuelOpponentId);
    } catch (e) {
      _setError(e);
    }
  }

  Future<void> loadJourney({int days = 7}) async {
    final authToken = await _getToken();
    if (authToken == null) return;

    try {
      final data = await apiService.getJourney(token: authToken, days: days);
      final items = data['entries'] as List<dynamic>? ?? [];
      journey = items
          .map((item) =>
              JourneyEntryModel.fromJson(item as Map<String, dynamic>))
          .toList();
      notifyListeners();
    } catch (e) {
      _setError(e);
    }
  }

  Future<void> loadTodayMissions() async {
    final authToken = await _getToken();
    if (authToken == null) return;

    try {
      final data = await apiService.getTodayMissions(authToken);
      final items = data['missions'] as List<dynamic>? ?? [];
      todayMissions = items
          .map((item) => MissionModel.fromJson(item as Map<String, dynamic>))
          .toList();
      notifyListeners();
    } catch (e) {
      _setError(e);
    }
  }

  Future<void> loadPlan30() async {
    final authToken = await _getToken();
    if (authToken == null) return;

    try {
      final data = await apiService.getPlan30Days(authToken);
      plan30 = Plan30Model.fromJson(data);
      notifyListeners();
    } catch (e) {
      _setError(e);
    }
  }

  Future<void> loadDuelCandidates() async {
    final authToken = await _getToken();
    if (authToken == null) return;

    try {
      final data = await apiService.getDuelCandidates(authToken);
      final items = data['candidates'] as List<dynamic>? ?? [];
      duelCandidates = items
          .map((item) =>
              DuelCandidateModel.fromJson(item as Map<String, dynamic>))
          .toList();
      if (duelCandidates.isNotEmpty &&
          (selectedDuelOpponentId == null ||
              !duelCandidates.any((c) => c.userId == selectedDuelOpponentId))) {
        selectedDuelOpponentId = duelCandidates.first.userId;
      }
      notifyListeners();
    } catch (e) {
      _setError(e);
    }
  }

  Future<void> loadWeeklyDuel({String? opponentId}) async {
    final authToken = await _getToken();
    if (authToken == null) return;

    try {
      selectedDuelOpponentId = opponentId ?? selectedDuelOpponentId;
      final data = await apiService.getWeeklyDuel(
        token: authToken,
        opponentId: selectedDuelOpponentId,
      );
      final duelJson = data['duel'] as Map<String, dynamic>?;
      weeklyDuel = duelJson == null ? null : WeeklyDuelModel.fromJson(duelJson);
      notifyListeners();
    } catch (e) {
      _setError(e);
    }
  }

  Future<void> toggleLike(String eventId) async {
    final authToken = await _getToken();
    if (authToken == null) return;

    final index = feed.indexWhere((event) => event.id == eventId);
    if (index == -1) return;

    final current = feed[index];
    final nextLikedByMe = !current.likedByMe;
    final nextLikesCount = nextLikedByMe
        ? current.likesCount + 1
        : (current.likesCount > 0 ? current.likesCount - 1 : 0);

    final updated = current.copyWith(
      likedByMe: nextLikedByMe,
      likesCount: nextLikesCount,
    );

    feed = [...feed];
    feed[index] = updated;
    notifyListeners();

    try {
      await apiService.toggleLike(token: authToken, eventId: eventId);
    } catch (e) {
      feed = [...feed];
      feed[index] = current;
      notifyListeners();
      _setError(e);
    }
  }

  Future<void> deleteFeedEvent(String eventId) async {
    final authToken = await _getToken();
    if (authToken == null) return;

    final previousFeed = [...feed];
    feed = feed.where((event) => event.id != eventId).toList();
    notifyListeners();

    try {
      await apiService.deleteFeedEvent(token: authToken, eventId: eventId);
    } catch (e) {
      feed = previousFeed;
      notifyListeners();
      _setError(e);
    }
  }

  Future<void> uploadAvatar(XFile image) async {
    final authToken = await _getToken();
    if (authToken == null) return;

    _setLoading(true);
    clearError();

    try {
      final data =
          await apiService.uploadAvatar(token: authToken, image: image);
      user = UserModel.fromJson(data['user'] as Map<String, dynamic>);
      notifyListeners();
    } catch (e) {
      _setError(e);
    } finally {
      _setLoading(false);
    }
  }

  Future<void> logout() async {
    if (firebaseInitError == null) {
      await fb_auth.FirebaseAuth.instance.signOut();
    }
    token = null;
    user = null;
    stats = null;
    habits = [];
    feed = [];
    feedNextCursor = null;
    hasMoreFeed = true;
    isLoadingFeed = false;
    isLoadingMoreFeed = false;
    journey = [];
    todayMissions = [];
    plan30 = null;
    duelCandidates = [];
    weeklyDuel = null;
    selectedDuelOpponentId = null;
    errorMessage = null;
    notifyListeners();
  }

  Future<void> _handleAuthStateChange(fb_auth.User? firebaseUser) async {
    if (firebaseUser == null) {
      token = null;
      user = null;
      stats = null;
      habits = [];
      feed = [];
      isAuthReady = true;
      notifyListeners();
      return;
    }

    try {
      token = await firebaseUser.getIdToken();
      isAuthReady = true;
      notifyListeners();
      unawaited(refreshAll());
    } catch (e) {
      _setError(e);
    } finally {
      isAuthReady = true;
      notifyListeners();
    }
  }

  Future<String?> _getToken() async {
    final firebaseUser = fb_auth.FirebaseAuth.instance.currentUser;
    if (firebaseUser == null) {
      token = null;
      return null;
    }

    token = await firebaseUser.getIdToken();
    return token;
  }

  @override
  void dispose() {
    _authSubscription?.cancel();
    super.dispose();
  }
}
