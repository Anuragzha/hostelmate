import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:crypto/crypto.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;
import '../../config/app_config.dart';
import '../firebase/firebase_bootstrap.dart';
import '../models/mess_models.dart';
import '../models/operations_models.dart';
import '../models/organization_models.dart';
import '../models/services_community_models.dart';
import '../models/user_role.dart';
import '../services/image_compression_service.dart';
import '../services/push_notification_service.dart';
import 'hostelmate_repositories.dart';

const String _inboxCacheKeyPrefix = 'hm_inbox_cache_';

String _dateKey(DateTime dt) => dt.toIso8601String().split('T').first;

String _randomToken(int length) {
  const chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
  final rng = Random.secure();
  return List.generate(length, (_) => chars[rng.nextInt(chars.length)]).join();
}

String _randomOpaqueToken(String prefix) {
  final rng = Random.secure();
  final bytes = List<int>.generate(16, (_) => rng.nextInt(256));
  final hex = bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
  return '$prefix$hex';
}

Future<void> _sendUserNotification(
  FirebaseFirestore db, {
  required String userId,
  required String organizationId,
  required String title,
  required String body,
  String kind = 'update',
  String? routeTarget,
}) async {
  if (userId.isEmpty) return;
  await db.collection('notifications').add({
    'user_id': userId,
    'organization_id': organizationId,
    'title': title,
    'body': body,
    'kind': kind,
    'is_read': false,
    'route_target': routeTarget ?? '/inbox',
    'created_at': FieldValue.serverTimestamp(),
  });
}

Future<void> _recordAuditEvent(
  FirebaseFirestore db, {
  required String organizationId,
  required String actorId,
  required String actorName,
  required String action,
  required String targetTable,
}) async {
  await db.collection('audit_events').add({
    'organization_id': organizationId,
    'actor_id': actorId,
    'actor_name': actorName,
    'action': action,
    'target_table': targetTable,
    'created_at': FieldValue.serverTimestamp(),
  });
}

class FirebaseAuthRepository implements AuthRepository {
  FirebaseAuthRepository({
    required this.config,
    required this.pushService,
    FirebaseAuth? auth,
    FirebaseFirestore? firestore,
    FlutterSecureStorage? storage,
  }) : _authOverride = auth,
       _dbOverride = firestore,
       _storage = storage ?? const FlutterSecureStorage();

  final AppConfig config;
  final PushNotificationService pushService;
  final FirebaseAuth? _authOverride;
  final FirebaseFirestore? _dbOverride;
  final FlutterSecureStorage _storage;

  String? _pendingResetOobCode;
  bool _firebaseReady = false;

  FirebaseAuth get _auth => _authOverride ?? FirebaseAuth.instance;
  FirebaseFirestore get _db => _dbOverride ?? FirebaseFirestore.instance;

  @override
  Stream<String?> get sessionUserIdStream => _firebaseReady
      ? _auth.authStateChanges().map((u) => u?.uid)
      : const Stream<String?>.empty();

  @override
  String? get currentUserId => _firebaseReady ? _auth.currentUser?.uid : null;

  @override
  bool get isEmailVerified =>
      _firebaseReady ? (_auth.currentUser?.emailVerified ?? false) : false;

  @override
  String? get currentEmail => _firebaseReady ? _auth.currentUser?.email : null;

  @override
  Future<void> restoreSession() async {
    _firebaseReady = await FirebaseBootstrap.ensureInitialized(config);
    if (!_firebaseReady) return;
    final user = _auth.currentUser;
    if (user == null) return;
    try {
      await user.reload();
      await _assertNotSuspended(user.uid);
      await _ensureUserDoc(user);
      await pushService.requestAndRegisterToken(uid: user.uid, config: config);
    } on HmFirebaseException {
      await signOut();
    } catch (_) {
      // Keep session if offline; Firestore offline persistence handles reads.
      pushService.startInboxRealtimeBridge(uid: user.uid);
    }
  }

  @override
  Future<void> signIn(String email, String password) async {
    await _ensureReady();
    try {
      final cred = await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      final user = cred.user;
      if (user == null) {
        throw const HmFirebaseException('Authentication failed.');
      }
      await _assertNotSuspended(user.uid);
      await _ensureUserDoc(user);
      await _verifyStaffClaimsConsistency(user);
      await pushService.requestAndRegisterToken(uid: user.uid, config: config);
    } on FirebaseAuthException catch (e) {
      throw FirebaseBootstrap.mapAuthException(e);
    }
  }

