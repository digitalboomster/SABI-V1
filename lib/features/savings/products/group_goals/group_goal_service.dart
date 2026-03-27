import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import '../../services/savings_wallet_service.dart';
import '../../models/savings_product.dart';

/// Group Goal Service - Collaborative Savings
/// Multiple users saving together for shared goals
class GroupGoalService {
  final SavingsWalletService _walletService;
  FirebaseFirestore? _firestore;
  FirebaseAuth? _auth;

  GroupGoalService(this._walletService);

  FirebaseFirestore get _firebaseFirestore {
    _firestore ??= FirebaseFirestore.instance;
    return _firebaseFirestore;
  }

  FirebaseAuth get _firebaseAuth {
    _auth ??= FirebaseAuth.instance;
    return _auth!;
  }

  String get _userId => _firebaseAuth.currentUser?.uid ?? '';

  CollectionReference get _groupGoalsCollection {
    if (_userId.isEmpty) {
      throw Exception('User must be authenticated');
    }
    return _firebaseFirestore
        .collection('users')
        .doc(_userId)
        .collection('group_goals');
  }

  /// Create group goal
  Future<GroupGoalProduct> createGroupGoal({
    required String goalName,
    required double targetAmount,
    required DateTime targetDate,
    List<String>? memberIds,
  }) async {
    final groupGoal = GroupGoalProduct(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      userId: _userId,
      balance: 0.0,
      createdAt: DateTime.now(),
      metadata: {
        'goalName': goalName,
        'targetAmount': targetAmount,
        'targetDate': Timestamp.fromDate(targetDate),
        'members': memberIds ?? [_userId],
        'adminId': _userId,
      },
    );

    await _walletService.createProduct(groupGoal);
    await _groupGoalsCollection.doc(groupGoal.id).set({
      'goalName': goalName,
      'targetAmount': targetAmount,
      'targetDate': Timestamp.fromDate(targetDate),
      'members': memberIds ?? [_userId],
      'adminId': _userId,
      'createdAt': Timestamp.now(),
    });

    return groupGoal;
  }

  /// Invite member to group goal
  Future<void> inviteMember(String groupGoalId, String memberEmail) async {
    // TODO: Send invitation (email/push notification)
    await _groupGoalsCollection.doc(groupGoalId).update({
      'pendingInvites': FieldValue.arrayUnion([memberEmail]),
    });
  }

  /// Get member contributions
  Future<Map<String, double>> getMemberContributions(String groupGoalId) async {
    final transactions = await _walletService.getProductTransactions(groupGoalId);
    final contributions = <String, double>{};

    for (final transaction in transactions) {
      if (transaction['type'] == 'deposit') {
        final userId = transaction['userId'] as String? ?? 'unknown';
        contributions[userId] = (contributions[userId] ?? 0.0) +
            (transaction['amount'] as num).toDouble();
      }
    }

    return contributions;
  }

  /// Get group goal leaderboard (with privacy toggle)
  Future<List<Map<String, dynamic>>> getLeaderboard(
    String groupGoalId, {
    bool anonymize = true,
  }) async {
    final contributions = await getMemberContributions(groupGoalId);
    final sorted = contributions.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    return sorted.asMap().entries.map((entry) {
      final index = entry.key;
      final userId = entry.value.key;
      final amount = entry.value.value;

      return {
        'rank': index + 1,
        'userId': anonymize ? 'User ${index + 1}' : userId,
        'amount': amount,
        'avatar': '👤', // Placeholder
      };
    }).toList();
  }

  /// Get real-time stream of group goal updates
  Stream<Map<String, dynamic>> watchGroupGoal(String groupGoalId) {
    return _groupGoalsCollection.doc(groupGoalId).snapshots().map((snapshot) {
      if (!snapshot.exists) {
        throw Exception('Group goal not found');
      }
      final data = snapshot.data() as Map<String, dynamic>;
      return {
        'id': snapshot.id,
        ...data,
      };
    });
  }

  /// Get member permission level
  Future<GroupGoalPermission> getMemberPermission(
    String groupGoalId,
    String userId,
  ) async {
    try {
      final doc = await _groupGoalsCollection.doc(groupGoalId).get();
      if (!doc.exists) return GroupGoalPermission.viewer;
      
      final data = doc.data() as Map<String, dynamic>;
      final adminId = data['adminId'] as String?;
      
      if (adminId == userId) {
        return GroupGoalPermission.admin;
      }
      
      final members = (data['members'] as List<dynamic>?) ?? [];
      if (members.contains(userId)) {
        return GroupGoalPermission.contributor;
      }
      
      return GroupGoalPermission.viewer;
    } catch (e) {
      debugPrint('Error getting member permission: $e');
      return GroupGoalPermission.viewer;
    }
  }

  /// Remove member from group goal (admin only)
  Future<void> removeMember(String groupGoalId, String memberId) async {
    final permission = await getMemberPermission(groupGoalId, _userId);
    if (permission != GroupGoalPermission.admin) {
      throw Exception('Only admins can remove members');
    }
    
    await _groupGoalsCollection.doc(groupGoalId).update({
      'members': FieldValue.arrayRemove([memberId]),
    });
  }

  /// Accept invitation to group goal
  Future<void> acceptInvitation(String groupGoalId) async {
    await _groupGoalsCollection.doc(groupGoalId).update({
      'members': FieldValue.arrayUnion([_userId]),
      'pendingInvites': FieldValue.arrayRemove([_firebaseAuth.currentUser?.email]),
    });
  }

  /// Decline invitation
  Future<void> declineInvitation(String groupGoalId) async {
    await _groupGoalsCollection.doc(groupGoalId).update({
      'pendingInvites': FieldValue.arrayRemove([_firebaseAuth.currentUser?.email]),
    });
  }

  /// Get pending invitations for current user
  Stream<List<Map<String, dynamic>>> watchPendingInvitations() {
    return _groupGoalsCollection
        .where('pendingInvites', arrayContains: _firebaseAuth.currentUser?.email)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) {
        final data = doc.data() as Map<String, dynamic>;
        return {
          'id': doc.id,
          'goalName': data['goalName'],
          'targetAmount': data['targetAmount'],
          'adminId': data['adminId'],
          ...data,
        };
      }).toList();
    });
  }
}

/// Group Goal Permission Levels
enum GroupGoalPermission {
  admin,       // Full control
  contributor, // Can contribute and view
  viewer,      // Read-only
}

