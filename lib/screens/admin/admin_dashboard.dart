import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/routes.dart';
import '../../providers/user_provider.dart';
import '../../services/firestore_service.dart';

class AdminDashboard extends StatefulWidget {
  const AdminDashboard({super.key});

  @override
  State<AdminDashboard> createState() => _AdminDashboardState();
}

class _AdminDashboardState extends State<AdminDashboard>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final FirestoreService _firestoreService = FirestoreService();
  final _searchController = TextEditingController();
  final _broadcastTitleController = TextEditingController();
  final _broadcastBodyController = TextEditingController();
  String _searchQuery = '';
  bool _isBroadcasting = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 6, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchController.dispose();
    _broadcastTitleController.dispose();
    _broadcastBodyController.dispose();
    super.dispose();
  }

  // Send broadcast
  Future<void> _sendBroadcast() async {
    if (_broadcastTitleController.text.isEmpty ||
        _broadcastBodyController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please fill in both fields.'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    setState(() => _isBroadcasting = true);

    try {
      final users = await FirebaseFirestore.instance.collection('users').get();

      for (var user in users.docs) {
        await _firestoreService.sendNotification(
          userId: user.id,
          title: _broadcastTitleController.text.trim(),
          body: _broadcastBodyController.text.trim(),
          type: 'announcement',
        );
      }

      // Save to broadcasts collection
      await FirebaseFirestore.instance.collection('broadcasts').add({
        'title': _broadcastTitleController.text.trim(),
        'body': _broadcastBodyController.text.trim(),
        'sentTo': users.docs.length,
        'createdAt': FieldValue.serverTimestamp(),
      });

      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('✅ Broadcast sent to ${users.docs.length} users!'),
            backgroundColor: Colors.green,
          ),
        );
        _broadcastTitleController.clear();
        _broadcastBodyController.clear();
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
        );
      }
    }

    setState(() => _isBroadcasting = false);
  }

  // Open Firebase Console links
  Future<void> _openFirebaseLink(String url) async {
    final uri = Uri.parse(url);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  // Suspend/Unsuspend user
  Future<void> _toggleSuspend(String userId, bool currentlySuspended) async {
    await FirebaseFirestore.instance.collection('users').doc(userId).update({
      'isSuspended': !currentlySuspended,
    });
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            currentlySuspended ? 'User unsuspended ✅' : 'User suspended ⛔',
          ),
          backgroundColor: currentlySuspended ? Colors.green : Colors.orange,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final userProvider = Provider.of<UserProvider>(context);

    return Scaffold(
      backgroundColor: const Color(0xFFEFF5F0),
      appBar: AppBar(
        backgroundColor: const Color(0xFF1A3C6E),
        elevation: 0,
        centerTitle: true,
        title: const Text(
          '⚙️ Admin Control Panel',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout, color: Colors.white),
            onPressed: () async {
              await userProvider.logout();
              if (context.mounted) {
                Navigator.pushReplacementNamed(context, AppRoutes.welcome);
              }
            },
          ),
        ],
      ),

      body: Column(
        children: [
          // ── ANALYTICS ────────────────────────────────
          _buildAnalyticsSection(),

          // ── TABS ─────────────────────────────────────
          Container(
            color: const Color(0xFF1A3C6E),
            child: TabBar(
              controller: _tabController,
              isScrollable: true,
              indicator: const UnderlineTabIndicator(
                borderSide: BorderSide(color: Colors.white, width: 3),
              ),
              labelColor: Colors.white,
              unselectedLabelColor: Colors.white54,
              labelStyle: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
              ),
              tabs: const [
                Tab(text: '✅ Approvals'),
                Tab(text: '👥 Users'),
                Tab(text: '🐄 Listings'),
                Tab(text: '🚨 Emergencies'),
                Tab(text: '📢 Broadcast'),
                Tab(text: '🔗 Firebase'),
              ],
            ),
          ),

          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                _buildApprovalsTab(),
                _buildUsersTab(),
                _buildListingsTab(),
                _buildEmergenciesTab(),
                _buildBroadcastTab(),
                _buildFirebaseTab(),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ── ANALYTICS ──────────────────────────────────────
  Widget _buildAnalyticsSection() {
    return Container(
      color: const Color(0xFF1A3C6E),
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      child: StreamBuilder<QuerySnapshot>(
        stream: _firestoreService.getAllUsers(),
        builder: (context, userSnap) {
          final totalUsers = userSnap.hasData ? userSnap.data!.docs.length : 0;
          final totalVets = userSnap.hasData
              ? userSnap.data!.docs
                    .where(
                      (d) =>
                          (d.data() as Map)['role'] == 'Vet' &&
                          (d.data() as Map)['isApproved'] == true,
                    )
                    .length
              : 0;
          final totalPastoralists = userSnap.hasData
              ? userSnap.data!.docs
                    .where((d) => (d.data() as Map)['role'] == 'Pastoralist')
                    .length
              : 0;
          final totalBuyers = userSnap.hasData
              ? userSnap.data!.docs
                    .where((d) => (d.data() as Map)['role'] == 'Buyer')
                    .length
              : 0;

          return Column(
            children: [
              Row(
                children: [
                  _analyticsCard(
                    'Total Users',
                    '$totalUsers',
                    Icons.people,
                    Colors.white,
                  ),
                  const SizedBox(width: 8),
                  _analyticsCard(
                    'Active Vets',
                    '$totalVets',
                    Icons.medical_services,
                    Colors.greenAccent,
                  ),
                  const SizedBox(width: 8),
                  _analyticsCard(
                    'Pastoralists',
                    '$totalPastoralists',
                    Icons.agriculture,
                    Colors.orangeAccent,
                  ),
                  const SizedBox(width: 8),
                  _analyticsCard(
                    'Buyers',
                    '$totalBuyers',
                    Icons.shopping_bag,
                    Colors.purpleAccent,
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  StreamBuilder<QuerySnapshot>(
                    stream: _firestoreService.getAllLivestock(),
                    builder: (context, s) => _analyticsCard(
                      'Listings',
                      '${s.hasData ? s.data!.docs.length : 0}',
                      Icons.pets,
                      Colors.brown.shade200,
                    ),
                  ),
                  const SizedBox(width: 8),
                  StreamBuilder<QuerySnapshot>(
                    stream: FirebaseFirestore.instance
                        .collection('vetRequests')
                        .snapshots(),
                    builder: (context, s) => _analyticsCard(
                      'Vet Requests',
                      '${s.hasData ? s.data!.docs.length : 0}',
                      Icons.assignment,
                      Colors.tealAccent,
                    ),
                  ),
                  const SizedBox(width: 8),
                  StreamBuilder<QuerySnapshot>(
                    stream: FirebaseFirestore.instance
                        .collection('emergencies')
                        .snapshots(),
                    builder: (context, s) => _analyticsCard(
                      'Emergencies',
                      '${s.hasData ? s.data!.docs.length : 0}',
                      Icons.warning_amber,
                      Colors.redAccent,
                    ),
                  ),
                  const SizedBox(width: 8),
                  StreamBuilder<QuerySnapshot>(
                    stream: FirebaseFirestore.instance
                        .collection('healthRecords')
                        .snapshots(),
                    builder: (context, s) => _analyticsCard(
                      'Health Records',
                      '${s.hasData ? s.data!.docs.length : 0}',
                      Icons.health_and_safety,
                      Colors.lightBlueAccent,
                    ),
                  ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _analyticsCard(
    String label,
    String value,
    IconData icon,
    Color color,
  ) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.1),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: Colors.white.withOpacity(0.2)),
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 18),
            const SizedBox(height: 4),
            Text(
              value,
              style: TextStyle(
                color: color,
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
            Text(
              label,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white70, fontSize: 9),
            ),
          ],
        ),
      ),
    );
  }

  // ── APPROVALS TAB ──────────────────────────────────
  Widget _buildApprovalsTab() {
    return StreamBuilder<QuerySnapshot>(
      stream: _firestoreService.getPendingVets(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.check_circle_outline,
                  color: Colors.green.shade300,
                  size: 60,
                ),
                const SizedBox(height: 12),
                const Text(
                  'No pending approvals',
                  style: TextStyle(color: Colors.black45),
                ),
              ],
            ),
          );
        }
        return ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: snapshot.data!.docs.length,
          separatorBuilder: (_, __) => const SizedBox(height: 12),
          itemBuilder: (context, index) {
            final doc = snapshot.data!.docs[index];
            final data = doc.data() as Map<String, dynamic>;
            return _approvalCard(
              name: data['fullName'] ?? 'Unknown',
              email: data['email'] ?? '',
              phone: data['phone'] ?? 'N/A',
              onApprove: () async {
                await _firestoreService.approveVet(doc.id);
                await _firestoreService.sendNotification(
                  userId: doc.id,
                  title: '🎉 Account Approved!',
                  body:
                      'Your vet account has been approved. You can now receive requests.',
                  type: 'announcement',
                );
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Vet approved! ✅'),
                      backgroundColor: Colors.green,
                    ),
                  );
                }
              },
              onReject: () async {
                final confirm = await showDialog<bool>(
                  context: context,
                  builder: (ctx) => AlertDialog(
                    title: const Text('Reject Vet'),
                    content: Text('Reject and remove ${data['fullName']}?'),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(ctx, false),
                        child: const Text('Cancel'),
                      ),
                      TextButton(
                        onPressed: () => Navigator.pop(ctx, true),
                        child: const Text(
                          'Reject',
                          style: TextStyle(color: Colors.red),
                        ),
                      ),
                    ],
                  ),
                );
                if (confirm == true) {
                  await _firestoreService.deleteUser(doc.id);
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Vet rejected.'),
                        backgroundColor: Colors.red,
                      ),
                    );
                  }
                }
              },
            );
          },
        );
      },
    );
  }

  // ── USERS TAB ──────────────────────────────────────
  Widget _buildUsersTab() {
    return Column(
      children: [
        Container(
          color: Colors.white,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          child: Container(
            decoration: BoxDecoration(
              color: const Color(0xFFEFF5F0),
              borderRadius: BorderRadius.circular(30),
            ),
            child: TextField(
              controller: _searchController,
              onChanged: (value) =>
                  setState(() => _searchQuery = value.toLowerCase()),
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.search, color: Colors.grey),
                hintText: 'Search by name, email or role...',
                border: InputBorder.none,
                contentPadding: EdgeInsets.symmetric(vertical: 12),
              ),
            ),
          ),
        ),
        Expanded(
          child: StreamBuilder<QuerySnapshot>(
            stream: _firestoreService.getAllUsers(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }
              if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                return const Center(child: Text('No users found.'));
              }

              final docs = snapshot.data!.docs.where((doc) {
                final data = doc.data() as Map<String, dynamic>;
                if (_searchQuery.isEmpty) return true;
                final name = (data['fullName'] ?? '').toLowerCase();
                final email = (data['email'] ?? '').toLowerCase();
                final role = (data['role'] ?? '').toLowerCase();
                return name.contains(_searchQuery) ||
                    email.contains(_searchQuery) ||
                    role.contains(_searchQuery);
              }).toList();

              if (docs.isEmpty) {
                return Center(child: Text('No results for "$_searchQuery"'));
              }

              return ListView.separated(
                padding: const EdgeInsets.all(16),
                itemCount: docs.length,
                separatorBuilder: (_, __) => const SizedBox(height: 12),
                itemBuilder: (context, index) {
                  final doc = docs[index];
                  final data = doc.data() as Map<String, dynamic>;
                  final isSuspended = data['isSuspended'] ?? false;
                  Color roleColor;
                  switch (data['role']) {
                    case 'Vet':
                      roleColor = const Color(0xFF1A3C6E);
                      break;
                    case 'Buyer':
                      roleColor = Colors.orange;
                      break;
                    case 'Admin':
                      roleColor = Colors.purple;
                      break;
                    default:
                      roleColor = const Color(0xFF6B8F3E);
                  }
                  return _userCard(
                    name: data['fullName'] ?? 'Unknown',
                    email: data['email'] ?? '',
                    phone: data['phone'] ?? 'N/A',
                    role: data['role'] ?? '',
                    roleColor: roleColor,
                    isApproved: data['isApproved'] ?? true,
                    isSuspended: isSuspended,
                    onDelete: () async {
                      final confirm = await showDialog<bool>(
                        context: context,
                        builder: (ctx) => AlertDialog(
                          title: const Text('Delete User'),
                          content: Text(
                            'Delete ${data['fullName']}? This cannot be undone.',
                          ),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.pop(ctx, false),
                              child: const Text('Cancel'),
                            ),
                            TextButton(
                              onPressed: () => Navigator.pop(ctx, true),
                              child: const Text(
                                'Delete',
                                style: TextStyle(color: Colors.red),
                              ),
                            ),
                          ],
                        ),
                      );
                      if (confirm == true) {
                        await _firestoreService.deleteUser(doc.id);
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('User deleted.'),
                              backgroundColor: Colors.red,
                            ),
                          );
                        }
                      }
                    },
                    onSuspend: () => _toggleSuspend(doc.id, isSuspended),
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }

  // ── LISTINGS TAB ───────────────────────────────────
  Widget _buildListingsTab() {
    return StreamBuilder<QuerySnapshot>(
      stream: _firestoreService.getAllLivestock(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
          return const Center(
            child: Text(
              'No listings found.',
              style: TextStyle(color: Colors.black45),
            ),
          );
        }
        return ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: snapshot.data!.docs.length,
          separatorBuilder: (_, __) => const SizedBox(height: 12),
          itemBuilder: (context, index) {
            final doc = snapshot.data!.docs[index];
            final data = doc.data() as Map<String, dynamic>;
            return _listingCard(
              animalType: data['animalType'] ?? '',
              breed: data['breed'] ?? '',
              price: data['price'] ?? '',
              location: data['location'] ?? '',
              ownerName: data['ownerName'] ?? 'Unknown',
              ownerPhone: data['ownerPhone'] ?? 'N/A',
              healthVerified: data['healthVerified'] ?? false,
              onDelete: () async {
                final confirm = await showDialog<bool>(
                  context: context,
                  builder: (ctx) => AlertDialog(
                    title: const Text('Delete Listing'),
                    content: const Text(
                      'Delete this listing? Cannot be undone.',
                    ),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(ctx, false),
                        child: const Text('Cancel'),
                      ),
                      TextButton(
                        onPressed: () => Navigator.pop(ctx, true),
                        child: const Text(
                          'Delete',
                          style: TextStyle(color: Colors.red),
                        ),
                      ),
                    ],
                  ),
                );
                if (confirm == true) {
                  await _firestoreService.deleteListing(doc.id);
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Listing deleted.'),
                        backgroundColor: Colors.red,
                      ),
                    );
                  }
                }
              },
            );
          },
        );
      },
    );
  }

  // ── EMERGENCIES TAB ────────────────────────────────
  Widget _buildEmergenciesTab() {
    return DefaultTabController(
      length: 2,
      child: Column(
        children: [
          Container(
            color: Colors.white,
            child: const TabBar(
              labelColor: Color(0xFF1A3C6E),
              unselectedLabelColor: Colors.black45,
              indicatorColor: Color(0xFF1A3C6E),
              tabs: [
                Tab(text: 'Active'),
                Tab(text: 'Resolved'),
              ],
            ),
          ),
          Expanded(
            child: TabBarView(
              children: [
                _buildEmergencyList('Active'),
                _buildEmergencyList('Resolved'),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmergencyList(String status) {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('emergencies')
          .where('status', isEqualTo: status)
          .orderBy('createdAt', descending: true)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  status == 'Active'
                      ? Icons.check_circle_outline
                      : Icons.history,
                  size: 60,
                  color: Colors.grey.shade300,
                ),
                const SizedBox(height: 12),
                Text(
                  status == 'Active'
                      ? 'No active emergencies'
                      : 'No resolved emergencies',
                  style: const TextStyle(color: Colors.black45),
                ),
              ],
            ),
          );
        }
        return ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: snapshot.data!.docs.length,
          separatorBuilder: (_, __) => const SizedBox(height: 12),
          itemBuilder: (context, index) {
            final doc = snapshot.data!.docs[index];
            final data = doc.data() as Map<String, dynamic>;
            return Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: status == 'Active'
                    ? Colors.red.shade50
                    : Colors.grey.shade50,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: status == 'Active'
                      ? Colors.red.shade200
                      : Colors.grey.shade300,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.warning_amber_rounded,
                        color: status == 'Active' ? Colors.red : Colors.grey,
                        size: 22,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          data['pastoralistName'] ?? 'Unknown',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                            color: status == 'Active'
                                ? Colors.red
                                : Colors.black87,
                          ),
                        ),
                      ),
                      // Status badge
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: status == 'Active'
                              ? Colors.red.withOpacity(0.1)
                              : Colors.green.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          status,
                          style: TextStyle(
                            color: status == 'Active'
                                ? Colors.red
                                : Colors.green,
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    data['description'] ?? '',
                    style: const TextStyle(color: Colors.black54, fontSize: 12),
                  ),
                  Row(
                    children: [
                      const Icon(
                        Icons.location_on_outlined,
                        size: 12,
                        color: Colors.black45,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        data['location'] ?? '',
                        style: const TextStyle(
                          color: Colors.black54,
                          fontSize: 12,
                        ),
                      ),
                      const SizedBox(width: 12),
                      const Icon(
                        Icons.phone_outlined,
                        size: 12,
                        color: Colors.black45,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        data['pastoralistPhone'] ?? '',
                        style: const TextStyle(
                          color: Colors.black54,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                  if (status == 'Active') ...[
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: () => FirestoreService.callNumber(
                              data['pastoralistPhone'] ?? '',
                            ),
                            icon: const Icon(
                              Icons.phone,
                              color: Colors.white,
                              size: 14,
                            ),
                            label: const Text(
                              'Call',
                              style: TextStyle(color: Colors.white),
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.red,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () async {
                              await FirebaseFirestore.instance
                                  .collection('emergencies')
                                  .doc(doc.id)
                                  .update({'status': 'Resolved'});
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text('Marked as resolved ✅'),
                                    backgroundColor: Colors.green,
                                  ),
                                );
                              }
                            },
                            icon: const Icon(
                              Icons.check_circle_outline,
                              color: Color(0xFF6B8F3E),
                              size: 14,
                            ),
                            label: const Text(
                              'Resolve',
                              style: TextStyle(color: Color(0xFF6B8F3E)),
                            ),
                            style: OutlinedButton.styleFrom(
                              side: const BorderSide(color: Color(0xFF6B8F3E)),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            );
          },
        );
      },
    );
  }

  // ── BROADCAST TAB ──────────────────────────────────
  Widget _buildBroadcastTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFF1A3C6E),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Row(
              children: [
                Icon(Icons.campaign_outlined, color: Colors.white, size: 28),
                SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Broadcast Message',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                        ),
                      ),
                      Text(
                        'Send a notification to ALL users instantly',
                        style: TextStyle(color: Colors.white70, fontSize: 12),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 20),

          const Text(
            'Notification Title',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 14,
              color: Colors.black87,
            ),
          ),
          const SizedBox(height: 8),
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(30),
              border: Border.all(color: Colors.grey.shade300),
            ),
            child: TextField(
              controller: _broadcastTitleController,
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.title_outlined, color: Colors.grey),
                hintText: 'e.g. System Maintenance Notice',
                border: InputBorder.none,
                contentPadding: EdgeInsets.symmetric(vertical: 16),
              ),
            ),
          ),

          const SizedBox(height: 16),

          const Text(
            'Message',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 14,
              color: Colors.black87,
            ),
          ),
          const SizedBox(height: 8),
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.grey.shade300),
            ),
            child: TextField(
              controller: _broadcastBodyController,
              maxLines: 5,
              decoration: const InputDecoration(
                hintText: 'Write your message to all users here...',
                hintStyle: TextStyle(fontSize: 13),
                border: InputBorder.none,
                contentPadding: EdgeInsets.all(16),
              ),
            ),
          ),

          const SizedBox(height: 20),

          SizedBox(
            width: double.infinity,
            height: 52,
            child: ElevatedButton.icon(
              onPressed: _isBroadcasting ? null : _sendBroadcast,
              icon: _isBroadcasting
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        color: Colors.white,
                        strokeWidth: 2,
                      ),
                    )
                  : const Icon(Icons.send, color: Colors.white),
              label: Text(
                _isBroadcasting ? 'Sending...' : 'Send to All Users',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF1A3C6E),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(30),
                ),
              ),
            ),
          ),

          const SizedBox(height: 24),

          const Text(
            'Recent Broadcasts',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 14,
              color: Colors.black87,
            ),
          ),
          const SizedBox(height: 10),

          StreamBuilder<QuerySnapshot>(
            stream: FirebaseFirestore.instance
                .collection('broadcasts')
                .orderBy('createdAt', descending: true)
                .limit(5)
                .snapshots(),
            builder: (context, snapshot) {
              if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                return Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.grey.shade200),
                  ),
                  child: const Text(
                    'No broadcasts yet.',
                    style: TextStyle(color: Colors.black45),
                  ),
                );
              }
              return Column(
                children: snapshot.data!.docs.map((doc) {
                  final data = doc.data() as Map<String, dynamic>;
                  return Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.05),
                          blurRadius: 6,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: const Color(0xFF1A3C6E).withOpacity(0.1),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Icon(
                            Icons.campaign_outlined,
                            color: Color(0xFF1A3C6E),
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                data['title'] ?? '',
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 13,
                                ),
                              ),
                              Text(
                                data['body'] ?? '',
                                style: const TextStyle(
                                  color: Colors.black54,
                                  fontSize: 12,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              Text(
                                'Sent to ${data['sentTo'] ?? 0} users',
                                style: const TextStyle(
                                  color: Color(0xFF6B8F3E),
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  );
                }).toList(),
              );
            },
          ),

          const SizedBox(height: 30),
        ],
      ),
    );
  }

  // ── FIREBASE TAB ───────────────────────────────────
  Widget _buildFirebaseTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFFFF6600),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Row(
              children: [
                Icon(Icons.link, color: Colors.white, size: 28),
                SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Firebase Console',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                        ),
                      ),
                      Text(
                        'Quick access to Firebase services',
                        style: TextStyle(color: Colors.white70, fontSize: 12),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 20),

          const Text(
            'Database & Storage',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 14,
              color: Colors.black54,
            ),
          ),
          const SizedBox(height: 10),

          _firebaseLink(
            icon: Icons.storage_outlined,
            title: 'Firestore Database',
            subtitle: 'View & edit all collections',
            color: const Color(0xFF1A3C6E),
            onTap: () =>
                _openFirebaseLink('https://console.firebase.google.com'),
          ),
          const SizedBox(height: 10),
          _firebaseLink(
            icon: Icons.people_outline,
            title: 'Authentication',
            subtitle: 'Manage all user accounts',
            color: const Color(0xFF6B8F3E),
            onTap: () =>
                _openFirebaseLink('https://console.firebase.google.com'),
          ),
          const SizedBox(height: 10),
          _firebaseLink(
            icon: Icons.folder_outlined,
            title: 'Storage',
            subtitle: 'View uploaded images',
            color: Colors.orange,
            onTap: () =>
                _openFirebaseLink('https://console.firebase.google.com'),
          ),

          const SizedBox(height: 20),

          const Text(
            'Monitoring',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 14,
              color: Colors.black54,
            ),
          ),
          const SizedBox(height: 10),

          _firebaseLink(
            icon: Icons.analytics_outlined,
            title: 'Analytics',
            subtitle: 'View app usage statistics',
            color: Colors.purple,
            onTap: () =>
                _openFirebaseLink('https://console.firebase.google.com'),
          ),
          const SizedBox(height: 10),
          _firebaseLink(
            icon: Icons.bug_report_outlined,
            title: 'Crashlytics',
            subtitle: 'View app crash reports',
            color: Colors.red,
            onTap: () =>
                _openFirebaseLink('https://console.firebase.google.com'),
          ),
          const SizedBox(height: 10),
          _firebaseLink(
            icon: Icons.notifications_outlined,
            title: 'Cloud Messaging',
            subtitle: 'FCM notification settings',
            color: Colors.teal,
            onTap: () =>
                _openFirebaseLink('https://console.firebase.google.com'),
          ),

          const SizedBox(height: 20),

          const Text(
            'Collections Quick View',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 14,
              color: Colors.black54,
            ),
          ),
          const SizedBox(height: 10),

          // Collections stats
          _collectionsOverview(),

          const SizedBox(height: 30),
        ],
      ),
    );
  }

  Widget _firebaseLink({
    required IconData icon,
    required String title,
    required String subtitle,
    required Color color,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: color.withOpacity(0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: color, size: 24),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                  ),
                  Text(
                    subtitle,
                    style: const TextStyle(color: Colors.black54, fontSize: 12),
                  ),
                ],
              ),
            ),
            Icon(Icons.open_in_new, color: color, size: 18),
          ],
        ),
      ),
    );
  }

  Widget _collectionsOverview() {
    final collections = [
      {'name': 'users', 'icon': Icons.people, 'color': const Color(0xFF1A3C6E)},
      {'name': 'livestock', 'icon': Icons.pets, 'color': Colors.brown},
      {'name': 'vetRequests', 'icon': Icons.assignment, 'color': Colors.teal},
      {'name': 'emergencies', 'icon': Icons.warning, 'color': Colors.red},
      {
        'name': 'healthRecords',
        'icon': Icons.health_and_safety,
        'color': Colors.indigo,
      },
      {'name': 'broadcasts', 'icon': Icons.campaign, 'color': Colors.orange},
    ];

    return Column(
      children: collections.map((col) {
        return StreamBuilder<QuerySnapshot>(
          stream: FirebaseFirestore.instance
              .collection(col['name'] as String)
              .snapshots(),
          builder: (context, snapshot) {
            final count = snapshot.hasData ? snapshot.data!.docs.length : 0;
            return Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: Colors.grey.shade200),
              ),
              child: Row(
                children: [
                  Icon(
                    col['icon'] as IconData,
                    color: col['color'] as Color,
                    size: 18,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      col['name'] as String,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: (col['color'] as Color).withOpacity(0.1),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      '$count docs',
                      style: TextStyle(
                        color: col['color'] as Color,
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      }).toList(),
    );
  }

  // ── SHARED WIDGETS ─────────────────────────────────

  Widget _approvalCard({
    required String name,
    required String email,
    required String phone,
    required VoidCallback onApprove,
    required VoidCallback onReject,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.orange.shade100),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: const Color(0xFF1A3C6E).withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(
                  Icons.medical_services_outlined,
                  color: Color(0xFF1A3C6E),
                  size: 22,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                    ),
                    Text(
                      email,
                      style: const TextStyle(
                        color: Colors.black54,
                        fontSize: 12,
                      ),
                    ),
                    Row(
                      children: [
                        const Icon(
                          Icons.phone_outlined,
                          size: 12,
                          color: Colors.black45,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          phone,
                          style: const TextStyle(
                            color: Colors.black54,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: ElevatedButton(
                  onPressed: onApprove,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF6B8F3E),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  child: const Text(
                    'Approve',
                    style: TextStyle(color: Colors.white),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton(
                  onPressed: onReject,
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: Colors.red),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  child: const Text(
                    'Reject',
                    style: TextStyle(color: Colors.red),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _userCard({
    required String name,
    required String email,
    required String phone,
    required String role,
    required Color roleColor,
    required bool isApproved,
    required bool isSuspended,
    required VoidCallback onDelete,
    required VoidCallback onSuspend,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isSuspended ? Colors.grey.shade50 : Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: isSuspended ? Border.all(color: Colors.orange.shade200) : null,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: roleColor.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(Icons.person_outline, color: roleColor, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          name,
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                          ),
                        ),
                        if (isSuspended) ...[
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.orange.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: const Text(
                              'Suspended',
                              style: TextStyle(
                                color: Colors.orange,
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    Text(
                      email,
                      style: const TextStyle(
                        color: Colors.black54,
                        fontSize: 12,
                      ),
                    ),
                    Row(
                      children: [
                        const Icon(
                          Icons.phone_outlined,
                          size: 12,
                          color: Colors.black45,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          phone,
                          style: const TextStyle(
                            color: Colors.black54,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: roleColor.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      role,
                      style: TextStyle(
                        color: roleColor,
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  if (role == 'Vet')
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: isApproved
                              ? Colors.green.withOpacity(0.1)
                              : Colors.orange.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          isApproved ? 'Approved' : 'Pending',
                          style: TextStyle(
                            color: isApproved ? Colors.green : Colors.orange,
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              // Suspend/Unsuspend
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: onSuspend,
                  icon: Icon(
                    isSuspended
                        ? Icons.lock_open_outlined
                        : Icons.block_outlined,
                    size: 14,
                    color: isSuspended ? Colors.green : Colors.orange,
                  ),
                  label: Text(
                    isSuspended ? 'Unsuspend' : 'Suspend',
                    style: TextStyle(
                      color: isSuspended ? Colors.green : Colors.orange,
                      fontSize: 12,
                    ),
                  ),
                  style: OutlinedButton.styleFrom(
                    side: BorderSide(
                      color: isSuspended ? Colors.green : Colors.orange,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              // Delete
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: onDelete,
                  icon: const Icon(
                    Icons.delete_outline,
                    size: 14,
                    color: Colors.red,
                  ),
                  label: const Text(
                    'Delete',
                    style: TextStyle(color: Colors.red, fontSize: 12),
                  ),
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: Colors.red),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _listingCard({
    required String animalType,
    required String breed,
    required String price,
    required String location,
    required String ownerName,
    required String ownerPhone,
    required bool healthVerified,
    required VoidCallback onDelete,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Colors.brown.withOpacity(0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Icon(Icons.pets, color: Colors.brown, size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        '$animalType — $breed',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                    ),
                    if (healthVerified)
                      const Row(
                        children: [
                          Icon(Icons.verified, color: Colors.green, size: 14),
                          SizedBox(width: 2),
                          Text(
                            'Verified',
                            style: TextStyle(color: Colors.green, fontSize: 11),
                          ),
                        ],
                      ),
                  ],
                ),
                Text(
                  'KSh $price • $location',
                  style: const TextStyle(color: Colors.black54, fontSize: 12),
                ),
                Row(
                  children: [
                    const Icon(
                      Icons.person_outline,
                      size: 12,
                      color: Colors.black45,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      ownerName,
                      style: const TextStyle(
                        color: Colors.black54,
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(width: 8),
                    const Icon(
                      Icons.phone_outlined,
                      size: 12,
                      color: Colors.black45,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      ownerPhone,
                      style: const TextStyle(
                        color: Colors.black54,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: onDelete,
            icon: const Icon(Icons.delete_outline, color: Colors.red, size: 20),
          ),
        ],
      ),
    );
  }
}
