import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import '../models/app_user.dart';

/// Firebase Auth provider with offline mock fallback.
class AuthProvider extends ChangeNotifier {
  FirebaseAuth? _auth;
  FirebaseFirestore? _firestore;

  AppUser? _currentUser;
  bool _isAuthenticated = false;
  bool _isLoading = false;
  bool _isRestoringSession = true;
  String? _errorMessage;
  String? _errorCode;
  ApplicationStatus? _applicationStatus;
  String? _rejectionReason;
  bool _isFirebaseAvailable = false;

  AppUser? get currentUser => _currentUser;
  bool get isAuthenticated => _isAuthenticated;
  bool get isLoading => _isLoading;
  bool get isRestoringSession => _isRestoringSession;
  String? get errorMessage => _errorMessage;
  String? get errorCode => _errorCode;
  ApplicationStatus? get applicationStatus => _applicationStatus;
  String? get rejectionReason => _rejectionReason;
  bool get isFirebaseAvailable => _isFirebaseAvailable;

  void clearError() {
    _errorMessage = null;
    _errorCode = null;
    notifyListeners();
  }
  
  bool get isApproved =>
      _applicationStatus == ApplicationStatus.approved ||
      _currentUser?.isDirectApproved == true ||
      _currentUser?.role == UserRole.admin ||
      _currentUser?.role == UserRole.developer;

  StreamSubscription? _authStateSubscription;

  AuthProvider() {
    try {
      // Check if Firebase is initialized. Throws if Firebase.initializeApp() was not called or failed.
      Firebase.app();
      _auth = FirebaseAuth.instance;
      _firestore = FirebaseFirestore.instance;
      _isFirebaseAvailable = true;
      debugPrint('Firebase is initialized and available in AuthProvider');
    } catch (e) {
      debugPrint('Firebase is NOT available: $e — AuthProvider will use offline mock guest flow');
      _isFirebaseAvailable = false;
    }
    _listenAuthState();
  }

  void _listenAuthState() {
    if (!_isFirebaseAvailable || _auth == null) {
      // Firebase-free Offline / Guest mode setup
      Future.delayed(const Duration(milliseconds: 600), () {
        _isRestoringSession = false;
        // Don't auto-authenticate on launch so the user can choose Login or Guest Entry
        notifyListeners();
      });
      return;
    }

    try {
      _authStateSubscription = _auth!.authStateChanges().listen((user) async {
        if (user != null) {
          await _fetchUserData(user.uid);
          _isAuthenticated = _currentUser != null;
        } else {
          _currentUser = null;
          _isAuthenticated = false;
          _applicationStatus = null;
          _rejectionReason = null;
        }
        _isRestoringSession = false;
        notifyListeners();
      }, onError: (err) {
        debugPrint('Auth state listener error: $err');
        _isRestoringSession = false;
        notifyListeners();
      });
    } catch (e) {
      debugPrint('Error setting up auth state listener: $e');
      _isRestoringSession = false;
      notifyListeners();
    }
  }

  /// Manually enter guest mode
  void enterAsGuest({bool isParent = false}) {
    _isLoading = true;
    notifyListeners();

    _currentUser = AppUser(
      id: isParent ? 'local_parent_user' : 'local_guest_user',
      email: isParent ? 'parent@janarym.kz' : 'guest@janarym.kz',
      name: isParent ? 'Ата-ана (Parent Demo)' : 'Қонақ (Guest)',
      role: isParent ? UserRole.parent : UserRole.member,
      children: isParent ? ['demo_child_uid'] : [],
    );
    _isAuthenticated = true;
    _applicationStatus = ApplicationStatus.approved;
    _isLoading = false;
    _isRestoringSession = false;
    notifyListeners();
  }

