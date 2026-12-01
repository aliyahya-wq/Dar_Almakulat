import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../models/cooking_video.dart';
import '../services/local_storage_service.dart';
import '../services/supabase_service.dart';

/// مزوّد فيديوهات تعلم الطبخ
/// يعمل مع Supabase، ومع تخزين محلي احتياطي إن لم يُنشأ جدول الفيديوهات بعد.
class CookingVideoProvider extends ChangeNotifier {
  static const String _localKey = 'cooking_videos_local';

  List<CookingVideoModel> _videos = [];
  bool _isLoading = false;
  String? _errorMessage;
  bool _schemaMissing = false;
  bool _usingLocalFallback = false;

  List<CookingVideoModel> get videos => _videos;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  /// هل جدول cooking_videos غير موجود في قاعدة البيانات؟
  bool get schemaMissing => _schemaMissing;

  /// هل نستخدم التخزين المحلي بديلاً عن قاعدة البيانات؟
  bool get usingLocalFallback => _usingLocalFallback;

  /// الفيديوهات المعتمدة فقط
  List<CookingVideoModel> get approvedVideos =>
      _videos.where((v) => v.isApproved).toList();

  /// فيديوهات شيف معيّن
  List<CookingVideoModel> byChef(String chefId) =>
      _videos.where((v) => v.chefId == chefId).toList();

  Future<void> init() async {
    await refresh();
  }

  Future<void> refresh() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      _videos = await SupabaseService.getCookingVideos();
      _schemaMissing = false;
      _usingLocalFallback = false;
    } catch (e) {
      final isMissingTable = _isMissingTableError(e);
      _schemaMissing = isMissingTable;
      if (isMissingTable) {
        _usingLocalFallback = true;
        _videos = _loadLocal();
        _errorMessage =
            'جدول الفيديوهات غير مُهيّأ بعد — الفيديوهات محفوظة على هذا الجهاز فقط. '
            'شغّل ملف SQL المرفق في Supabase للمشاركة مع الجميع.';
      } else {
        _errorMessage = e.toString().replaceFirst('Exception: ', '');
        _videos = [];
      }
    }
    _isLoading = false;
    notifyListeners();
  }

  bool _isMissingTableError(dynamic e) {
    final msg = e.toString().toLowerCase();
    return msg.contains('cooking_videos') ||
        msg.contains('pgrst205') ||
        msg.contains('could not find the table');
  }

  List<CookingVideoModel> _loadLocal() {
    try {
      final raw = LocalStorageService.getString(_localKey);
      if (raw == null || raw.isEmpty) return [];
      final decoded = jsonDecode(raw) as List<dynamic>;
      return decoded
          .map((e) =>
              CookingVideoModel.fromMap(Map<String, dynamic>.from(e as Map)))
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> _persistLocal() async {
    try {
      await LocalStorageService.saveString(
        _localKey,
        jsonEncode(_videos.map((v) => v.toMap()).toList()),
      );
    } catch (_) {}
  }

  Future<CookingVideoModel> addVideo(CookingVideoModel video) async {
    if (_usingLocalFallback) {
      final saved = video.copyWith(
        id: video.id.isEmpty
            ? 'local_${DateTime.now().microsecondsSinceEpoch}'
            : video.id,
      );
      _videos.insert(0, saved);
      await _persistLocal();
      notifyListeners();
      return saved;
    }
    try {
      final saved = await SupabaseService.addCookingVideo(video);
      _videos.insert(0, saved);
      notifyListeners();
      return saved;
    } catch (e) {
      if (!_isMissingTableError(e)) rethrow;
      _usingLocalFallback = true;
      _schemaMissing = true;
      return addVideo(video);
    }
  }

  Future<CookingVideoModel> updateVideo(CookingVideoModel video) async {
    if (_usingLocalFallback) {
      final index = _videos.indexWhere((v) => v.id == video.id);
      if (index != -1) _videos[index] = video;
      await _persistLocal();
      notifyListeners();
      return video;
    }
    try {
      final saved = await SupabaseService.updateCookingVideo(video);
      final index = _videos.indexWhere((v) => v.id == video.id);
      if (index != -1) {
        _videos[index] = saved;
      }
      notifyListeners();
      return saved;
    } catch (e) {
      if (!_isMissingTableError(e)) rethrow;
      _usingLocalFallback = true;
      _schemaMissing = true;
      return updateVideo(video);
    }
  }

  Future<bool> deleteVideo(String id) async {
    if (_usingLocalFallback) {
      _videos.removeWhere((v) => v.id == id);
      await _persistLocal();
      notifyListeners();
      return true;
    }
    try {
      final ok = await SupabaseService.deleteCookingVideo(id);
      if (ok) {
        _videos.removeWhere((v) => v.id == id);
        notifyListeners();
      }
      return ok;
    } catch (e) {
      if (!_isMissingTableError(e)) return false;
      _usingLocalFallback = true;
      _schemaMissing = true;
      return deleteVideo(id);
    }
  }

  /// رفع فيديو محلي إلى التخزين وإرجاع الرابط العام
  Future<String> uploadLocalVideo(Uint8List bytes, String path) {
    return SupabaseService.uploadVideo(bytes, path);
  }

  Future<void> incrementViews(String id) async {
    if (!_usingLocalFallback) {
      await SupabaseService.incrementVideoViews(id);
    }
    final index = _videos.indexWhere((v) => v.id == id);
    if (index != -1) {
      _videos[index] = _videos[index].copyWith(views: _videos[index].views + 1);
      if (_usingLocalFallback) await _persistLocal();
      notifyListeners();
    }
  }
}