  @override
  Future<void> signUp({
    required String email,
    required String password,
    required String fullName,
  }) async {
    await _ensureReady();
    try {
      final cred = await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      final user = cred.user;
      if (user == null) {
        throw const HmFirebaseException('Account creation failed.');
      }
      await user.updateDisplayName(fullName.trim());
      await _db.collection('users').doc(user.uid).set({
        'id': user.uid,
        'email': email.trim().toLowerCase(),
        'full_name': fullName.trim(),
        'role': 'student',
        'isSuspended': false,
        'accountStatus': 'active',
        'bootstrap_authorized': false,
        'created_at': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
      await user.sendEmailVerification();
    } on FirebaseAuthException catch (e) {
      throw FirebaseBootstrap.mapAuthException(e);
    }
  }

  @override
  Future<void> sendPasswordReset(String email) async {
    await _ensureReady();
    try {
      await _auth.sendPasswordResetEmail(email: email.trim());
    } on FirebaseAuthException catch (e) {
      throw FirebaseBootstrap.mapAuthException(e);
    }
  }

  @override
  Future<void> resendEmailVerification(String email) async {
    await _ensureReady();
    final user = _auth.currentUser;
    if (user == null) {
      throw const HmFirebaseException('Sign in first to resend verification.');
    }
    try {
      await user.sendEmailVerification();
    } on FirebaseAuthException catch (e) {
      throw FirebaseBootstrap.mapAuthException(e);
    }
  }

  @override
  Future<String?> handleAuthCallbackUri(Uri uri) async {
    await _ensureReady();
    final params = <String, String>{...uri.queryParameters};
    if (uri.fragment.isNotEmpty) {
      try {
        params.addAll(Uri.splitQueryString(uri.fragment));
      } catch (_) {}
    }

    final errorDesc = params['error_description'] ?? params['error'];
    if (errorDesc != null && errorDesc.isNotEmpty) {
      throw HmFirebaseException(errorDesc);
    }

    final mode = params['mode'] ?? params['type'];
    final oobCode = params['oobCode'];
    if (oobCode != null && oobCode.isNotEmpty) {
      try {
        if (mode == 'verifyEmail') {
          await _auth.applyActionCode(oobCode);
          await _auth.currentUser?.reload();
          return 'signup';
        }
        if (mode == 'resetPassword') {
          await _auth.verifyPasswordResetCode(oobCode);
          _pendingResetOobCode = oobCode;
          return 'recovery';
        }
      } on FirebaseAuthException catch (e) {
        throw FirebaseBootstrap.mapAuthException(e);
      }
    }
    return mode;
  }

  @override
  Future<void> updatePassword(String newPassword) async {
    await _ensureReady();
    try {
      final code = _pendingResetOobCode;
      if (code != null && code.isNotEmpty) {
        await _auth.confirmPasswordReset(code: code, newPassword: newPassword);
        _pendingResetOobCode = null;
        return;
      }
      final user = _auth.currentUser;
      if (user == null) {
        throw const HmFirebaseException('Authentication required.');
      }
      await user.updatePassword(newPassword);
    } on FirebaseAuthException catch (e) {
      throw FirebaseBootstrap.mapAuthException(e);
    }
  }

  @override
  Future<void> refreshSession() async {
    await _ensureReady();
    final user = _auth.currentUser;
    if (user == null) return;
    await user.reload();
    await _assertNotSuspended(user.uid);
  }

  @override
  Future<void> signOut() async {
    final uid = currentUserId;
    await pushService.unregisterOnSignOut(uid);
    if (uid != null && uid.isNotEmpty) {
      try {
        await _storage.delete(key: '$_inboxCacheKeyPrefix$uid');
      } catch (_) {}
    }
    if (_firebaseReady) {
      await _auth.signOut();
    }
  }

  Future<void> _ensureReady() async {
    if (!_firebaseReady) {
      _firebaseReady = await FirebaseBootstrap.ensureInitialized(config);
    }
    if (!_firebaseReady) {
      throw const HmFirebaseException(
        'Firebase configuration is missing. Provide firebase_options.dart or --dart-define-from-file=.env.',
      );
    }
  }

  Future<void> _assertNotSuspended(String uid) async {
    final snap = await _db.collection('users').doc(uid).get();
    if (!snap.exists) return;
    final data = snap.data() ?? const {};
    final suspended =
        parseBool(data['isSuspended']) ||
        data['accountStatus']?.toString().toLowerCase() == 'suspended';
    if (suspended) {
      await _auth.signOut();
      throw const HmFirebaseException(
        'Your account is suspended. Contact your hostel administrator.',
      );
    }
  }

  Future<void> _verifyStaffClaimsConsistency(User user) async {
    try {
      final tokenResult = await user.getIdTokenResult();
      final claims = tokenResult.claims ?? const <String, dynamic>{};
      final claimRole = claims['role']?.toString();
      final isAdminClaim =
          claims['admin'] == true || claimRole == 'super_admin';
      if (isAdminClaim) {
        final memberDoc = await _db
            .collection('memberships')
            .doc(user.uid)
            .get();
        if (memberDoc.exists) {
          final status = memberDoc.data()?['status']?.toString();
          if (status == 'suspended' || status == 'revoked') {
            await _auth.signOut();
            throw const HmFirebaseException(
              'Administrator access has been revoked or suspended.',
            );
          }
        }
      }
    } on HmFirebaseException {
      rethrow;
    } catch (_) {}
  }

  Future<void> _ensureUserDoc(User user) async {
    final ref = _db.collection('users').doc(user.uid);
    final snap = await ref.get();
    if (!snap.exists) {
      await ref.set({
        'id': user.uid,
        'email': (user.email ?? '').toLowerCase(),
        'full_name': (user.displayName ?? '').trim().isNotEmpty
            ? user.displayName!.trim()
            : (user.email ?? 'HostelMate User').split('@').first,
        'role': 'student',
        'isSuspended': false,
        'accountStatus': 'active',
        'bootstrap_authorized': false,
        'created_at': FieldValue.serverTimestamp(),
      });
    }
  }
}

class FirebaseProfileMembershipRepository
    implements ProfileMembershipRepository {
  FirebaseProfileMembershipRepository({
    FirebaseAuth? auth,
    FirebaseFirestore? firestore,
    ImageCompressionService? compressor,
  }) : _authOverride = auth,
       _dbOverride = firestore,
       _compressor = compressor ?? const ImageCompressionService();

  final FirebaseAuth? _authOverride;
  final FirebaseFirestore? _dbOverride;
  final ImageCompressionService _compressor;

  FirebaseAuth get _auth => _authOverride ?? FirebaseAuth.instance;
  FirebaseFirestore get _db => _dbOverride ?? FirebaseFirestore.instance;

  @override
  Future<Profile?> fetchMyProfile() async {
    final user = _auth.currentUser;
    if (user == null) return null;
    final snap = await _db.collection('users').doc(user.uid).get();
    if (!snap.exists) return null;
    return Profile.fromJson({...snap.data()!, 'id': snap.id});
  }

  @override
  Future<Membership?> fetchActiveMembership() async {
    final user = _auth.currentUser;
    if (user == null) return null;

    final docRef = _db.collection('memberships').doc(user.uid);
    final snap = await docRef.get();
    if (snap.exists) {
      return Membership.fromJson({...snap.data()!, 'id': snap.id});
    }

    // Check if an admin pre-invited this verified user as staff.
    final email = (user.email ?? '').trim().toLowerCase();
    if (email.isNotEmpty && user.emailVerified) {
      final inviteQuery = await _db
          .collection('staff_invites')
          .where('email', isEqualTo: email)
          .where('status', isEqualTo: 'pending')
          .limit(1)
          .get();
      if (inviteQuery.docs.isNotEmpty) {
        final invite = inviteQuery.docs.first;
        final invData = invite.data();
        final expiresAt = parseDateTime(invData['expires_at']);
        if (expiresAt == null || expiresAt.isAfter(DateTime.now())) {
          final orgId = invData['organization_id']?.toString() ?? '';
          final hostelId = invData['hostel_id']?.toString();
          String? hostelName = invData['hostel_name']?.toString();
          String? orgName = invData['organization_name']?.toString();
          String currencySymbol = invData['currency_symbol']?.toString() ?? '₹';
          if (orgId.isNotEmpty && (orgName == null || orgName.isEmpty)) {
            try {
              final orgSnap = await _db
                  .collection('organizations')
                  .doc(orgId)
                  .get();
              orgName = orgSnap.data()?['name']?.toString();
              currencySymbol =
                  orgSnap.data()?['currency_symbol']?.toString() ??
                  currencySymbol;
            } catch (_) {}
          }
          if (hostelId != null &&
              hostelId.isNotEmpty &&
              (hostelName == null || hostelName.isEmpty)) {
            try {
              final hSnap = await _db.collection('hostels').doc(hostelId).get();
              hostelName = hSnap.data()?['name']?.toString();
            } catch (_) {}
          }
          final userSnap = await _db.collection('users').doc(user.uid).get();
          final memberName =
              userSnap.data()?['full_name']?.toString() ??
              user.displayName ??
              email;

          final membershipData = <String, dynamic>{
            'id': user.uid,
            'user_id': user.uid,
            'organization_id': orgId,
            'organization_name': orgName,
            'hostel_id': hostelId,
            'hostel_name': hostelName,
            'role': invData['role']?.toString() ?? 'warden',
            'status': 'active',
            'member_name': memberName,
            'member_email': email,
            'currency_symbol': currencySymbol,
            'staff_invite_id': invite.id,
            'created_at': FieldValue.serverTimestamp(),
          };
          final batch = _db.batch();
          batch.set(docRef, membershipData);
          batch.update(invite.reference, {
            'status': 'accepted',
            'accepted_by': user.uid,
            'accepted_at': FieldValue.serverTimestamp(),
          });
          await batch.commit();
          return Membership.fromJson(membershipData);
        }
      }
    }
    return null;
  }

  @override
  Future<void> updateMyProfile({
    required String fullName,
    String? phone,
    String? program,
    String? batch,
    String? studentRollNo,
  }) async {
    final uid = _auth.currentUser?.uid;
    if (uid == null) return;
    await _db.collection('users').doc(uid).update({
      'full_name': fullName.trim(),
      if (phone != null) 'phone': phone.trim(),
      if (program != null) 'program': program.trim(),
      if (batch != null) 'batch': batch.trim(),
      if (studentRollNo != null) 'student_roll_no': studentRollNo.trim(),
    });
    final memberDoc = await _db.collection('memberships').doc(uid).get();
    if (memberDoc.exists) {
      await memberDoc.reference.update({'member_name': fullName.trim()});
    }
  }

  @override
  Future<String> uploadAvatar(Uint8List bytes, String mimeType) async {
    final uid = _auth.currentUser?.uid;
    if (uid == null) {
      throw const HmFirebaseException('Authentication required.');
    }
    final dataUri = _compressor.compressToDataUri(bytes);
    await _db.collection('users').doc(uid).update({
      'avatar_path': 'inline',
      'avatar_url': dataUri,
    });
    return dataUri;
  }

  @override
  Future<void> joinWithHostelCode(String code) async {
    final user = _auth.currentUser;
    if (user == null) {
      throw const HmFirebaseException('Authentication required.');
    }
    final normalized = code.trim().toUpperCase();
    final codeSnap = await _db
        .collection('hostel_invite_codes')
        .doc(normalized)
        .get();
    if (!codeSnap.exists) {
      throw const HmFirebaseException('Invalid hostel invite code.');
    }
    final data = codeSnap.data()!;
    if (parseBool(data['revoked'])) {
      throw const HmFirebaseException('This hostel invite code was revoked.');
    }
    final expiresAt = parseDateTime(data['expires_at']);
    if (expiresAt != null && expiresAt.isBefore(DateTime.now())) {
      throw const HmFirebaseException('This hostel invite code has expired.');
    }

    final userSnap = await _db.collection('users').doc(user.uid).get();
    final fullName =
        userSnap.data()?['full_name']?.toString() ??
        user.displayName ??
        user.email ??
        'Resident';

    await _db.collection('memberships').doc(user.uid).set({
      'user_id': user.uid,
      'organization_id': data['organization_id'],
      'organization_name': data['organization_name'],
      'hostel_id': data['hostel_id'],
      'hostel_name': data['hostel_name'],
      'role': 'student',
      'status': 'pending',
      'invite_code': normalized,
      'member_name': fullName,
      'member_email': (user.email ?? '').toLowerCase(),
      'currency_symbol': data['currency_symbol'] ?? '₹',
      'created_at': FieldValue.serverTimestamp(),
    });
  }

  @override
  Future<void> claimBootstrapToken(String rawToken) async {
    final user = _auth.currentUser;
    if (user == null) {
      throw const HmFirebaseException(
        'Sign in required before claiming token.',
      );
    }
    final tokenHash = sha256.convert(utf8.encode(rawToken.trim())).toString();
    final tokenRef = _db.collection('bootstrap_tokens').doc(tokenHash);
    final userRef = _db.collection('users').doc(user.uid);

    await _db.runTransaction((tx) async {
      final tokenSnap = await tx.get(tokenRef);
      if (!tokenSnap.exists) {
        throw const HmFirebaseException('Invalid bootstrap token.');
      }
      final tData = tokenSnap.data()!;
      if (tData['used_at'] != null) {
        throw const HmFirebaseException(
          'This one-time bootstrap token has already been redeemed.',
        );
      }
      final authorizedEmail =
          tData['authorized_email']?.toString().trim().toLowerCase() ?? '';
      if (authorizedEmail.isNotEmpty &&
          authorizedEmail != (user.email ?? '').trim().toLowerCase()) {
        throw const HmFirebaseException(
          'Signed-in account does not match the authorized bootstrap email.',
        );
      }
      final expiresAt = parseDateTime(tData['expires_at']);
      if (expiresAt != null && expiresAt.isBefore(DateTime.now())) {
        throw const HmFirebaseException('Bootstrap token has expired.');
      }
      tx.update(tokenRef, {
        'used_at': FieldValue.serverTimestamp(),
        'used_by': user.uid,
      });
      tx.set(userRef, {
        'bootstrap_authorized': true,
        'role': 'super_admin',
        'bootstrap_token_hash': tokenHash,
      }, SetOptions(merge: true));
    });
  }

  @override
  Future<void> bootstrapOrganization({
    required String name,
    required String code,
    required String timezone,
    required String currencyCode,
    required String currencySymbol,
    required String firstHostelName,
    required String firstHostelCode,
    required String firstHostelLocation,
    required String firstBlockName,
    required int floorCount,
    required int roomsPerFloor,
    required int bedsPerRoom,
    required String wardenPhone,
    required String officePhone,
  }) async {
    final user = _auth.currentUser;
    if (user == null) {
      throw const HmFirebaseException('Authentication required.');
    }
    final userSnap = await _db.collection('users').doc(user.uid).get();
    final tokenResult = await user.getIdTokenResult();
    final isClaimAdmin =
        tokenResult.claims?['admin'] == true ||
        tokenResult.claims?['role'] == 'super_admin';
    final isDocAuthorized = parseBool(userSnap.data()?['bootstrap_authorized']);
    if (!isClaimAdmin && !isDocAuthorized) {
      throw const HmFirebaseException(
        'Redeem a one-time bootstrap token before creating the organization.',
      );
    }

    final batch = _db.batch();
    final orgRef = _db.collection('organizations').doc();
    final hostelRef = _db.collection('hostels').doc();
    final blockRef = _db.collection('hostel_blocks').doc();
    final totalCapacity = floorCount * roomsPerFloor * bedsPerRoom;
    final symbol = currencySymbol.trim().isEmpty ? '₹' : currencySymbol.trim();

    batch.set(orgRef, {
      'name': name.trim(),
      'code': code.trim().toUpperCase(),
      'timezone': timezone.trim(),
      'currency_code': currencyCode.trim().toUpperCase(),
      'currency_symbol': symbol,
      'created_by': user.uid,
      'created_at': FieldValue.serverTimestamp(),
    });

    batch.set(hostelRef, {
      'organization_id': orgRef.id,
      'name': firstHostelName.trim(),
      'code': firstHostelCode.trim().toUpperCase(),
      'location': firstHostelLocation.trim(),
      'total_capacity': totalCapacity,
      'created_at': FieldValue.serverTimestamp(),
    });

    final blockName = firstBlockName.trim().isEmpty
        ? 'Block A'
        : firstBlockName.trim();
    batch.set(blockRef, {
      'organization_id': orgRef.id,
      'hostel_id': hostelRef.id,
      'name': blockName,
      'floors_count': floorCount,
    });

    for (var f = 1; f <= floorCount; f++) {
      for (var r = 1; r <= roomsPerFloor; r++) {
        final roomNumber =
            '${blockName[0].toUpperCase()}-$f${r.toString().padLeft(2, '0')}';
        final roomRef = _db.collection('rooms').doc();
        batch.set(roomRef, {
          'organization_id': orgRef.id,
          'hostel_id': hostelRef.id,
          'block_id': blockRef.id,
          'block_name': blockName,
          'room_number': roomNumber,
          'floor': f,
          'capacity': bedsPerRoom,
          'occupied_count': 0,
        });
      }
    }

    if (wardenPhone.trim().isNotEmpty) {
      batch.set(_db.collection('emergency_contacts').doc(), {
        'hostel_id': hostelRef.id,
        'label': 'Hostel Warden',
        'role_title': 'On-Duty Warden',
        'phone_number': wardenPhone.trim(),
        'availability': '24/7 Emergency',
        'created_at': FieldValue.serverTimestamp(),
      });
    }
    if (officePhone.trim().isNotEmpty) {
      batch.set(_db.collection('emergency_contacts').doc(), {
        'hostel_id': hostelRef.id,
        'label': 'Hostel Office',
        'role_title': 'Administration Desk',
        'phone_number': officePhone.trim(),
        'availability': '8:00 AM - 8:00 PM',
        'created_at': FieldValue.serverTimestamp(),
      });
    }

    final memberName =
        userSnap.data()?['full_name']?.toString() ??
        user.displayName ??
        user.email ??
        'Super Admin';
    batch.set(_db.collection('memberships').doc(user.uid), {
      'user_id': user.uid,
      'organization_id': orgRef.id,
      'organization_name': name.trim(),
      'hostel_id': hostelRef.id,
      'hostel_name': firstHostelName.trim(),
      'role': 'super_admin',
      'status': 'active',
      'member_name': memberName,
      'member_email': (user.email ?? '').toLowerCase(),
      'currency_symbol': symbol,
      'created_at': FieldValue.serverTimestamp(),
    });

    batch.set(_db.collection('audit_events').doc(), {
      'organization_id': orgRef.id,
      'actor_id': user.uid,
      'actor_name': memberName,
      'action':
          'Initialized organization ${name.trim()} and ${firstHostelName.trim()}',
      'target_table': 'organizations',
      'created_at': FieldValue.serverTimestamp(),
    });

    await batch.commit();
  }
}

class FirebaseAdminRepository implements AdminRepository {
  FirebaseAdminRepository({FirebaseAuth? auth, FirebaseFirestore? firestore})
    : _authOverride = auth,
      _dbOverride = firestore;

  final FirebaseAuth? _authOverride;
  final FirebaseFirestore? _dbOverride;

  FirebaseAuth get _auth => _authOverride ?? FirebaseAuth.instance;
  FirebaseFirestore get _db => _dbOverride ?? FirebaseFirestore.instance;

  @override
  Future<List<Hostel>> fetchHostels(String organizationId) async {
    final snap = await _db
        .collection('hostels')
        .where('organization_id', isEqualTo: organizationId)
        .orderBy('name')
        .get();
    return snap.docs
        .map((d) => Hostel.fromJson({...d.data(), 'id': d.id}))
        .toList();
  }

  @override
  Future<List<Room>> fetchRooms(String hostelId) async {
    final snap = await _db
        .collection('rooms')
        .where('hostel_id', isEqualTo: hostelId)
        .orderBy('room_number')
        .get();
    return snap.docs
        .map((d) => Room.fromJson({...d.data(), 'id': d.id}))
        .toList();
  }

  @override
  Future<List<Membership>> fetchMemberships(String organizationId) async {
    final snap = await _db
        .collection('memberships')
        .where('organization_id', isEqualTo: organizationId)
        .orderBy('created_at', descending: true)
        .get();
    return snap.docs
        .map((d) => Membership.fromJson({...d.data(), 'id': d.id}))
        .toList();
  }

  @override
  Future<List<StaffInvite>> fetchStaffInvites(String organizationId) async {
    final snap = await _db
        .collection('staff_invites')
        .where('organization_id', isEqualTo: organizationId)
        .orderBy('created_at', descending: true)
        .get();
    return snap.docs
        .map((d) => StaffInvite.fromJson({...d.data(), 'id': d.id}))
        .toList();
  }

  @override
  Future<List<AuditEvent>> fetchAuditEvents(String organizationId) async {
    final snap = await _db
        .collection('audit_events')
        .where('organization_id', isEqualTo: organizationId)
        .orderBy('created_at', descending: true)
        .limit(50)
        .get();
    return snap.docs
        .map((d) => AuditEvent.fromJson({...d.data(), 'id': d.id}))
        .toList();
  }

  @override
  Future<Hostel> createHostel({
    required String organizationId,
    required String name,
    required String code,
    required String location,
    required String firstBlockName,
    required int floorCount,
    required int roomsPerFloor,
    required int bedsPerRoom,
    String? wardenPhone,
    String? officePhone,
  }) async {
    final cleanName = name.trim();
    final cleanCode = code.trim().toUpperCase();
    final cleanLocation = location.trim();
    final blockName = firstBlockName.trim().isEmpty
        ? 'Block A'
        : firstBlockName.trim();
    if (cleanName.isEmpty || cleanCode.isEmpty) {
      throw const HmFirebaseException('Hostel name and code are required.');
    }
    if (floorCount < 1 || roomsPerFloor < 1 || bedsPerRoom < 1) {
      throw const HmFirebaseException(
        'Floors, rooms per floor, and beds per room must be at least 1.',
      );
    }
    if (floorCount * roomsPerFloor > 400) {
      throw const HmFirebaseException(
        'Create at most 400 rooms per hostel at once.',
      );
    }

    final batch = _db.batch();
    final hostelRef = _db.collection('hostels').doc();
    final blockRef = _db.collection('hostel_blocks').doc();
    final totalCapacity = floorCount * roomsPerFloor * bedsPerRoom;

    batch.set(hostelRef, {
      'organization_id': organizationId,
      'name': cleanName,
      'code': cleanCode,
      'location': cleanLocation,
      'total_capacity': totalCapacity,
      'created_at': FieldValue.serverTimestamp(),
    });

    batch.set(blockRef, {
      'organization_id': organizationId,
      'hostel_id': hostelRef.id,
      'name': blockName,
      'floors_count': floorCount,
    });

    for (var f = 1; f <= floorCount; f++) {
      for (var r = 1; r <= roomsPerFloor; r++) {
        final roomNumber =
            '${blockName[0].toUpperCase()}-$f${r.toString().padLeft(2, '0')}';
        final roomRef = _db.collection('rooms').doc();
        batch.set(roomRef, {
          'organization_id': organizationId,
          'hostel_id': hostelRef.id,
          'block_id': blockRef.id,
          'block_name': blockName,
          'room_number': roomNumber,
          'floor': f,
          'capacity': bedsPerRoom,
          'occupied_count': 0,
        });
      }
    }

    if (wardenPhone != null && wardenPhone.trim().isNotEmpty) {
      batch.set(_db.collection('emergency_contacts').doc(), {
        'hostel_id': hostelRef.id,
        'label': 'Hostel Warden',
        'role_title': 'On-Duty Warden',
        'phone_number': wardenPhone.trim(),
        'availability': '24/7 Emergency',
        'created_at': FieldValue.serverTimestamp(),
      });
    }
    if (officePhone != null && officePhone.trim().isNotEmpty) {
      batch.set(_db.collection('emergency_contacts').doc(), {
        'hostel_id': hostelRef.id,
        'label': 'Hostel Office',
        'role_title': 'Administration Desk',
        'phone_number': officePhone.trim(),
        'availability': '8:00 AM - 8:00 PM',
        'created_at': FieldValue.serverTimestamp(),
      });
    }

    batch.set(_db.collection('audit_events').doc(), {
      'organization_id': organizationId,
      'actor_id': _auth.currentUser?.uid ?? '',
      'actor_name': _auth.currentUser?.email ?? 'Admin',
      'action':
          'Created hostel $cleanName ($cleanCode) with ${floorCount * roomsPerFloor} rooms ($totalCapacity beds)',
      'target_table': 'hostels',
      'created_at': FieldValue.serverTimestamp(),
    });

    await batch.commit();
    return Hostel(
      id: hostelRef.id,
      organizationId: organizationId,
      name: cleanName,
      code: cleanCode,
      location: cleanLocation,
      totalCapacity: totalCapacity,
      createdAt: DateTime.now(),
    );
  }

  @override
  Future<Membership> createMemberAccount({
    required String organizationId,
    required String fullName,
    required String email,
    required String password,
    required UserRole role,
    String? hostelId,
    String? roomId,
    String? phone,
    String? studentRollNo,
    bool sendVerificationEmail = true,
  }) async {
    final cleanName = fullName.trim();
    final normalizedEmail = email.trim().toLowerCase();
    if (cleanName.isEmpty) {
      throw const HmFirebaseException('Full name is required.');
    }
    if (!normalizedEmail.contains('@')) {
      throw const HmFirebaseException('Enter a valid email address.');
    }
    if (password.length < 8) {
      throw const HmFirebaseException(
        'Password must be at least 8 characters.',
      );
    }
    if (role == UserRole.superAdmin) {
      throw const HmFirebaseException(
        'Additional Super Admin accounts must be provisioned via server bootstrap.',
      );
    }

    final orgSnap = await _db
        .collection('organizations')
        .doc(organizationId)
        .get();
    final orgName = orgSnap.data()?['name']?.toString();
    final currencySymbol =
        orgSnap.data()?['currency_symbol']?.toString() ?? '₹';

    String? hostelName;
    if (hostelId != null && hostelId.isNotEmpty) {
      final hSnap = await _db.collection('hostels').doc(hostelId).get();
      hostelName = hSnap.data()?['name']?.toString();
    }

    if (roomId != null && roomId.isNotEmpty) {
      final roomSnap = await _db.collection('rooms').doc(roomId).get();
      if (!roomSnap.exists) {
        throw const HmFirebaseException('Selected room does not exist.');
      }
      final rData = roomSnap.data()!;
      final capacity = (rData['capacity'] as num?)?.toInt() ?? 0;
      final occupied = (rData['occupied_count'] as num?)?.toInt() ?? 0;
      if (occupied >= capacity) {
        throw const HmFirebaseException('Selected room is already full.');
      }
    }

    // Create the Firebase Auth user on a secondary FirebaseApp so the active
    // Super Admin session on the primary app is never signed out.
    final appName = 'hm-provision-${DateTime.now().microsecondsSinceEpoch}';
    final secondaryApp = await Firebase.initializeApp(
      name: appName,
      options: _auth.app.options,
    );
    final secondaryAuth = FirebaseAuth.instanceFor(app: secondaryApp);
    User? createdUser;
    late final String newUid;
    late Map<String, dynamic> membershipPayload;
    try {
      final cred = await secondaryAuth.createUserWithEmailAndPassword(
        email: normalizedEmail,
        password: password,
      );
      createdUser = cred.user;
      if (createdUser == null) {
        throw const HmFirebaseException('Account creation failed.');
      }
      newUid = createdUser.uid;
      await createdUser.updateDisplayName(cleanName);
      if (sendVerificationEmail) {
        try {
          await createdUser.sendEmailVerification();
        } catch (_) {}
      }

      try {
        await _db.runTransaction((tx) async {
          String? resolvedHostelId = (hostelId != null && hostelId.isNotEmpty)
              ? hostelId
              : null;
          String? resolvedHostelName = hostelName;
          String? roomNumber;
          String? blockName;
          String? bedLabel;
          int nextOccupied = 0;
          DocumentReference<Map<String, dynamic>>? roomRef;

          if (roomId != null && roomId.isNotEmpty) {
            roomRef = _db.collection('rooms').doc(roomId);
            final rSnap = await tx.get(roomRef);
            if (!rSnap.exists) {
              throw const HmFirebaseException('Selected room does not exist.');
            }
            final rData = rSnap.data()!;
            final capacity = (rData['capacity'] as num?)?.toInt() ?? 0;
            final occupied = (rData['occupied_count'] as num?)?.toInt() ?? 0;
            if (occupied >= capacity) {
              throw const HmFirebaseException('Selected room is already full.');
            }
            nextOccupied = occupied + 1;
            roomNumber = rData['room_number']?.toString() ?? '';
            blockName = rData['block_name']?.toString() ?? '';
            bedLabel = 'Bed $nextOccupied';
            final roomHostelId = rData['hostel_id']?.toString();
            if (roomHostelId != null && roomHostelId.isNotEmpty) {
              if (roomHostelId != resolvedHostelId ||
                  resolvedHostelName == null ||
                  resolvedHostelName.isEmpty) {
                final rhSnap = await tx.get(
                  _db.collection('hostels').doc(roomHostelId),
                );
                resolvedHostelName =
                    rhSnap.data()?['name']?.toString() ?? resolvedHostelName;
              }
              resolvedHostelId = roomHostelId;
            }
          }

          tx.set(_db.collection('users').doc(newUid), {
            'id': newUid,
            'email': normalizedEmail,
            'full_name': cleanName,
            'role': role.dbValue,
            'isSuspended': false,
            'accountStatus': 'active',
            'bootstrap_authorized': false,
            if (phone != null && phone.trim().isNotEmpty) 'phone': phone.trim(),
            if (studentRollNo != null && studentRollNo.trim().isNotEmpty)
              'student_roll_no': studentRollNo.trim(),
            'created_by': _auth.currentUser?.uid,
            'created_at': FieldValue.serverTimestamp(),
          });

          membershipPayload = <String, dynamic>{
            'user_id': newUid,
            'organization_id': organizationId,
            'organization_name': orgName,
            if (resolvedHostelId != null && resolvedHostelId.isNotEmpty)
              'hostel_id': resolvedHostelId,
            if (resolvedHostelName != null && resolvedHostelName.isNotEmpty)
              'hostel_name': resolvedHostelName,
            if (roomId != null && roomId.isNotEmpty) ...{
              'room_id': roomId,
              'room_number': roomNumber ?? '',
              'block_name': blockName ?? '',
              'bed_label': bedLabel ?? '',
            },
            'role': role.dbValue,
            'status': 'active',
            'admin_provisioned': true,
            'member_name': cleanName,
            'member_email': normalizedEmail,
            'currency_symbol': currencySymbol,
            'created_by': _auth.currentUser?.uid,
            'created_at': FieldValue.serverTimestamp(),
          };
          tx.set(_db.collection('memberships').doc(newUid), membershipPayload);
          if (roomRef != null) {
            tx.update(roomRef, {'occupied_count': nextOccupied});
          }
          tx.set(_db.collection('audit_events').doc(), {
            'organization_id': organizationId,
            'actor_id': _auth.currentUser?.uid ?? '',
            'actor_name': _auth.currentUser?.email ?? 'Admin',
            'action':
                'Created ${role.displayLabel} account for $cleanName ($normalizedEmail)',
            'target_table': 'memberships',
            'created_at': FieldValue.serverTimestamp(),
          });
        });
      } catch (_) {
        // Roll back newly created Auth user if Firestore provisioning fails so
        // the email does not become stranded in Firebase Auth.
        try {
          await createdUser.delete();
        } catch (_) {}
        rethrow;
      }
    } on FirebaseAuthException catch (e) {
      if (e.code == 'email-already-in-use') {
        throw const HmFirebaseException(
          'An Auth account with this email already exists. Use "Invite Staff" or share a hostel invite code instead.',
          code: 'email-already-in-use',
        );
      }
      throw FirebaseBootstrap.mapAuthException(e);
    } finally {
      try {
        await secondaryAuth.signOut();
      } catch (_) {}
      try {
        await secondaryApp.delete();
      } catch (_) {}
    }

    try {
      await _sendUserNotification(
        _db,
        userId: newUid,
        organizationId: organizationId,
        title: 'Welcome to HostelMate',
        body:
            'Your ${role.displayLabel} account has been provisioned by administration.',
        routeTarget: role.homeRoute,
      );
    } catch (_) {}

    return Membership.fromJson({...membershipPayload, 'id': newUid});
  }

  @override
  Future<void> sendMemberPasswordReset({
    required String organizationId,
    required String email,
    String? memberName,
  }) async {
    final normalizedEmail = email.trim().toLowerCase();
    if (!normalizedEmail.contains('@')) {
      throw const HmFirebaseException('Valid member email is required.');
    }
    try {
      await _auth.sendPasswordResetEmail(email: normalizedEmail);
    } on FirebaseAuthException catch (e) {
      throw FirebaseBootstrap.mapAuthException(e);
    }
    await _recordAuditEvent(
      _db,
      organizationId: organizationId,
      actorId: _auth.currentUser?.uid ?? '',
      actorName: _auth.currentUser?.email ?? 'Admin',
      action:
          'Sent password reset link to ${memberName != null && memberName.trim().isNotEmpty ? '${memberName.trim()} ($normalizedEmail)' : normalizedEmail}',
      targetTable: 'users',
    );
  }

  @override
  Future<void> approveMembership(String membershipId) =>
      reviewPendingMembership(membershipId: membershipId, approve: true);

  @override
  Future<void> reviewPendingMembership({
    required String membershipId,
    required bool approve,
  }) async {
    final ref = _db.collection('memberships').doc(membershipId);
    final snap = await ref.get();
    if (!snap.exists) return;
    final data = snap.data()!;
    final nextStatus = approve ? 'active' : 'revoked';
    await ref.update({'status': nextStatus});

    final targetUid = data['user_id']?.toString() ?? membershipId;
    final orgId = data['organization_id']?.toString() ?? '';
    await _sendUserNotification(
      _db,
      userId: targetUid,
      organizationId: orgId,
      title: approve
          ? 'Hostel residency approved'
          : 'Residency request declined',
      body: approve
          ? 'Your hostel membership is now active. All student modules are unlocked.'
          : 'Your residency request was declined by hostel administration.',
      routeTarget: approve ? '/student/home' : '/onboarding/pending',
    );
    await _recordAuditEvent(
      _db,
      organizationId: orgId,
      actorId: _auth.currentUser?.uid ?? '',
      actorName: _auth.currentUser?.email ?? 'Admin',
      action:
          '${approve ? 'Approved' : 'Declined'} membership for ${data['member_name'] ?? targetUid}',
      targetTable: 'memberships',
    );
  }

  @override
  Future<void> assignResidentToRoom({
    required String membershipId,
    required String roomId,
  }) async {
    final memberRef = _db.collection('memberships').doc(membershipId);
    final roomRef = _db.collection('rooms').doc(roomId);

    late Map<String, dynamic> memberData;
    late String roomNumber;

    await _db.runTransaction((tx) async {
      // All Firestore transaction reads MUST precede all writes.
      final mSnap = await tx.get(memberRef);
      final rSnap = await tx.get(roomRef);
      if (!mSnap.exists || !rSnap.exists) {
        throw const HmFirebaseException('Resident or room not found.');
      }
      memberData = mSnap.data()!;
      final rData = rSnap.data()!;
      final capacity = (rData['capacity'] as num?)?.toInt() ?? 0;
      final occupied = (rData['occupied_count'] as num?)?.toInt() ?? 0;
      final prevRoomId = memberData['room_id']?.toString();
      if (prevRoomId == roomId) return;
      if (occupied >= capacity) {
        throw const HmFirebaseException('Selected room is already full.');
      }

      DocumentReference<Map<String, dynamic>>? prevRoomRef;
      int prevOcc = 0;
      var hasPrevRoom = false;
      if (prevRoomId != null && prevRoomId.isNotEmpty) {
        prevRoomRef = _db.collection('rooms').doc(prevRoomId);
        final prevSnap = await tx.get(prevRoomRef);
        if (prevSnap.exists) {
          hasPrevRoom = true;
          prevOcc = (prevSnap.data()?['occupied_count'] as num?)?.toInt() ?? 0;
        }
      }

      roomNumber = rData['room_number']?.toString() ?? '';
      final roomHostelId = rData['hostel_id']?.toString();
      String? roomHostelName;
      if (roomHostelId != null &&
          roomHostelId.isNotEmpty &&
          (roomHostelId != memberData['hostel_id']?.toString() ||
              (memberData['hostel_name']?.toString().isEmpty ?? true))) {
        final hSnap = await tx.get(_db.collection('hostels').doc(roomHostelId));
        roomHostelName = hSnap.data()?['name']?.toString();
      }

      if (hasPrevRoom && prevRoomRef != null) {
        tx.update(prevRoomRef, {'occupied_count': (prevOcc - 1).clamp(0, 999)});
      }
      final nextOccupied = occupied + 1;
      tx.update(roomRef, {'occupied_count': nextOccupied});
      tx.update(memberRef, {
        'room_id': roomId,
        'room_number': roomNumber,
        'block_name': rData['block_name']?.toString() ?? '',
        'bed_label': 'Bed $nextOccupied',
        if (roomHostelId != null && roomHostelId.isNotEmpty)
          'hostel_id': roomHostelId,
        if (roomHostelName != null && roomHostelName.isNotEmpty)
          'hostel_name': roomHostelName,
      });
    });

    await _sendUserNotification(
      _db,
      userId: memberData['user_id']?.toString() ?? membershipId,
      organizationId: memberData['organization_id']?.toString() ?? '',
      title: 'Room $roomNumber assigned',
      body: 'You have been allocated to Room $roomNumber.',
      routeTarget: '/student/room',
    );
  }

  @override
  Future<void> inviteStaff({
    required String organizationId,
    required String email,
    required UserRole role,
    String? hostelId,
  }) async {
    final normalizedEmail = email.trim().toLowerCase();
    final orgSnap = await _db
        .collection('organizations')
        .doc(organizationId)
        .get();
    String? hostelName;
    if (hostelId != null && hostelId.isNotEmpty) {
      final hSnap = await _db.collection('hostels').doc(hostelId).get();
      hostelName = hSnap.data()?['name']?.toString();
    }
    await _db.collection('staff_invites').add({
      'organization_id': organizationId,
      'organization_name': orgSnap.data()?['name']?.toString(),
      'currency_symbol': orgSnap.data()?['currency_symbol']?.toString() ?? '₹',
      'email': normalizedEmail,
      'role': role.dbValue,
      'hostel_id': hostelId,
      if (hostelName != null && hostelName.isNotEmpty)
        'hostel_name': hostelName,
      'status': 'pending',
      'expires_at': Timestamp.fromDate(
        DateTime.now().add(const Duration(days: 7)),
      ),
      'created_by': _auth.currentUser?.uid,
      'created_at': FieldValue.serverTimestamp(),
    });
    await _recordAuditEvent(
      _db,
      organizationId: organizationId,
      actorId: _auth.currentUser?.uid ?? '',
      actorName: _auth.currentUser?.email ?? 'Admin',
      action: 'Invited $normalizedEmail as ${role.displayLabel}',
      targetTable: 'staff_invites',
    );
  }

  @override
  Future<void> updateMemberRole({
    required String membershipId,
    required UserRole role,
    required MembershipStatus status,
    String? hostelId,
  }) async {
    final ref = _db.collection('memberships').doc(membershipId);
    late String orgId;
    late String targetUid;

    await _db.runTransaction((tx) async {
      final snap = await tx.get(ref);
      final data = snap.data() ?? const <String, dynamic>{};
      orgId = data['organization_id']?.toString() ?? '';
      targetUid = data['user_id']?.toString() ?? membershipId;
      final currentRoomId = data['room_id']?.toString();
      final currentHostelId = data['hostel_id']?.toString() ?? '';

      String? nextHostelName;
      if (hostelId != null && hostelId.isNotEmpty) {
        final hSnap = await tx.get(_db.collection('hostels').doc(hostelId));
        nextHostelName = hSnap.data()?['name']?.toString();
      }

      final shouldVacateRoom =
          currentRoomId != null &&
          currentRoomId.isNotEmpty &&
          (role != UserRole.student ||
              status == MembershipStatus.suspended ||
              status == MembershipStatus.revoked ||
              (hostelId != null && hostelId != currentHostelId));

      DocumentReference<Map<String, dynamic>>? oldRoomRef;
      var oldRoomExists = false;
      var oldRoomOccupied = 0;
      if (shouldVacateRoom) {
        oldRoomRef = _db.collection('rooms').doc(currentRoomId);
        final oldRoomSnap = await tx.get(oldRoomRef);
        if (oldRoomSnap.exists) {
          oldRoomExists = true;
          oldRoomOccupied =
              (oldRoomSnap.data()?['occupied_count'] as num?)?.toInt() ?? 0;
        }
      }

      final updateData = <String, dynamic>{
        'role': role.dbValue,
        'status': status.dbValue,
      };
      if (hostelId != null) {
        if (hostelId.isEmpty) {
          updateData['hostel_id'] = FieldValue.delete();
          updateData['hostel_name'] = FieldValue.delete();
        } else {
          updateData['hostel_id'] = hostelId;
          updateData['hostel_name'] = nextHostelName;
        }
      }
      if (shouldVacateRoom) {
        updateData['room_id'] = FieldValue.delete();
        updateData['room_number'] = FieldValue.delete();
        updateData['block_name'] = FieldValue.delete();
        updateData['bed_label'] = FieldValue.delete();
        if (oldRoomExists && oldRoomRef != null) {
          tx.update(oldRoomRef, {
            'occupied_count': (oldRoomOccupied - 1).clamp(0, 999),
          });
        }
      }

      tx.update(ref, updateData);
    });

    await _db.collection('users').doc(targetUid).set({
      'role': role.dbValue,
      'isSuspended': status == MembershipStatus.suspended,
      'accountStatus': status == MembershipStatus.suspended
          ? 'suspended'
          : 'active',
    }, SetOptions(merge: true));
    await _recordAuditEvent(
      _db,
      organizationId: orgId,
      actorId: _auth.currentUser?.uid ?? '',
      actorName: _auth.currentUser?.email ?? 'Admin',
      action:
          'Updated role=${role.dbValue}, status=${status.dbValue} for $targetUid',
      targetTable: 'memberships',
    );
  }

  @override
  Future<String> generateHostelInviteCode({
    required String organizationId,
    required String hostelId,
    required Duration validFor,
  }) async {
    final code = _randomToken(8);
    final orgSnap = await _db
        .collection('organizations')
        .doc(organizationId)
        .get();
    final hostelSnap = await _db.collection('hostels').doc(hostelId).get();
    await _db.collection('hostel_invite_codes').doc(code).set({
      'code': code,
      'organization_id': organizationId,
      'organization_name': orgSnap.data()?['name']?.toString(),
      'currency_symbol': orgSnap.data()?['currency_symbol']?.toString() ?? '₹',
      'hostel_id': hostelId,
      'hostel_name': hostelSnap.data()?['name']?.toString(),
      'revoked': false,
      'expires_at': Timestamp.fromDate(DateTime.now().add(validFor)),
      'created_by': _auth.currentUser?.uid,
      'created_at': FieldValue.serverTimestamp(),
    });
    return code;
  }

  @override
  Future<List<FeeRecord>> fetchOrgFeeRecords(String organizationId) async {
    final snap = await _db
        .collection('fee_records')
        .where('organization_id', isEqualTo: organizationId)
        .orderBy('due_date', descending: true)
        .get();
    return snap.docs
        .map((d) => FeeRecord.fromJson({...d.data(), 'id': d.id}))
        .toList();
  }

  @override
  Future<void> createFeeRecord({
    required String organizationId,
    required String studentId,
    required String semesterLabel,
    required double amountDue,
    required String currencySymbol,
    required DateTime dueDate,
  }) async {
    final symbol = currencySymbol.trim().isEmpty ? '₹' : currencySymbol.trim();
    await _db.collection('fee_records').add({
      'organization_id': organizationId,
      'student_id': studentId,
      'semester_label': semesterLabel.trim(),
      'amount_due': amountDue,
      'amount_paid': 0.0,
      'currency_symbol': symbol,
      'status': 'unpaid',
      'due_date': Timestamp.fromDate(dueDate),
      'created_at': FieldValue.serverTimestamp(),
    });
    await _sendUserNotification(
      _db,
      userId: studentId,
      organizationId: organizationId,
      title: 'New fee assessment: ${semesterLabel.trim()}',
      body: 'Amount due: $symbol ${amountDue.toStringAsFixed(0)}',
      routeTarget: '/student/fees',
    );
  }

  @override
  Future<void> issueFeeReceipt({
    required String feeRecordId,
    required double amount,
    required String details,
  }) async {
    final feeRef = _db.collection('fee_records').doc(feeRecordId);
    late String studentId;
    late String orgId;
    late String symbol;
    final receiptNumber = 'RCPT-${_randomToken(6)}';

    await _db.runTransaction((tx) async {
      final feeSnap = await tx.get(feeRef);
      if (!feeSnap.exists) {
        throw const HmFirebaseException('Fee record not found.');
      }
      final fData = feeSnap.data()!;
      studentId = fData['student_id']?.toString() ?? '';
      orgId = fData['organization_id']?.toString() ?? '';
      symbol = fData['currency_symbol']?.toString() ?? '₹';
      final due = (fData['amount_due'] as num?)?.toDouble() ?? 0;
      final paid = (fData['amount_paid'] as num?)?.toDouble() ?? 0;
      final nextPaid = paid + amount;
      final nextStatus = nextPaid >= due ? 'paid' : 'partial';

      final memberSnap = await tx.get(
        _db.collection('memberships').doc(studentId),
      );
      final studentName =
          memberSnap.data()?['member_name']?.toString() ?? 'Resident';
      final roomLabel = memberSnap.data()?['room_number']?.toString() ?? '-';

      tx.update(feeRef, {'amount_paid': nextPaid, 'status': nextStatus});
      tx.set(_db.collection('fee_receipts').doc(), {
        'organization_id': orgId,
        'fee_record_id': feeRecordId,
        'student_id': studentId,
        'receipt_number': receiptNumber,
        'details': details.trim(),
        'amount': amount,
        'currency_symbol': symbol,
        'student_name': studentName,
        'room_label': roomLabel,
        'paid_at': FieldValue.serverTimestamp(),
      });
    });

    await _sendUserNotification(
      _db,
      userId: studentId,
      organizationId: orgId,
      title: 'Fee receipt $receiptNumber issued',
      body: 'Payment recorded: $symbol ${amount.toStringAsFixed(0)}',
      routeTarget: '/student/fees',
    );
  }
}

class FirebaseOperationsRepository implements OperationsRepository {
  FirebaseOperationsRepository({
    FirebaseAuth? auth,
    FirebaseFirestore? firestore,
    ImageCompressionService? compressor,
  }) : _authOverride = auth,
       _dbOverride = firestore,
       _compressor = compressor ?? const ImageCompressionService();

  final FirebaseAuth? _authOverride;
  final FirebaseFirestore? _dbOverride;
  final ImageCompressionService _compressor;

  FirebaseAuth get _auth => _authOverride ?? FirebaseAuth.instance;
  FirebaseFirestore get _db => _dbOverride ?? FirebaseFirestore.instance;

  @override
  Future<List<RepairRequest>> fetchRepairs({
    String? hostelId,
    bool mineOnly = false,
    bool assignedToMeOnly = false,
  }) async {
    final uid = _auth.currentUser?.uid;
    Query<Map<String, dynamic>> query = _db.collection('repair_requests');
    var scopedHostel = hostelId;
    if ((mineOnly || assignedToMeOnly) && uid != null && scopedHostel == null) {
      final membership = await _db.collection('memberships').doc(uid).get();
      scopedHostel = membership.data()?['hostel_id']?.toString();
    }
    if (scopedHostel != null && scopedHostel.isNotEmpty) {
      query = query.where('hostel_id', isEqualTo: scopedHostel);
    } else {
      return const [];
    }
    if (mineOnly && uid != null) {
      query = query.where('requester_id', isEqualTo: uid);
    } else if (assignedToMeOnly && uid != null) {
      query = query.where('assigned_to_id', isEqualTo: uid);
    }
    final snap = await query.orderBy('created_at', descending: true).get();
    return snap.docs
        .map((d) => RepairRequest.fromJson({...d.data(), 'id': d.id}))
        .toList();
  }

  @override
  Future<RepairRequest> fetchRepairDetail(String repairId) async {
    final doc = await _db.collection('repair_requests').doc(repairId).get();
    if (!doc.exists) {
      throw const HmFirebaseException('Repair request not found.');
    }
    final historySnap = await doc.reference
        .collection('history')
        .orderBy('created_at')
        .get();
    final history = historySnap.docs
        .map((h) => {...h.data(), 'id': h.id})
        .toList();
    return RepairRequest.fromJson({
      ...doc.data()!,
      'id': doc.id,
      'history': history,
    });
  }

  @override
  Future<void> createRepairRequest({
    required String hostelId,
    required String roomId,
    required RepairCategory category,
    required RepairPriority priority,
    required String title,
    required String description,
    Uint8List? photoBytes,
    String? photoMimeType,
  }) async {
    final uid = _auth.currentUser?.uid;
    if (uid == null) {
      throw const HmFirebaseException('Authentication required.');
    }

    String? beforePhotoUrl;
    if (photoBytes != null && photoBytes.isNotEmpty) {
      beforePhotoUrl = _compressor.compressToDataUri(photoBytes);
    }

    final roomSnap = await _db.collection('rooms').doc(roomId).get();
    final roomLabel = roomSnap.data()?['room_number']?.toString() ?? roomId;
    final blockLabel =
        roomSnap.data()?['block_name']?.toString() ?? 'Hostel Block';
    final ticketNumber = 1000 + (DateTime.now().millisecondsSinceEpoch % 9000);

    final ref = _db.collection('repair_requests').doc();
    await ref.set({
      'ticket_number': ticketNumber,
      'hostel_id': hostelId,
      'room_id': roomId,
      'room_label': roomLabel,
      'block_label': blockLabel,
      'requester_id': uid,
      'category': category.dbValue,
      'priority': priority.dbValue,
      'status': RepairStatus.open.dbValue,
      'title': title.trim(),
      'description': description.trim(),
      'before_photo_url': ?beforePhotoUrl,
      'created_at': FieldValue.serverTimestamp(),
    });
    await ref.collection('history').add({
      'repair_id': ref.id,
      'status': RepairStatus.open.dbValue,
      'note': 'Repair request submitted.',
      'created_at': FieldValue.serverTimestamp(),
    });
  }

  @override
  Future<void> assignRepair({
    required String repairId,
    required String staffUserId,
    required DateTime dueAt,
    String? remarks,
  }) async {
    final staffMember = await _db
        .collection('memberships')
        .doc(staffUserId)
        .get();
    final staffName =
        staffMember.data()?['member_name']?.toString() ?? 'Maintenance Staff';
    final staffPhone = staffMember.data()?['phone']?.toString();
    final orgId = staffMember.data()?['organization_id']?.toString() ?? '';

    final ref = _db.collection('repair_requests').doc(repairId);
    await ref.update({
      'status': RepairStatus.assigned.dbValue,
      'assigned_to_id': staffUserId,
      'assigned_to_name': staffName,
      'assigned_to_phone': ?staffPhone,
      'due_at': Timestamp.fromDate(dueAt),
    });
    await ref.collection('history').add({
      'repair_id': repairId,
      'status': RepairStatus.assigned.dbValue,
      'note': remarks?.trim().isNotEmpty == true
          ? remarks!.trim()
          : 'Assigned to $staffName.',
      'created_at': FieldValue.serverTimestamp(),
    });
    await _sendUserNotification(
      _db,
      userId: staffUserId,
      organizationId: orgId,
      title: 'New repair work order assigned',
      body: remarks?.trim().isNotEmpty == true
          ? remarks!.trim()
          : 'You have been assigned a new repair task.',
      routeTarget: '/maintenance/jobs',
    );
  }

  @override
  Future<void> startRepairWork(String repairId) async {
    final ref = _db.collection('repair_requests').doc(repairId);
    await ref.update({'status': RepairStatus.inProgress.dbValue});
    await ref.collection('history').add({
      'repair_id': repairId,
      'status': RepairStatus.inProgress.dbValue,
      'note': 'Work started by assigned maintenance staff.',
      'created_at': FieldValue.serverTimestamp(),
    });
  }

  @override
  Future<void> resolveRepair({
    required String repairId,
    required String resolutionNotes,
    String? materialsUsed,
    Uint8List? afterPhotoBytes,
    String? afterPhotoMimeType,
  }) async {
    String? afterPhotoUrl;
    if (afterPhotoBytes != null && afterPhotoBytes.isNotEmpty) {
      afterPhotoUrl = _compressor.compressToDataUri(afterPhotoBytes);
    }
    final ref = _db.collection('repair_requests').doc(repairId);
    final snap = await ref.get();
    await ref.update({
      'status': RepairStatus.resolved.dbValue,
      'resolution_notes': resolutionNotes.trim(),
      if (materialsUsed != null) 'materials_used': materialsUsed.trim(),
      'after_photo_url': ?afterPhotoUrl,
    });
    await ref.collection('history').add({
      'repair_id': repairId,
      'status': RepairStatus.resolved.dbValue,
      'note': resolutionNotes.trim(),
      'created_at': FieldValue.serverTimestamp(),
    });

    final requesterId = snap.data()?['requester_id']?.toString() ?? '';
    final title = snap.data()?['title']?.toString() ?? 'Repair';
    if (requesterId.isNotEmpty) {
      final mSnap = await _db.collection('memberships').doc(requesterId).get();
      await _sendUserNotification(
        _db,
        userId: requesterId,
        organizationId: mSnap.data()?['organization_id']?.toString() ?? '',
        title: 'Repair resolved: $title',
        body: resolutionNotes.trim(),
        routeTarget: '/student/repairs/$repairId',
      );
    }
  }

  @override
  Future<void> submitRepairFeedback({
    required String repairId,
    required int rating,
    required bool reopen,
    String? comment,
  }) async {
    final ref = _db.collection('repair_requests').doc(repairId);
    await ref.update({
      'student_rating': rating,
      if (reopen) 'status': RepairStatus.reopened.dbValue,
    });
    await ref.collection('history').add({
      'repair_id': repairId,
      'status':
          (reopen ? RepairStatus.reopened : RepairStatus.resolved).dbValue,
      'note': reopen
          ? 'Issue reopened by resident (${comment ?? 'follow-up needed'}).'
          : 'Confirmed fixed with $rating/5 rating.',
      'created_at': FieldValue.serverTimestamp(),
    });
  }

  @override
  Future<List<LeaveRequest>> fetchLeaveRequests({
    String? hostelId,
    bool mineOnly = false,
  }) async {
    final uid = _auth.currentUser?.uid;
    Query<Map<String, dynamic>> query = _db.collection('leave_requests');
    if (mineOnly && uid != null) {
      query = query.where('student_id', isEqualTo: uid);
    } else if (hostelId != null && hostelId.isNotEmpty) {
      query = query.where('hostel_id', isEqualTo: hostelId);
    }
    final snap = await query.orderBy('created_at', descending: true).get();
    return snap.docs
        .map((d) => LeaveRequest.fromJson({...d.data(), 'id': d.id}))
        .toList();
  }

  @override
  Future<void> applyLeave({
    required String hostelId,
    required DateTime startDate,
    required DateTime endDate,
    required String reason,
    required String destination,
    required String contactPhone,
    String? studentNote,
  }) async {
    final uid = _auth.currentUser?.uid;
    if (uid == null) {
      throw const HmFirebaseException('Authentication required.');
    }
    final memberSnap = await _db.collection('memberships').doc(uid).get();
    final mData = memberSnap.data() ?? const <String, dynamic>{};

    await _db.collection('leave_requests').add({
      'hostel_id': hostelId,
      'hostel_name': mData['hostel_name']?.toString() ?? 'Campus Hostel',
      'student_id': uid,
      'student_name': mData['member_name']?.toString() ?? 'Resident',
      'room_label': mData['room_number']?.toString() ?? 'Unassigned',
      'start_date': Timestamp.fromDate(startDate),
      'end_date': Timestamp.fromDate(endDate),
      'reason': reason.trim(),
      'destination': destination.trim(),
      'contact_phone': contactPhone.trim(),
      if (studentNote != null && studentNote.trim().isNotEmpty)
        'student_note': studentNote.trim(),
      'status': LeaveStatus.pending.dbValue,
      'created_at': FieldValue.serverTimestamp(),
    });
  }

  @override
  Future<void> decideLeave({
    required String leaveId,
    required bool approve,
    String? decisionReason,
  }) async {
    final leaveRef = _db.collection('leave_requests').doc(leaveId);
    final passRef = _db.collection('gate_passes').doc(leaveId);
    late Map<String, dynamic> leaveData;

    await _db.runTransaction((tx) async {
      final snap = await tx.get(leaveRef);
      if (!snap.exists) {
        throw const HmFirebaseException('Leave request not found.');
      }
      leaveData = snap.data()!;
      if (leaveData['status'] != LeaveStatus.pending.dbValue) {
        throw const HmFirebaseException(
          'This leave request was already reviewed.',
        );
      }
      tx.update(leaveRef, {
        'status': approve
            ? LeaveStatus.approved.dbValue
            : LeaveStatus.declined.dbValue,
        if (decisionReason != null && decisionReason.trim().isNotEmpty)
          'decision_reason': decisionReason.trim(),
        'decided_by': _auth.currentUser?.uid,
        'decided_at': FieldValue.serverTimestamp(),
        if (approve) 'gate_pass_id': passRef.id,
      });

      if (approve) {
        final endDate = parseDateTime(leaveData['end_date'])!;
        tx.set(passRef, {
          'leave_request_id': leaveId,
          'hostel_id': leaveData['hostel_id'],
          'student_id': leaveData['student_id'],
          'student_name': leaveData['student_name'],
          'room_label': leaveData['room_label'],
          'qr_token': _randomOpaqueToken('hm_gp_'),
          'valid_from': leaveData['start_date'],
          'valid_until': leaveData['end_date'],
          'expires_at': Timestamp.fromDate(
            endDate.add(const Duration(days: 1)),
          ),
          'status': GatePassStatus.active.dbValue,
          'created_at': FieldValue.serverTimestamp(),
        });
      }
    });

    final studentId = leaveData['student_id']?.toString() ?? '';
    if (studentId.isNotEmpty) {
      final mSnap = await _db.collection('memberships').doc(studentId).get();
      await _sendUserNotification(
        _db,
        userId: studentId,
        organizationId: mSnap.data()?['organization_id']?.toString() ?? '',
        title: approve ? 'Leave approved — Gate Pass ready' : 'Leave declined',
        body: approve
            ? 'Your leave request was approved. Show your QR Gate Pass at exit.'
            : (decisionReason?.trim().isNotEmpty == true
                  ? decisionReason!.trim()
                  : 'Your leave application was declined by the warden.'),
        routeTarget: approve ? '/student/gate-pass' : '/student/leave/new',
      );
    }
  }

  @override
  Future<void> cancelLeave(String leaveId) async {
    final leaveRef = _db.collection('leave_requests').doc(leaveId);
    await _db.runTransaction((tx) async {
      final leave = (await tx.get(leaveRef)).data();
      if (leave == null || !['pending', 'approved'].contains(leave['status'])) {
        throw const HmFirebaseException(
          'This leave request cannot be cancelled.',
        );
      }
      final passId = leave['gate_pass_id']?.toString();
      final passRef = passId == null
          ? null
          : _db.collection('gate_passes').doc(passId);
      if (passRef != null) {
        final pass = (await tx.get(passRef)).data();
        if (pass?['status'] == GatePassStatus.active.dbValue) {
          tx.update(passRef, {'status': GatePassStatus.revoked.dbValue});
        }
      }
      tx.update(leaveRef, {'status': LeaveStatus.cancelled.dbValue});
    });
  }

  @override
  Future<GatePass?> fetchActiveGatePass() async {
    final uid = _auth.currentUser?.uid;
    if (uid == null) return null;
    final snap = await _db
        .collection('gate_passes')
        .where('student_id', isEqualTo: uid)
        .orderBy('created_at', descending: true)
        .limit(30)
        .get();
    if (snap.docs.isEmpty) return null;
    for (final doc in snap.docs) {
      final data = doc.data();
      if (data['status'] != GatePassStatus.active.dbValue) continue;
      final leaveId = data['leave_request_id']?.toString();
      if (leaveId == null || leaveId.isEmpty) continue;
      final leave = (await _db.collection('leave_requests').doc(leaveId).get())
          .data();
      if (leave?['status'] != LeaveStatus.approved.dbValue ||
          leave?['used_gate_pass_id'] != null ||
          (leave?['gate_pass_id'] != null &&
              leave?['gate_pass_id'] != doc.id)) {
        continue;
      }
      final pass = GatePass.fromJson({...data, 'id': doc.id});
      final expires =
          parseDateTime(data['expires_at']) ??
          pass.validUntil.add(const Duration(days: 1));
      if (DateTime.now().isBefore(expires)) return pass;
    }
    return null;
  }

  @override
  Future<List<GatePass>> fetchHostelGatePasses(String hostelId) async {
    final snap = await _db
        .collection('gate_passes')
        .where('hostel_id', isEqualTo: hostelId)
        .orderBy('created_at', descending: true)
        .limit(30)
        .get();
    return snap.docs
        .map((d) => GatePass.fromJson({...d.data(), 'id': d.id}))
        .toList();
  }

  @override
  Future<void> revokeGatePass(String gatePassId) async {
    await _db.collection('gate_passes').doc(gatePassId).update({
      'status': GatePassStatus.revoked.dbValue,
    });
  }

  @override
  Future<Map<String, dynamic>> verifyGatePassQr(String qrToken) async {
    final token = qrToken.trim();
    final membership =
        (await _db.collection('memberships').doc(_auth.currentUser!.uid).get())
            .data();
    final hostelId = membership?['hostel_id']?.toString();
    if (hostelId == null || hostelId.isEmpty) {
      throw const HmFirebaseException(
        'A hostel assignment is required to verify a gate pass.',
      );
    }
    final query = await _db
        .collection('gate_passes')
        .where('hostel_id', isEqualTo: hostelId)
        .where('qr_token', isEqualTo: token)
        .limit(1)
        .get();
    if (query.docs.isEmpty) {
      return {'valid': false, 'reason': 'Unknown gate pass token.'};
    }
    final docRef = query.docs.first.reference;
    return _db.runTransaction((tx) async {
      final snap = await tx.get(docRef);
      if (!snap.exists) {
        return {'valid': false, 'reason': 'Gate pass not found.'};
      }
      final data = snap.data()!;
      final leaveRef = _db
          .collection('leave_requests')
          .doc(data['leave_request_id'] as String);
      final leave = (await tx.get(leaveRef)).data();
      if (leave?['status'] != LeaveStatus.approved.dbValue ||
          leave?['used_gate_pass_id'] != null ||
          (leave?['gate_pass_id'] != null &&
              leave?['gate_pass_id'] != docRef.id)) {
        return {
          'valid': false,
          'reason': 'Leave is no longer approved for this pass.',
        };
      }
      final status = data['status']?.toString();
      if (status != GatePassStatus.active.dbValue) {
        return {
          'valid': false,
          'reason': 'Gate pass already $status (single-use enforced).',
        };
      }
      final validFrom = parseDateTime(data['valid_from']);
      final expires =
          parseDateTime(data['expires_at']) ??
          parseDateTime(data['valid_until'])?.add(const Duration(days: 1));
      final now = DateTime.now();
      if (validFrom == null || now.isBefore(validFrom)) {
        return {'valid': false, 'reason': 'Gate pass is not valid yet.'};
      }
      if (expires == null || !now.isBefore(expires)) {
        tx.update(docRef, {'status': GatePassStatus.expired.dbValue});
        return {'valid': false, 'reason': 'Gate pass expired.'};
      }
      final scannedIso = now.toUtc().toIso8601String();
      tx.update(docRef, {
        'status': GatePassStatus.used.dbValue,
        'scanned_at': FieldValue.serverTimestamp(),
        'scanned_by': _auth.currentUser?.uid,
      });
      tx.update(leaveRef, {'used_gate_pass_id': docRef.id});
      return {
        'valid': true,
        'student_name': data['student_name'],
        'room_label': data['room_label'],
        'scanned_at': scannedIso,
      };
    });
  }

  @override
  Future<List<VisitorRecord>> fetchVisitors({
    String? hostelId,
    bool mineOnly = false,
  }) async {
    final uid = _auth.currentUser?.uid;
    Query<Map<String, dynamic>> query = _db.collection('visitor_records');
    if (mineOnly && uid != null) {
      query = query.where('student_id', isEqualTo: uid);
    } else if (hostelId != null && hostelId.isNotEmpty) {
      query = query.where('hostel_id', isEqualTo: hostelId);
    }
    final snap = await query.orderBy('created_at', descending: true).get();
    return snap.docs
        .map((d) => VisitorRecord.fromJson({...d.data(), 'id': d.id}))
        .toList();
  }

  @override
  Future<void> createVisitorRequest({
    required String hostelId,
    required String visitorName,
    required String relationship,
    required DateTime visitDate,
    required String visitTime,
    required String purpose,
  }) async {
    final uid = _auth.currentUser?.uid;
    if (uid == null) {
      throw const HmFirebaseException('Authentication required.');
    }
    await _db.collection('visitor_records').add({
      'hostel_id': hostelId,
      'student_id': uid,
      'visitor_name': visitorName.trim(),
      'relationship': relationship.trim(),
      'visit_date': Timestamp.fromDate(visitDate),
      'visit_time': visitTime.trim(),
      'purpose': purpose.trim(),
      'status': 'pending',
      'created_at': FieldValue.serverTimestamp(),
    });
  }

  @override
  Future<void> reviewVisitor({
    required String visitorId,
    required String status,
  }) async {
    final ref = _db.collection('visitor_records').doc(visitorId);
    final snap = await ref.get();
    await ref.update({'status': status, 'reviewed_by': _auth.currentUser?.uid});
    final studentId = snap.data()?['student_id']?.toString() ?? '';
    if (studentId.isNotEmpty) {
      final mSnap = await _db.collection('memberships').doc(studentId).get();
      await _sendUserNotification(
        _db,
        userId: studentId,
        organizationId: mSnap.data()?['organization_id']?.toString() ?? '',
        title: 'Visitor request $status',
        body:
            '${snap.data()?['visitor_name'] ?? 'Visitor'} pass marked $status.',
        routeTarget: '/student/visitors',
      );
    }
  }

  @override
  Future<AttendanceSummary?> fetchTodayAttendance(String hostelId) async {
    final today = _dateKey(DateTime.now());
    final uid = _auth.currentUser?.uid;
    String orgId = '';
    if (uid != null) {
      final myMember = await _db.collection('memberships').doc(uid).get();
      orgId = myMember.data()?['organization_id']?.toString() ?? '';
    }
    final attSnap = await _db
        .collection('attendance_records')
        .where('hostel_id', isEqualTo: hostelId)
        .where('attendance_date', isEqualTo: today)
        .get();
    Query<Map<String, dynamic>> membersQuery = _db
        .collection('memberships')
        .where('hostel_id', isEqualTo: hostelId)
        .where('role', isEqualTo: 'student')
        .where('status', isEqualTo: 'active');
    if (orgId.isNotEmpty) {
      membersQuery = membersQuery.where('organization_id', isEqualTo: orgId);
    }
    final membersSnap = await membersQuery.get();
    final presentCount = attSnap.docs
        .where((d) => d.data()['status'] == 'present')
        .length;
    return AttendanceSummary(
      date: DateTime.now(),
      presentCount: presentCount,
      totalResidents: membersSnap.docs.length,
    );
  }

  @override
  Future<void> markAttendance({
    required String hostelId,
    required String studentId,
    required String status,
  }) async {
    final today = _dateKey(DateTime.now());
    final docId = '${hostelId}_${today}_$studentId';
    await _db.collection('attendance_records').doc(docId).set({
      'hostel_id': hostelId,
      'student_id': studentId,
      'attendance_date': today,
      'status': status,
      'marked_by': _auth.currentUser?.uid,
      'updated_at': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }
}

class FirebaseMessRepository implements MessRepository {
  FirebaseMessRepository({
    required this.config,
    FirebaseAuth? auth,
    FirebaseFirestore? firestore,
  }) : _authOverride = auth,
       _dbOverride = firestore;

  final AppConfig config;
  final FirebaseAuth? _authOverride;
  final FirebaseFirestore? _dbOverride;

  FirebaseAuth get _auth => _authOverride ?? FirebaseAuth.instance;
  FirebaseFirestore get _db => _dbOverride ?? FirebaseFirestore.instance;

  @override
  Future<List<MealSchedule>> fetchMealSchedules({
    required String hostelId,
    required DateTime date,
  }) async {
    final uid = _auth.currentUser?.uid;
    final dateStr = _dateKey(date);
    final snap = await _db
        .collection('meal_schedules')
        .where('hostel_id', isEqualTo: hostelId)
        .where('service_date', isEqualTo: dateStr)
        .get();
    final list = snap.docs.map((d) {
      final data = Map<String, dynamic>.from(d.data());
      final bookedIds =
          (data['booked_user_ids'] as List?)
              ?.map((e) => e.toString())
              .toList() ??
          const <String>[];
      data['id'] = d.id;
      data['is_booked_by_me'] = uid != null && bookedIds.contains(uid);
      data['confirmed_bookings_count'] =
          (data['confirmed_bookings_count'] as num?)?.toInt() ??
          bookedIds.length;
      return MealSchedule.fromJson(data);
    }).toList();

    list.sort((a, b) => a.mealType.index.compareTo(b.mealType.index));
    return list;
  }

  @override
  Future<void> toggleMealBooking({required MealSchedule schedule}) async {
    final uid = _auth.currentUser?.uid;
    if (uid == null) {
      throw const HmFirebaseException('Authentication required.');
    }
    final ref = _db.collection('meal_schedules').doc(schedule.id);
    await _db.runTransaction((tx) async {
      final snap = await tx.get(ref);
      if (!snap.exists) {
        throw const HmFirebaseException('Meal schedule not found.');
      }
      final data = snap.data()!;
      final cutoff = parseDateTime(data['booking_cutoff_at']);
      if (cutoff != null && DateTime.now().isAfter(cutoff)) {
        throw const HmFirebaseException('Booking cutoff has passed.');
      }
      final booked = List<String>.from(
        (data['booked_user_ids'] as List?)?.map((e) => e.toString()) ??
            const [],
      );
      if (booked.contains(uid)) {
        booked.remove(uid);
      } else {
        booked.add(uid);
      }
      tx.update(ref, {
        'booked_user_ids': booked,
        'confirmed_bookings_count': booked.length,
      });
    });
  }

  @override
  Future<void> submitMealFeedback({
    required String scheduleId,
    required int rating,
    required List<String> tags,
    String? comment,
  }) async {
    final uid = _auth.currentUser?.uid;
    if (uid == null) {
      throw const HmFirebaseException('Authentication required.');
    }
    final schedSnap = await _db
        .collection('meal_schedules')
        .doc(scheduleId)
        .get();
    await _db.collection('meal_feedback').add({
      'schedule_id': scheduleId,
      'hostel_id': schedSnap.data()?['hostel_id']?.toString() ?? '',
      'user_id': uid,
      'rating': rating,
      'tags': tags,
      if (comment != null && comment.trim().isNotEmpty)
        'comment': comment.trim(),
      'created_at': FieldValue.serverTimestamp(),
    });
  }

  @override
  Future<void> upsertMealSchedule({
    required String hostelId,
    required DateTime serviceDate,
    required MealType mealType,
    required List<String> items,
    required String startTime,
    required String endTime,
    String? imageUrl,
    Map<String, String> itemPhotos = const {},
    DateTime? bookingCutoffAt,
  }) async {
    final dateStr = _dateKey(serviceDate);
    final docId = '${hostelId}_${dateStr}_${mealType.dbValue}';
    final cutoff =
        bookingCutoffAt ??
        DateTime(serviceDate.year, serviceDate.month, serviceDate.day, 23, 59);
    final cleanedPhotos = <String, String>{
      for (final entry in itemPhotos.entries)
        if (entry.key.trim().isNotEmpty && entry.value.trim().isNotEmpty)
          entry.key.trim(): entry.value.trim(),
    };
    final payload = <String, dynamic>{
      'hostel_id': hostelId,
      'service_date': dateStr,
      'meal_type': mealType.dbValue,
      'items': items,
      'start_time': startTime.trim(),
      'end_time': endTime.trim(),
      'booking_cutoff_at': Timestamp.fromDate(cutoff),
      'item_photos': cleanedPhotos,
      'updated_at': FieldValue.serverTimestamp(),
    };
    final mergeFields = <Object>[
      'hostel_id',
      'service_date',
      'meal_type',
      'items',
      'start_time',
      'end_time',
      'booking_cutoff_at',
      'item_photos',
      'updated_at',
    ];
    if (imageUrl != null) {
      final trimmed = imageUrl.trim();
      payload['image_url'] = trimmed.isNotEmpty ? trimmed : FieldValue.delete();
      mergeFields.add('image_url');
    }
    await _db
        .collection('meal_schedules')
        .doc(docId)
        .set(payload, SetOptions(mergeFields: mergeFields));
  }

  @override
  Future<List<StockItem>> fetchStockItems(String hostelId) async {
    final snap = await _db
        .collection('stock_items')
        .where('hostel_id', isEqualTo: hostelId)
        .orderBy('name')
        .get();
    return snap.docs
        .map((d) => StockItem.fromJson({...d.data(), 'id': d.id}))
        .toList();
  }

  @override
  Future<void> addOrAdjustStock({
    required String hostelId,
    String? itemId,
    required String name,
    required StockCategory category,
    required double deltaQuantity,
    required String unit,
    required double lowStockThreshold,
  }) async {
    if (itemId != null && itemId.isNotEmpty) {
      final ref = _db.collection('stock_items').doc(itemId);
      await _db.runTransaction((tx) async {
        final snap = await tx.get(ref);
        final current = (snap.data()?['quantity'] as num?)?.toDouble() ?? 0;
        tx.update(ref, {
          'quantity': (current + deltaQuantity).clamp(0.0, 999999.0),
          'low_stock_threshold': lowStockThreshold,
          'updated_at': FieldValue.serverTimestamp(),
        });
      });
      return;
    }

    await _db.collection('stock_items').add({
      'hostel_id': hostelId,
      'name': name.trim(),
      'category': category.dbValue,
      'quantity': deltaQuantity.clamp(0.0, 999999.0),
      'unit': unit.trim(),
      'low_stock_threshold': lowStockThreshold,
      'updated_at': FieldValue.serverTimestamp(),
    });
  }

  @override
  Future<List<WasteLog>> fetchWasteLogs(String hostelId) async {
    final snap = await _db
        .collection('waste_logs')
        .where('hostel_id', isEqualTo: hostelId)
        .orderBy('service_date', descending: true)
        .limit(30)
        .get();
    return snap.docs
        .map((d) => WasteLog.fromJson({...d.data(), 'id': d.id}))
        .toList();
  }

  @override
  Future<void> recordWaste({
    required String hostelId,
    required DateTime serviceDate,
    required MealType mealType,
    required int platesWasted,
    required double weightKg,
    String? notes,
  }) async {
    final uid = _auth.currentUser?.uid;
    if (uid == null) {
      throw const HmFirebaseException('Authentication required.');
    }
    await _db.collection('waste_logs').add({
      'hostel_id': hostelId,
      'logged_by': uid,
      'service_date': _dateKey(serviceDate),
      'meal_type': mealType.dbValue,
      'plates_wasted': platesWasted,
      'weight_kg': weightKg,
      if (notes != null && notes.trim().isNotEmpty) 'notes': notes.trim(),
      'created_at': FieldValue.serverTimestamp(),
    });
  }

  @override
  Future<MealForecastResult> fetchForecast({
    required String hostelId,
    required MealType mealType,
  }) async {
    if (!config.isForecastConfigured) {
      return MealForecastResult.insufficientHistory(
        'Forecast service is not configured. Confirmed bookings are shown separately.',
      );
    }
    final token = await _auth.currentUser?.getIdToken();
    if (token == null || token.isEmpty) {
      return MealForecastResult.insufficientHistory();
    }
    final uri = Uri.parse(
      '${config.mealForecastUrl.trim().replaceAll(RegExp(r'/+$'), '')}/forecast',
    );
    final res = await http
        .post(
          uri,
          headers: {
            'Content-Type': 'application/json',
            'Authorization': 'Bearer $token',
          },
          body: jsonEncode({
            'hostel_id': hostelId,
            'meal_type': mealType.dbValue,
          }),
        )
        .timeout(const Duration(seconds: 10));
    if (res.statusCode >= 400) {
      return MealForecastResult.insufficientHistory(
        'Forecast model unavailable (${res.statusCode}).',
      );
    }
    final decoded = jsonDecode(res.body);
    if (decoded is Map<String, dynamic>) {
      return MealForecastResult.fromJson(decoded);
    }
    return MealForecastResult.insufficientHistory();
  }

  @override
  Future<void> recordMealCheckIn({
    required String scheduleId,
    required String studentUserId,
  }) async {
    final ref = _db.collection('meal_schedules').doc(scheduleId);
    await ref.update({
      'checked_in_user_ids': FieldValue.arrayUnion([studentUserId]),
    });
  }
}

class FirebaseServicesCommunityRepository
    implements ServicesCommunityRepository {
  FirebaseServicesCommunityRepository({
    FirebaseAuth? auth,
    FirebaseFirestore? firestore,
    FlutterSecureStorage? storage,
    ImageCompressionService? compressor,
  }) : _authOverride = auth,
       _dbOverride = firestore,
       _storage = storage ?? const FlutterSecureStorage(),
       _compressor = compressor ?? const ImageCompressionService();

  final FirebaseAuth? _authOverride;
  final FirebaseFirestore? _dbOverride;
  final FlutterSecureStorage _storage;
  final ImageCompressionService _compressor;

  FirebaseAuth get _auth => _authOverride ?? FirebaseAuth.instance;
  FirebaseFirestore get _db => _dbOverride ?? FirebaseFirestore.instance;

  @override
  Future<List<LaundryOrder>> fetchLaundryOrders() async {
    final uid = _auth.currentUser?.uid;
    if (uid == null) return const [];
    final snap = await _db
        .collection('laundry_orders')
        .where('student_id', isEqualTo: uid)
        .orderBy('placed_at', descending: true)
        .get();
    return snap.docs
        .map((d) => LaundryOrder.fromJson({...d.data(), 'id': d.id}))
        .toList();
  }

  @override
  Future<List<LaundryOrder>> fetchHostelLaundry(String hostelId) async {
    final snap = await _db
        .collection('laundry_orders')
        .where('hostel_id', isEqualTo: hostelId)
        .orderBy('placed_at', descending: true)
        .limit(100)
        .get();
    return snap.docs
        .map((doc) => LaundryOrder.fromJson({...doc.data(), 'id': doc.id}))
        .toList();
  }

  @override
  Future<void> advanceLaundryOrder(String orderId, LaundryStage current) async {
    final nextIndex = current.index + 1;
    if (nextIndex >= LaundryStage.values.length) return;
    final ref = _db.collection('laundry_orders').doc(orderId);
    await _db.runTransaction((tx) async {
      final order = (await tx.get(ref)).data();
      if (order?['stage'] != current.dbValue) {
        throw const HmFirebaseException(
          'The order changed. Refresh and try again.',
        );
      }
      tx.update(ref, {
        'stage': LaundryStage.values[nextIndex].dbValue,
        'updated_at': FieldValue.serverTimestamp(),
      });
    });
  }

  @override
  Future<void> createLaundryOrder({
    required String hostelId,
    required int clothesCount,
    Map<String, int> itemsBreakdown = const {},
    Uint8List? photoBytes,
    String? photoMimeType,
    String? pickupWindow,
    String? notes,
  }) async {
    final uid = _auth.currentUser?.uid;
    if (uid == null) {
      throw const HmFirebaseException('Authentication required.');
    }
    final filteredBreakdown = <String, int>{
      for (final entry in itemsBreakdown.entries)
        if (entry.key.trim().isNotEmpty && entry.value > 0)
          entry.key.trim(): entry.value,
    };
    final effectiveCount = clothesCount > 0
        ? clothesCount
        : filteredBreakdown.values.fold<int>(0, (a, b) => a + b);
    String? photoUrl;
    if (photoBytes != null && photoBytes.isNotEmpty) {
      photoUrl = _compressor.compressToDataUri(photoBytes);
    }
    await _db.collection('laundry_orders').add({
      'hostel_id': hostelId,
      'student_id': uid,
      'order_code': 'LND-${_randomToken(5)}',
      'clothes_count': effectiveCount,
      if (filteredBreakdown.isNotEmpty) 'items_breakdown': filteredBreakdown,
      'photo_url': ?photoUrl,
      if (pickupWindow != null && pickupWindow.trim().isNotEmpty)
        'pickup_window': pickupWindow.trim(),
      'stage': LaundryStage.pickedUp.dbValue,
      if (notes != null && notes.trim().isNotEmpty) 'notes': notes.trim(),
      'placed_at': FieldValue.serverTimestamp(),
    });
  }

  @override
  Future<List<FeeRecord>> fetchFeeRecords() async {
    final uid = _auth.currentUser?.uid;
    if (uid == null) return const [];
    final snap = await _db
        .collection('fee_records')
        .where('student_id', isEqualTo: uid)
        .orderBy('due_date', descending: true)
        .get();
    return snap.docs
        .map((d) => FeeRecord.fromJson({...d.data(), 'id': d.id}))
        .toList();
  }

  @override
  Future<List<FeeReceipt>> fetchFeeReceipts() async {
    final uid = _auth.currentUser?.uid;
    if (uid == null) return const [];
    final snap = await _db
        .collection('fee_receipts')
        .where('student_id', isEqualTo: uid)
        .orderBy('paid_at', descending: true)
        .get();
    return snap.docs
        .map((d) => FeeReceipt.fromJson({...d.data(), 'id': d.id}))
        .toList();
  }

  @override
  Future<List<Notice>> fetchNotices(String hostelId) async {
    final snap = await _db
        .collection('notices')
        .where('hostel_id', isEqualTo: hostelId)
        .orderBy('created_at', descending: true)
        .limit(30)
        .get();
    return snap.docs
        .map((d) => Notice.fromJson({...d.data(), 'id': d.id}))
        .toList();
  }

  @override
  Future<void> publishNotice({
    required String hostelId,
    required String title,
    required String body,
    required String category,
  }) async {
    final uid = _auth.currentUser?.uid;
    if (uid == null) {
      throw const HmFirebaseException('Authentication required.');
    }
    final memberSnap = await _db.collection('memberships').doc(uid).get();
    final orgId = memberSnap.data()?['organization_id']?.toString() ?? '';
    final authorName =
        memberSnap.data()?['member_name']?.toString() ?? 'Warden';

    await _db.collection('notices').add({
      'hostel_id': hostelId,
      'organization_id': orgId,
      'author_id': uid,
      'author_name': authorName,
      'title': title.trim(),
      'body': body.trim(),
      'category': category.trim(),
      'is_pinned': false,
      'created_at': FieldValue.serverTimestamp(),
    });

    // Fan out inbox notifications to active hostel residents for real-time + push delivery.
    Query<Map<String, dynamic>> recipientsQuery = _db
        .collection('memberships')
        .where('hostel_id', isEqualTo: hostelId)
        .where('status', isEqualTo: 'active');
    if (orgId.isNotEmpty) {
      recipientsQuery = recipientsQuery.where(
        'organization_id',
        isEqualTo: orgId,
      );
    }
    final recipients = await recipientsQuery.get();
    final batch = _db.batch();
    for (final doc in recipients.docs) {
      final recipientUid = doc.data()['user_id']?.toString() ?? doc.id;
      if (recipientUid == uid) continue;
      batch.set(_db.collection('notifications').doc(), {
        'user_id': recipientUid,
        'organization_id': orgId,
        'title': title.trim(),
        'body': body.trim(),
        'kind': 'notice',
        'is_read': false,
        'route_target': '/inbox',
        'created_at': FieldValue.serverTimestamp(),
      });
    }
    await batch.commit();
  }

  @override
  Future<List<NotificationItem>> fetchNotifications() async {
    final uid = _auth.currentUser?.uid;
    if (uid == null) return const [];
    try {
      final snap = await _db
          .collection('notifications')
          .where('user_id', isEqualTo: uid)
          .orderBy('created_at', descending: true)
          .limit(50)
          .get();
      final items = snap.docs
          .map((d) => NotificationItem.fromJson({...d.data(), 'id': d.id}))
          .toList();
      final serializable = snap.docs.map((d) {
        final m = Map<String, dynamic>.from(d.data());
        m['id'] = d.id;
        final ts = m['created_at'];
        if (ts is Timestamp) {
          m['created_at'] = ts.toDate().toIso8601String();
        }
        return m;
      }).toList();
      await _storage.write(
        key: '$_inboxCacheKeyPrefix$uid',
        value: jsonEncode(serializable),
      );
      return items;
    } catch (_) {
      final cached = await _storage.read(key: '$_inboxCacheKeyPrefix$uid');
      if (cached != null && cached.isNotEmpty) {
        final decoded = jsonDecode(cached);
        if (decoded is List) {
          return decoded
              .whereType<Map<String, dynamic>>()
              .map(NotificationItem.fromJson)
              .toList();
        }
      }
      rethrow;
    }
  }

  @override
  Stream<NotificationItem> subscribeNotifications() {
    final uid = _auth.currentUser?.uid;
    if (uid == null) return const Stream.empty();
    return _db
        .collection('notifications')
        .where('user_id', isEqualTo: uid)
        .orderBy('created_at', descending: true)
        .limit(50)
        .snapshots()
        .map((snap) {
          if (snap.docs.isNotEmpty) {
            final d = snap.docs.first;
            return NotificationItem.fromJson({...d.data(), 'id': d.id});
          }
          return NotificationItem(
            id: '__sync__',
            title: '',
            body: '',
            kind: 'update',
            isRead: true,
            createdAt: DateTime.now(),
          );
        });
  }

  @override
  Future<void> markNotificationRead(String notificationId) async {
    await _db.collection('notifications').doc(notificationId).update({
      'is_read': true,
    });
  }

  @override
  Future<List<CommunityPost>> fetchCommunityPosts(String organizationId) async {
    final snap = await _db
        .collection('community_posts')
        .where('organization_id', isEqualTo: organizationId)
        .orderBy('created_at', descending: true)
        .get();
    return snap.docs
        .map((d) => CommunityPost.fromJson({...d.data(), 'id': d.id}))
        .toList();
  }

  @override
  Future<void> createCommunityPost({
    required String organizationId,
    required String kind,
    required String title,
    required String body,
    List<String> pollOptions = const [],
  }) async {
    final uid = _auth.currentUser?.uid;
    if (uid == null) {
      throw const HmFirebaseException('Authentication required.');
    }
    final memberSnap = await _db.collection('memberships').doc(uid).get();
    final authorName =
        memberSnap.data()?['member_name']?.toString() ?? 'Resident';
    await _db.collection('community_posts').add({
      'organization_id': organizationId,
      'author_id': uid,
      'author_name': authorName,
      'kind': kind,
      'title': title.trim(),
      'body': body.trim(),
      'reply_count': 0,
      if (pollOptions.isNotEmpty) 'poll_options': pollOptions,
      if (pollOptions.isNotEmpty)
        'poll_counts': List<int>.filled(pollOptions.length, 0),
      if (pollOptions.isNotEmpty) 'voted_user_ids': <String>[],
      'created_at': FieldValue.serverTimestamp(),
    });
  }

  @override
  Future<void> votePoll({
    required String postId,
    required int optionIndex,
  }) async {
    final uid = _auth.currentUser?.uid;
    if (uid == null) {
      throw const HmFirebaseException('Authentication required.');
    }
    final ref = _db.collection('community_posts').doc(postId);
    await _db.runTransaction((tx) async {
      final snap = await tx.get(ref);
      if (!snap.exists) return;
      final data = snap.data()!;
      final voted = List<String>.from(
        (data['voted_user_ids'] as List?)?.map((e) => e.toString()) ?? const [],
      );
      if (voted.contains(uid)) return;
      final counts = List<int>.from(
        (data['poll_counts'] as List?)?.map((e) => (e as num?)?.toInt() ?? 0) ??
            const [],
      );
      if (optionIndex < 0 || optionIndex >= counts.length) return;
      counts[optionIndex] = counts[optionIndex] + 1;
      voted.add(uid);
      tx.update(ref, {'poll_counts': counts, 'voted_user_ids': voted});
    });
  }

  @override
  Future<List<MarketplaceListing>> fetchMarketplaceListings(
    String organizationId,
  ) async {
    final snap = await _db
        .collection('marketplace_listings')
        .where('organization_id', isEqualTo: organizationId)
        .orderBy('created_at', descending: true)
        .get();
    final uid = _auth.currentUser?.uid;
    final saved = uid == null
        ? <String>{}
        : (await _db
                  .collection('users')
                  .doc(uid)
                  .collection('marketplace_bookmarks')
                  .get())
              .docs
              .map((d) => d.id)
              .toSet();
    return snap.docs
        .map(
          (d) => MarketplaceListing.fromJson({
            ...d.data(),
            'id': d.id,
            'is_saved': saved.contains(d.id),
          }),
        )
        .toList();
  }

  @override
  Future<void> setMarketplaceBookmark(String listingId, bool saved) async {
    final uid = _auth.currentUser!.uid;
    final ref = _db
        .collection('users')
        .doc(uid)
        .collection('marketplace_bookmarks')
        .doc(listingId);
    if (saved) {
      await ref.set({'saved_at': FieldValue.serverTimestamp()});
    } else {
      await ref.delete();
    }
  }

  @override
  Future<void> createMarketplaceListing({
    required String organizationId,
    required String title,
    required String description,
    required String category,
    required double price,
    Uint8List? photoBytes,
    String? photoMimeType,
  }) async {
    final uid = _auth.currentUser?.uid;
    if (uid == null) {
      throw const HmFirebaseException('Authentication required.');
    }
    String? imageUrl;
    if (photoBytes != null && photoBytes.isNotEmpty) {
      imageUrl = _compressor.compressToDataUri(photoBytes);
    }
    await _db.collection('marketplace_listings').add({
      'organization_id': organizationId,
      'seller_id': uid,
      'title': title.trim(),
      'description': description.trim(),
      'category': category,
      'price': price,
      'currency_symbol': '₹',
      'status': 'available',
      'image_url': ?imageUrl,
      'created_at': FieldValue.serverTimestamp(),
    });
  }

  @override
  Future<List<LostFoundItem>> fetchLostFoundItems(String organizationId) async {
    final snap = await _db
        .collection('lost_found_items')
        .where('organization_id', isEqualTo: organizationId)
        .orderBy('created_at', descending: true)
        .get();
    return snap.docs
        .map((d) => LostFoundItem.fromJson({...d.data(), 'id': d.id}))
        .toList();
  }

  @override
  Future<void> resolveLostFoundItem(String itemId) async {
    await _db.collection('lost_found_items').doc(itemId).update({
      'status': 'resolved',
      'resolved_at': FieldValue.serverTimestamp(),
    });
  }

  @override
  Future<void> reportLostFoundItem({
    required String organizationId,
    required String kind,
    required String title,
    required String locationText,
    required String description,
    Uint8List? photoBytes,
    String? photoMimeType,
  }) async {
    final uid = _auth.currentUser?.uid;
    if (uid == null) {
      throw const HmFirebaseException('Authentication required.');
    }
    String? imageUrl;
    if (photoBytes != null && photoBytes.isNotEmpty) {
      imageUrl = _compressor.compressToDataUri(photoBytes);
    }
    await _db.collection('lost_found_items').add({
      'organization_id': organizationId,
      'reporter_id': uid,
      'kind': kind,
      'title': title.trim(),
      'location_text': locationText.trim(),
      'description': description.trim(),
      'status': 'open',
      'image_url': ?imageUrl,
      'created_at': FieldValue.serverTimestamp(),
    });
  }

  @override
  Future<List<SharedExpense>> fetchSharedExpenses(String roomId) async {
    final snap = await _db
        .collection('shared_expenses')
        .where('room_id', isEqualTo: roomId)
        .orderBy('created_at', descending: true)
        .get();
    return snap.docs
        .map((d) => SharedExpense.fromJson({...d.data(), 'id': d.id}))
        .toList();
  }

  @override
  Future<List<Settlement>> fetchSettlements(String roomId) async {
    final snap = await _db
        .collection('expense_settlements')
        .where('room_id', isEqualTo: roomId)
        .orderBy('settled_at', descending: true)
        .get();
    return snap.docs
        .map((d) => Settlement.fromJson({...d.data(), 'id': d.id}))
        .toList();
  }

  @override
  Future<void> createSharedExpense({
    required String roomId,
    required String title,
    required String category,
    required double totalAmount,
    required int memberCount,
  }) async {
    final uid = _auth.currentUser?.uid;
    if (uid == null) {
      throw const HmFirebaseException('Authentication required.');
    }
    await _db.collection('shared_expenses').add({
      'room_id': roomId,
      'created_by': uid,
      'title': title.trim(),
      'category': category,
      'total_amount': totalAmount,
      'member_count': memberCount,
      'per_person_share': totalAmount / memberCount,
      'currency_symbol': '₹',
      'is_settled': false,
      'created_at': FieldValue.serverTimestamp(),
    });
  }

  @override
  Future<void> recordSettlement({required String expenseId}) async {
    final uid = _auth.currentUser?.uid;
    if (uid == null) {
      throw const HmFirebaseException('Authentication required.');
    }
    final expenseRef = _db.collection('shared_expenses').doc(expenseId);
    final settlementRef = _db.collection('expense_settlements').doc(expenseId);
    await _db.runTransaction((tx) async {
      final expense = (await tx.get(expenseRef)).data();
      if (expense == null || expense['created_by'] != uid) {
        throw const HmFirebaseException(
          'Only the expense creator can record settlement.',
        );
      }
      if (parseBool(expense['is_settled'])) return;
      tx.update(expenseRef, {'is_settled': true});
      tx.set(settlementRef, {
        'expense_id': expenseId,
        'room_id': expense['room_id'],
        'recorded_by': uid,
        'summary_text': expense['title'],
        'amount': expense['total_amount'],
        'currency_symbol': expense['currency_symbol'],
        'settled_at': FieldValue.serverTimestamp(),
      });
    });
  }

  @override
  Future<List<EmergencyContact>> fetchEmergencyContacts(String hostelId) async {
    final snap = await _db
        .collection('emergency_contacts')
        .where('hostel_id', isEqualTo: hostelId)
        .orderBy('created_at')
        .get();
    return snap.docs
        .map((d) => EmergencyContact.fromJson({...d.data(), 'id': d.id}))
        .toList();
  }

  @override
  Future<List<EmergencyAlert>> fetchEmergencyAlerts(
    String hostelId, {
    bool mineOnly = false,
  }) async {
    final uid = _auth.currentUser?.uid;
    Query<Map<String, dynamic>> query = _db
        .collection('emergency_alerts')
        .where('hostel_id', isEqualTo: hostelId);
    if (mineOnly && uid != null) {
      query = query.where('sender_id', isEqualTo: uid);
    }
    final snap = await query
        .orderBy('created_at', descending: true)
        .limit(20)
        .get();
    return snap.docs
        .map((d) => EmergencyAlert.fromJson({...d.data(), 'id': d.id}))
        .toList();
  }

  @override
  Future<EmergencyAlert> triggerEmergencyAlert({
    required String hostelId,
    required String roomLabel,
    required bool includeRoomLocation,
  }) async {
    final uid = _auth.currentUser?.uid;
    if (uid == null) {
      throw const HmFirebaseException('Authentication required.');
    }
    final memberSnap = await _db.collection('memberships').doc(uid).get();
    final senderName =
        memberSnap.data()?['member_name']?.toString() ?? 'Resident';
    final orgId = memberSnap.data()?['organization_id']?.toString() ?? '';
    final effectiveRoom = includeRoomLocation
        ? roomLabel
        : 'Hidden by resident';

    final ref = _db.collection('emergency_alerts').doc();
    final payload = {
      'hostel_id': hostelId,
      'sender_id': uid,
      'sender_name': senderName,
      'room_label': effectiveRoom,
      'include_room_location': includeRoomLocation,
      'status': 'submitted',
      'created_at': FieldValue.serverTimestamp(),
    };
    await ref.set(payload);

    // Notify wardens & super admins of this organization in real time.
    if (orgId.isNotEmpty) {
      final staffSnap = await _db
          .collection('memberships')
          .where('organization_id', isEqualTo: orgId)
          .where('status', isEqualTo: 'active')
          .where('role', whereIn: ['warden', 'super_admin'])
          .get();
      for (final s in staffSnap.docs) {
        final role = s.data()['role']?.toString();
        final sHostel = s.data()['hostel_id']?.toString();
        if (role == 'super_admin' ||
            (role == 'warden' && sHostel == hostelId)) {
          await _sendUserNotification(
            _db,
            userId: s.data()['user_id']?.toString() ?? s.id,
            organizationId: orgId,
            title: 'Emergency Alert from $senderName',
            body: 'Location: $effectiveRoom — Immediate review requested.',
            routeTarget: role == 'super_admin'
                ? '/admin/overview'
                : '/warden/home',
          );
        }
      }
    }

    return EmergencyAlert(
      id: ref.id,
      hostelId: hostelId,
      senderName: senderName,
      roomLabel: effectiveRoom,
      includeRoomLocation: includeRoomLocation,
      status: 'submitted',
      createdAt: DateTime.now(),
    );
  }

  @override
  Future<void> acknowledgeEmergencyAlert(String alertId) async {
    final uid = _auth.currentUser?.uid;
    if (uid == null) return;
    await _db.collection('emergency_alerts').doc(alertId).update({
      'status': 'acknowledged',
      'acknowledged_by': uid,
      'acknowledged_at': FieldValue.serverTimestamp(),
    });
  }
}