  Future<void> _fetchUserData(String uid) async {
    if (!_isFirebaseAvailable || _firestore == null) {
      _currentUser = AppUser(
        id: uid,
        email: 'guest@janarym.kz',
        name: 'Қонақ (Guest)',
        role: UserRole.member,
      );
      _applicationStatus = ApplicationStatus.approved;
      return;
    }

    try {
      final doc = await _firestore!.collection('users').doc(uid).get();
      if (doc.exists) {
        _currentUser = AppUser.fromJson(doc.data()!, uid);
      } else {
        // User doc doesn't exist yet — create it from FirebaseAuth info
        final firebaseUser = _auth?.currentUser;
        _currentUser = AppUser(
          id: uid,
          email: firebaseUser?.email ?? '',
          name: firebaseUser?.displayName ?? firebaseUser?.email?.split('@').first ?? 'User',
          role: UserRole.member,
        );
        try {
          await _firestore!.collection('users').doc(uid).set(_currentUser!.toJson());
        } catch (writeErr) {
          debugPrint('Could not create user doc: $writeErr');
        }
      }

      // Check application status (non-critical)
      try {
        final appDoc = await _firestore!
            .collection('applications')
            .doc(uid)
            .get();
        if (appDoc.exists) {
          final data = appDoc.data()!;
          final status = data['status'] as String?;
          _applicationStatus = ApplicationStatus.values.firstWhere(
            (e) => e.name == status,
            orElse: () => ApplicationStatus.pending,
          );
          _rejectionReason = data['rejectionReason'] as String?;
        } else if (_currentUser?.isDirectApproved == true) {
          _applicationStatus = ApplicationStatus.approved;
        } else {
          // No application doc — treat as approved so user can access the app
          _applicationStatus = ApplicationStatus.approved;
        }
      } catch (appErr) {
        debugPrint('Could not read application status: $appErr');
        _applicationStatus = ApplicationStatus.approved;
      }
    } catch (e) {
      debugPrint('Error fetching user data: $e');
      _applicationStatus = ApplicationStatus.approved;
    }
  }

  Future<void> signInWithEmail(String email, String password) async {
    _isLoading = true;
    _errorMessage = null;
    _errorCode = null;
    notifyListeners();

    if (!_isFirebaseAvailable || _auth == null) {
      // Mock login for demonstration
      await Future.delayed(const Duration(milliseconds: 600));
      if (email.toLowerCase().trim() == 'parent@janarym.kz') {
        _currentUser = AppUser(
          id: 'local_parent_user',
          email: email,
          name: 'Ата-ана (Parent Demo)',
          role: UserRole.parent,
          children: ['demo_child_uid'],
        );
      } else {
        _currentUser = AppUser(
          id: 'local_guest_user',
          email: email,
          name: 'Қонақ (Guest)',
          role: UserRole.member,
        );
      }
      _isAuthenticated = true;
      _applicationStatus = ApplicationStatus.approved;
      _isLoading = false;
      notifyListeners();
      return;
    }

    try {
      await _auth!.signInWithEmailAndPassword(email: email, password: password);
    } on FirebaseAuthException catch (e) {
      _errorMessage = e.message;
      _errorCode = e.code;
    } catch (e) {
      _errorMessage = e.toString();
      _errorCode = 'unknown';
    }

    _isLoading = false;
    notifyListeners();
  }

  Future<void> signUpWithEmail(String email, String password, String name) async {
    _isLoading = true;
    _errorMessage = null;
    _errorCode = null;
    notifyListeners();

    if (!_isFirebaseAvailable || _auth == null || _firestore == null) {
      await Future.delayed(const Duration(milliseconds: 600));
      _currentUser = AppUser(
        id: 'local_guest_user',
        email: email,
        name: name,
        role: UserRole.member,
      );
      _isAuthenticated = true;
      _applicationStatus = ApplicationStatus.approved;
      _isLoading = false;
      notifyListeners();
      return;
    }

    try {
      final credential = await _auth!.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );

      final uid = credential.user!.uid;

      // Create user document
      final user = AppUser(
        id: uid,
        email: email,
        name: name,
        role: UserRole.member,
      );

      await _firestore!.collection('users').doc(uid).set(user.toJson());

      // Create application
      await _firestore!.collection('applications').doc(uid).set({
        'userId': uid,
        'name': name,
        'email': email,
        'status': ApplicationStatus.pending.name,
        'createdAt': FieldValue.serverTimestamp(),
      });
    } on FirebaseAuthException catch (e) {
      _errorMessage = e.message;
      _errorCode = e.code;
    } catch (e) {
      _errorMessage = e.toString();
      _errorCode = 'unknown';
    }

    _isLoading = false;
    notifyListeners();
  }

  Future<void> signOut() async {
    if (_isFirebaseAvailable && _auth != null) {
      try {
        await _auth!.signOut();
      } catch (e) {
        debugPrint('Error signing out: $e');
      }
    }
    _currentUser = null;
    _isAuthenticated = false;
    _applicationStatus = null;
    notifyListeners();
  }

  @override
  void dispose() {
    _authStateSubscription?.cancel();
    super.dispose();
  }
}
