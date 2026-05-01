import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../services/auth_service.dart';
import 'login_screen.dart';
import 'create_event_screen.dart';
import 'application_management_screen.dart';
import 'quiz_results_screen.dart';
import 'organizer_profile_screen.dart';
import 'qr_generate_screen.dart';

class OrganizerHomeScreen extends StatefulWidget {
  const OrganizerHomeScreen({super.key});

  @override
  State<OrganizerHomeScreen> createState() =>
      _OrganizerHomeScreenState();
}

class _OrganizerHomeScreenState extends State<OrganizerHomeScreen> {
  int _currentIndex = 0;

  @override
  Widget build(BuildContext context) {
    final String uid = FirebaseAuth.instance.currentUser!.uid;

    final List<Widget> screens = [
      _DashboardTab(uid: uid),
      const OrganizerProfileScreen(),
    ];

    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      body: screens[_currentIndex],
      bottomNavigationBar: BottomNavigationBar(
        selectedItemColor: Colors.blue.shade600,
        unselectedItemColor: Colors.grey,
        currentIndex: _currentIndex,
        onTap: (index) => setState(() => _currentIndex = index),
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.dashboard),
            label: 'Dashboard',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.person),
            label: 'Profile',
          ),
        ],
      ),
    );
  }
}

class _DashboardTab extends StatelessWidget {
  final String uid;
  const _DashboardTab({required this.uid});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      appBar: AppBar(
        backgroundColor: Colors.blue.shade600,
        elevation: 0,
        title: const Text(
          'Organizer Dashboard',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('events')
            .where('organizerId', isEqualTo: uid)
            .orderBy('createdAt', descending: true)
            .snapshots(),
        builder: (context, eventSnapshot) {
          int totalEvents = 0;
          int totalVolunteers = 0;
          List<QueryDocumentSnapshot> eventDocs = [];

          if (eventSnapshot.hasData) {
            eventDocs = eventSnapshot.data!.docs;
            totalEvents = eventDocs.length;
            for (var doc in eventDocs) {
              final data = doc.data() as Map<String, dynamic>;
              final registered =
                  data['registeredVolunteers'] as List? ?? [];
              totalVolunteers += registered.length;
            }
          }

          final eventIds = eventDocs.map((e) => e.id).toList();

          return StreamBuilder<QuerySnapshot>(
            stream: eventIds.isEmpty
                ? const Stream.empty()
                : FirebaseFirestore.instance
                    .collection('applications')
                    .where('eventId', whereIn: eventIds)
                    .where('status', isEqualTo: 'pending')
                    .snapshots(),
            builder: (context, pendingSnapshot) {
              final totalPending =
                  pendingSnapshot.data?.docs.length ?? 0;

              return SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Welcome Card
                    StreamBuilder<DocumentSnapshot>(
                      stream: FirebaseFirestore.instance
                          .collection('users')
                          .doc(uid)
                          .snapshots(),
                      builder: (context, userSnapshot) {
                        final orgName = userSnapshot.hasData &&
                                userSnapshot.data!.exists
                            ? (userSnapshot.data!.data()
                                        as Map<String,
                                            dynamic>)['orgName'] ??
                                (userSnapshot.data!.data()
                                    as Map<String,
                                        dynamic>)['name'] ??
                                'Organizer'
                            : 'Organizer';

                        return Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(20),
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [
                                Colors.blue.shade700,
                                Colors.blue.shade500,
                              ],
                            ),
                            borderRadius:
                                BorderRadius.circular(16),
                          ),
                          child: Column(
                            crossAxisAlignment:
                                CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Welcome, $orgName! 🏢',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 20,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 6),
                              const Text(
                                'Manage your events and volunteers!',
                                style: TextStyle(
                                  color: Colors.white70,
                                  fontSize: 14,
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),

                    const SizedBox(height: 24),

                    // Stats Row
                    Row(
                      children: [
                        _clickableStatCard(
                          value: totalEvents.toString(),
                          label: 'Total\nEvents',
                          icon: Icons.event,
                          color: Colors.blue,
                          onTap: () {
                            showModalBottomSheet(
                              context: context,
                              isScrollControlled: true,
                              shape: const RoundedRectangleBorder(
                                borderRadius: BorderRadius.vertical(
                                    top: Radius.circular(20)),
                              ),
                              builder: (context) =>
                                  _EventListSheet(
                                      eventDocs: eventDocs),
                            );
                          },
                        ),
                        const SizedBox(width: 12),
                        _clickableStatCard(
                          value: totalVolunteers.toString(),
                          label: 'Total\nVolunteers',
                          icon: Icons.people,
                          color: Colors.green,
                          onTap: () {
                            showModalBottomSheet(
                              context: context,
                              isScrollControlled: true,
                              shape: const RoundedRectangleBorder(
                                borderRadius: BorderRadius.vertical(
                                    top: Radius.circular(20)),
                              ),
                              builder: (context) =>
                                  _VolunteersByEventSheet(
                                      eventDocs: eventDocs),
                            );
                          },
                        ),
                        const SizedBox(width: 12),
                        _clickableStatCard(
                          value: totalPending.toString(),
                          label: 'Pending\nRequests',
                          icon: Icons.pending,
                          color: Colors.orange,
                          onTap: () {
                            showModalBottomSheet(
                              context: context,
                              isScrollControlled: true,
                              shape: const RoundedRectangleBorder(
                                borderRadius: BorderRadius.vertical(
                                    top: Radius.circular(20)),
                              ),
                              builder: (context) =>
                                  _PendingByEventSheet(
                                      eventDocs: eventDocs),
                            );
                          },
                        ),
                      ],
                    ),

                    const SizedBox(height: 24),

                    // Quick Actions
                    const Text(
                      'Quick Actions',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 12),

                    Row(
                      children: [
                        _actionCard(
                          icon: Icons.add_circle,
                          label: 'Create Event',
                          color: Colors.blue,
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) =>
                                    const CreateEventScreen(),
                              ),
                            );
                          },
                        ),
                        const SizedBox(width: 12),
                        _actionCard(
                          icon: Icons.people,
                          label: 'View Volunteers',
                          color: Colors.green,
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) =>
                                    const ApplicationManagementScreen(),
                              ),
                            );
                          },
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        _actionCard(
                          icon: Icons.qr_code,
                          label: 'QR Attendance',
                          color: Colors.purple,
                          onTap: () {
                            showDialog(
                              context: context,
                              builder: (context) => AlertDialog(
                                title:
                                    const Text('Select Event'),
                                content: SizedBox(
                                  width: double.maxFinite,
                                  child:
                                      StreamBuilder<QuerySnapshot>(
                                    stream: FirebaseFirestore
                                        .instance
                                        .collection('events')
                                        .where('organizerId',
                                            isEqualTo: uid)
                                        .snapshots(),
                                    builder:
                                        (context, snapshot) {
                                      if (!snapshot.hasData) {
                                        return const Center(
                                            child:
                                                CircularProgressIndicator());
                                      }
                                      final events =
                                          snapshot.data!.docs;
                                      if (events.isEmpty) {
                                        return const Padding(
                                          padding:
                                              EdgeInsets.all(16),
                                          child: Text(
                                            'No events found!\nCreate an event first.',
                                            textAlign:
                                                TextAlign.center,
                                          ),
                                        );
                                      }
                                      return ListView.builder(
                                        shrinkWrap: true,
                                        itemCount: events.length,
                                        itemBuilder:
                                            (context, index) {
                                          final data =
                                              events[index].data()
                                                  as Map<String,
                                                      dynamic>;
                                          return ListTile(
                                            leading: Icon(
                                                Icons.event,
                                                color: Colors
                                                    .purple
                                                    .shade400),
                                            title: Text(
                                                data['title'] ??
                                                    ''),
                                            trailing: const Icon(
                                                Icons
                                                    .arrow_forward_ios,
                                                size: 14),
                                            onTap: () {
                                              Navigator.pop(
                                                  context);
                                              Navigator.push(
                                                context,
                                                MaterialPageRoute(
                                                  builder:
                                                      (context) =>
                                                          QRGenerateScreen(
                                                    eventId: events[
                                                            index]
                                                        .id,
                                                    eventTitle:
                                                        data['title'] ??
                                                            '',
                                                  ),
                                                ),
                                              );
                                            },
                                          );
                                        },
                                      );
                                    },
                                  ),
                                ),
                                actions: [
                                  TextButton(
                                    onPressed: () =>
                                        Navigator.pop(context),
                                    child: const Text('Cancel'),
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                        const SizedBox(width: 12),
                        _actionCard(
                          icon: Icons.card_membership,
                          label: 'Certificates',
                          color: Colors.orange,
                          onTap: () {
                            showDialog(
                              context: context,
                              builder: (context) => AlertDialog(
                                title:
                                    const Text('Select Event'),
                                content: SizedBox(
                                  width: double.maxFinite,
                                  child:
                                      StreamBuilder<QuerySnapshot>(
                                    stream: FirebaseFirestore
                                        .instance
                                        .collection('events')
                                        .where('organizerId',
                                            isEqualTo: uid)
                                        .snapshots(),
                                    builder:
                                        (context, snapshot) {
                                      if (!snapshot.hasData) {
                                        return const Center(
                                            child:
                                                CircularProgressIndicator());
                                      }
                                      final events =
                                          snapshot.data!.docs;
                                      if (events.isEmpty) {
                                        return const Padding(
                                          padding:
                                              EdgeInsets.all(16),
                                          child: Text(
                                            'No events found!',
                                            textAlign:
                                                TextAlign.center,
                                          ),
                                        );
                                      }
                                      return ListView.builder(
                                        shrinkWrap: true,
                                        itemCount: events.length,
                                        itemBuilder:
                                            (context, index) {
                                          final data =
                                              events[index].data()
                                                  as Map<String,
                                                      dynamic>;
                                          return ListTile(
                                            leading: Icon(
                                                Icons
                                                    .card_membership,
                                                color: Colors
                                                    .orange
                                                    .shade400),
                                            title: Text(
                                                data['title'] ??
                                                    ''),
                                            trailing: const Icon(
                                                Icons
                                                    .arrow_forward_ios,
                                                size: 14),
                                            onTap: () {
                                              Navigator.pop(
                                                  context);
                                              Navigator.push(
                                                context,
                                                MaterialPageRoute(
                                                  builder:
                                                      (context) =>
                                                          _OrganizerCertificateScreen(
                                                    eventId: events[
                                                            index]
                                                        .id,
                                                    eventTitle:
                                                        data['title'] ??
                                                            '',
                                                  ),
                                                ),
                                              );
                                            },
                                          );
                                        },
                                      );
                                    },
                                  ),
                                ),
                                actions: [
                                  TextButton(
                                    onPressed: () =>
                                        Navigator.pop(context),
                                    child: const Text('Cancel'),
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        _actionCard(
                          icon: Icons.quiz,
                          label: 'Quiz Results',
                          color: Colors.indigo,
                          onTap: () {
                            showDialog(
                              context: context,
                              builder: (context) => AlertDialog(
                                title:
                                    const Text('Select Event'),
                                content: SizedBox(
                                  width: double.maxFinite,
                                  child:
                                      StreamBuilder<QuerySnapshot>(
                                    stream: FirebaseFirestore
                                        .instance
                                        .collection('events')
                                        .where('organizerId',
                                            isEqualTo: uid)
                                        .where('hasQuiz',
                                            isEqualTo: true)
                                        .snapshots(),
                                    builder:
                                        (context, snapshot) {
                                      if (!snapshot.hasData) {
                                        return const Center(
                                            child:
                                                CircularProgressIndicator());
                                      }
                                      final events =
                                          snapshot.data!.docs;
                                      if (events.isEmpty) {
                                        return const Padding(
                                          padding:
                                              EdgeInsets.all(16),
                                          child: Text(
                                            'No events with quiz found!',
                                            textAlign:
                                                TextAlign.center,
                                          ),
                                        );
                                      }
                                      return ListView.builder(
                                        shrinkWrap: true,
                                        itemCount: events.length,
                                        itemBuilder:
                                            (context, index) {
                                          final data =
                                              events[index].data()
                                                  as Map<String,
                                                      dynamic>;
                                          return ListTile(
                                            leading: Icon(
                                                Icons.event,
                                                color: Colors
                                                    .indigo
                                                    .shade400),
                                            title: Text(
                                                data['title'] ??
                                                    ''),
                                            trailing: const Icon(
                                                Icons
                                                    .arrow_forward_ios,
                                                size: 14),
                                            onTap: () {
                                              Navigator.pop(
                                                  context);
                                              Navigator.push(
                                                context,
                                                MaterialPageRoute(
                                                  builder:
                                                      (context) =>
                                                          QuizResultsScreen(
                                                    eventId: events[
                                                            index]
                                                        .id,
                                                    eventTitle:
                                                        data['title'] ??
                                                            '',
                                                  ),
                                                ),
                                              );
                                            },
                                          );
                                        },
                                      );
                                    },
                                  ),
                                ),
                                actions: [
                                  TextButton(
                                    onPressed: () =>
                                        Navigator.pop(context),
                                    child: const Text('Cancel'),
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                        const SizedBox(width: 12),
                        _actionCard(
                          icon: Icons.bar_chart,
                          label: 'Statistics',
                          color: Colors.teal,
                          onTap: () {},
                        ),
                      ],
                    ),

                    const SizedBox(height: 24),

                    // Your Events
                    const Text(
                      'Your Events',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 12),

                    if (!eventSnapshot.hasData)
                      const Center(
                          child: CircularProgressIndicator())
                    else if (eventDocs.isEmpty)
                      Center(
                        child: Column(
                          children: [
                            const SizedBox(height: 20),
                            Icon(Icons.event_busy,
                                size: 60,
                                color: Colors.grey.shade300),
                            const SizedBox(height: 12),
                            Text(
                              'No events yet!\nCreate your first event.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                  color: Colors.grey.shade500),
                            ),
                          ],
                        ),
                      )
                    else
                      ...eventDocs.map((doc) {
                        final data =
                            doc.data() as Map<String, dynamic>;
                        final date =
                            (data['date'] as Timestamp).toDate();
                        final registered =
                            data['registeredVolunteers']
                                    as List? ??
                                [];
                        final isExpired =
                            date.isBefore(DateTime.now());
                        return Padding(
                          padding:
                              const EdgeInsets.only(bottom: 12),
                          child: _myEventCard(
                            context: context,
                            eventId: doc.id,
                            title: data['title'] ?? '',
                            date:
                                '${date.day}/${date.month}/${date.year}',
                            volunteers:
                                '${registered.length} registered',
                            status: isExpired
                                ? 'expired'
                                : (data['status'] ?? 'upcoming'),
                            statusColor: isExpired
                                ? Colors.grey
                                : Colors.blue,
                            category: data['category'] ?? '',
                            hasQuiz: data['hasQuiz'] ?? false,
                            isExpired: isExpired,
                          ),
                        );
                      }),
                  ],
                ),
              );
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => const CreateEventScreen(),
            ),
          );
        },
        backgroundColor: Colors.blue.shade600,
        icon: const Icon(Icons.add, color: Colors.white),
        label: const Text(
          'New Event',
          style: TextStyle(color: Colors.white),
        ),
      ),
    );
  }

  Widget _clickableStatCard({
    required String value,
    required String label,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            boxShadow: [
              BoxShadow(
                color: Colors.grey.shade200,
                blurRadius: 6,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Column(
            children: [
              Icon(icon, color: color, size: 24),
              const SizedBox(height: 6),
              Text(
                value,
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: color,
                ),
              ),
              Text(
                label,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 11,
                  color: Colors.grey,
                ),
              ),
              const SizedBox(height: 4),
              Icon(Icons.touch_app,
                  size: 12, color: Colors.grey.shade400),
            ],
          ),
        ),
      ),
    );
  }

  Widget _actionCard({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            boxShadow: [
              BoxShadow(
                color: Colors.grey.shade200,
                blurRadius: 6,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Column(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: color, size: 28),
              ),
              const SizedBox(height: 8),
              Text(
                label,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _myEventCard({
    required BuildContext context,
    required String eventId,
    required String title,
    required String date,
    required String volunteers,
    required String status,
    required Color statusColor,
    required String category,
    required bool hasQuiz,
    required bool isExpired,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isExpired ? Colors.grey.shade50 : Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.shade200,
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 50,
            height: 50,
            decoration: BoxDecoration(
              color: isExpired
                  ? Colors.grey.shade200
                  : Colors.blue.shade50,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(Icons.event,
                color: isExpired
                    ? Colors.grey
                    : Colors.blue.shade600),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                    color: isExpired
                        ? Colors.grey.shade600
                        : Colors.black87,
                  ),
                ),
                Text(
                  '$date • $category',
                  style: const TextStyle(
                    color: Colors.grey,
                    fontSize: 13,
                  ),
                ),
                Text(
                  volunteers,
                  style: TextStyle(
                    color: isExpired
                        ? Colors.grey
                        : Colors.green.shade600,
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              // Status chip
              Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: statusColor.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  status,
                  style: TextStyle(
                    fontSize: 12,
                    color: statusColor,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              if (hasQuiz) ...[
                const SizedBox(height: 4),
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: Colors.indigo.shade50,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.quiz,
                          size: 10,
                          color: Colors.indigo.shade600),
                      const SizedBox(width: 3),
                      Text(
                        'Quiz',
                        style: TextStyle(
                          fontSize: 10,
                          color: Colors.indigo.shade600,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 4),
              // Delete Button
              GestureDetector(
                onTap: () {
                  showDialog(
                    context: context,
                    builder: (context) => AlertDialog(
                      title: const Text('Delete Event'),
                      content: Text(
                          'Are you sure you want to delete "$title"?'),
                      actions: [
                        TextButton(
                          onPressed: () =>
                              Navigator.pop(context),
                          child: const Text('Cancel'),
                        ),
                        ElevatedButton(
                          onPressed: () async {
                            Navigator.pop(context);
                            await FirebaseFirestore.instance
                                .collection('events')
                                .doc(eventId)
                                .delete();
                            ScaffoldMessenger.of(context)
                                .showSnackBar(
                              const SnackBar(
                                content:
                                    Text('🗑️ Event deleted!'),
                                backgroundColor: Colors.red,
                              ),
                            );
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.red,
                            shape: RoundedRectangleBorder(
                              borderRadius:
                                  BorderRadius.circular(8),
                            ),
                          ),
                          child: const Text(
                            'Delete',
                            style:
                                TextStyle(color: Colors.white),
                          ),
                        ),
                      ],
                    ),
                  );
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: Colors.red.shade50,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.delete_outline,
                          size: 10,
                          color: Colors.red.shade600),
                      const SizedBox(width: 3),
                      Text(
                        'Delete',
                        style: TextStyle(
                          fontSize: 10,
                          color: Colors.red.shade600,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ── Event List Bottom Sheet ──
class _EventListSheet extends StatelessWidget {
  final List<QueryDocumentSnapshot> eventDocs;
  const _EventListSheet({required this.eventDocs});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      height: MediaQuery.of(context).size.height * 0.7,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'All Events (${eventDocs.length})',
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              IconButton(
                icon: const Icon(Icons.close),
                onPressed: () => Navigator.pop(context),
              ),
            ],
          ),
          const Divider(),
          Expanded(
            child: ListView.builder(
              itemCount: eventDocs.length,
              itemBuilder: (context, index) {
                final data =
                    eventDocs[index].data() as Map<String, dynamic>;
                final date =
                    (data['date'] as Timestamp).toDate();
                final registered =
                    data['registeredVolunteers'] as List? ?? [];
                final isExpired =
                    date.isBefore(DateTime.now());
                return ListTile(
                  leading: Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: isExpired
                          ? Colors.grey.shade200
                          : Colors.blue.shade50,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(Icons.event,
                        color: isExpired
                            ? Colors.grey
                            : Colors.blue.shade600,
                        size: 20),
                  ),
                  title: Text(data['title'] ?? '',
                      style: TextStyle(
                          fontWeight: FontWeight.w600,
                          color: isExpired
                              ? Colors.grey
                              : Colors.black87)),
                  subtitle: Text(
                      '${date.day}/${date.month}/${date.year} • ${data['category'] ?? ''} ${isExpired ? '• expired' : ''}'),
                  trailing: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.blue.shade50,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      '${registered.length} volunteers',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.blue.shade600,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

// ── Volunteers By Event Sheet ──
class _VolunteersByEventSheet extends StatelessWidget {
  final List<QueryDocumentSnapshot> eventDocs;
  const _VolunteersByEventSheet({required this.eventDocs});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      height: MediaQuery.of(context).size.height * 0.7,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Volunteers by Event',
                style: TextStyle(
                    fontSize: 18, fontWeight: FontWeight.bold),
              ),
              IconButton(
                icon: const Icon(Icons.close),
                onPressed: () => Navigator.pop(context),
              ),
            ],
          ),
          const Divider(),
          Expanded(
            child: ListView.builder(
              itemCount: eventDocs.length,
              itemBuilder: (context, index) {
                final data =
                    eventDocs[index].data() as Map<String, dynamic>;
                final registered =
                    data['registeredVolunteers'] as List? ?? [];
                return Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade50,
                    borderRadius: BorderRadius.circular(12),
                    border:
                        Border.all(color: Colors.grey.shade200),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(data['title'] ?? '',
                            style: const TextStyle(
                                fontWeight: FontWeight.w600,
                                fontSize: 14)),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: registered.isEmpty
                              ? Colors.grey.shade200
                              : Colors.green.shade50,
                          borderRadius:
                              BorderRadius.circular(20),
                        ),
                        child: Text(
                          '${registered.length} volunteers',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: registered.isEmpty
                                ? Colors.grey
                                : Colors.green.shade700,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

// ── Pending By Event Sheet ──
class _PendingByEventSheet extends StatelessWidget {
  final List<QueryDocumentSnapshot> eventDocs;
  const _PendingByEventSheet({required this.eventDocs});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      height: MediaQuery.of(context).size.height * 0.7,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Pending by Event',
                style: TextStyle(
                    fontSize: 18, fontWeight: FontWeight.bold),
              ),
              IconButton(
                icon: const Icon(Icons.close),
                onPressed: () => Navigator.pop(context),
              ),
            ],
          ),
          const Divider(),
          Expanded(
            child: ListView.builder(
              itemCount: eventDocs.length,
              itemBuilder: (context, index) {
                final doc = eventDocs[index];
                final data = doc.data() as Map<String, dynamic>;
                return FutureBuilder<QuerySnapshot>(
                  future: FirebaseFirestore.instance
                      .collection('applications')
                      .where('eventId', isEqualTo: doc.id)
                      .where('status', isEqualTo: 'pending')
                      .get(),
                  builder: (context, appSnapshot) {
                    final pendingCount =
                        appSnapshot.data?.docs.length ?? 0;
                    return Container(
                      margin:
                          const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: Colors.grey.shade50,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                            color: Colors.grey.shade200),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(data['title'] ?? '',
                                style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                    fontSize: 14)),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 6),
                            decoration: BoxDecoration(
                              color: pendingCount == 0
                                  ? Colors.grey.shade200
                                  : Colors.orange.shade50,
                              borderRadius:
                                  BorderRadius.circular(20),
                            ),
                            child: Text(
                              '$pendingCount pending',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: pendingCount == 0
                                    ? Colors.grey
                                    : Colors.orange.shade700,
                                fontSize: 13,
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

// ── Organizer Certificate Screen ──
class _OrganizerCertificateScreen extends StatelessWidget {
  final String eventId;
  final String eventTitle;

  const _OrganizerCertificateScreen({
    required this.eventId,
    required this.eventTitle,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      appBar: AppBar(
        backgroundColor: Colors.orange.shade600,
        elevation: 0,
        title: const Text(
          'Issue Certificates',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('attendance')
            .where('eventId', isEqualTo: eventId)
            .snapshots(),
        builder: (context, attendanceSnapshot) {
          if (!attendanceSnapshot.hasData) {
            return const Center(
                child: CircularProgressIndicator());
          }

          final attendedVolunteers = attendanceSnapshot
              .data!.docs
              .map((d) =>
                  (d.data() as Map<String, dynamic>)['volunteerId']
                      as String)
              .toList();

          if (attendedVolunteers.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.qr_code_scanner,
                      size: 60, color: Colors.grey.shade300),
                  const SizedBox(height: 12),
                  Text(
                    'No attendance recorded yet!',
                    style: TextStyle(
                        color: Colors.grey.shade500,
                        fontSize: 16),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Volunteers must scan QR code first.',
                    style: TextStyle(
                        color: Colors.grey.shade400,
                        fontSize: 13),
                  ),
                ],
              ),
            );
          }

          return Column(
            children: [
              // Event info banner
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                color: Colors.orange.shade50,
                child: Row(
                  children: [
                    Icon(Icons.event,
                        color: Colors.orange.shade600),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment:
                            CrossAxisAlignment.start,
                        children: [
                          Text(
                            eventTitle,
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: Colors.orange.shade700,
                            ),
                          ),
                          Text(
                            'Volunteers who scanned QR code',
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.orange.shade600,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.orange.shade600,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        '${attendedVolunteers.length} attended',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              Expanded(
                child: ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: attendanceSnapshot.data!.docs.length,
                  itemBuilder: (context, index) {
                    final attendData = attendanceSnapshot
                        .data!.docs[index]
                        .data() as Map<String, dynamic>;
                    final volunteerId =
                        attendData['volunteerId'] as String;

                    return FutureBuilder<DocumentSnapshot>(
                      future: FirebaseFirestore.instance
                          .collection('users')
                          .doc(volunteerId)
                          .get(),
                      builder: (context, userSnapshot) {
                        String volunteerName = 'Volunteer';
                        String volunteerEmail = '';

                        if (userSnapshot.hasData &&
                            userSnapshot.data!.exists) {
                          final userData =
                              userSnapshot.data!.data()
                                  as Map<String, dynamic>;
                          volunteerName =
                              userData['name'] ?? 'Volunteer';
                          volunteerEmail =
                              userData['email'] ?? '';
                        }

                        final scannedAt =
                            (attendData['scannedAt'] as Timestamp?)
                                ?.toDate();

                        return Container(
                          margin: const EdgeInsets.only(
                              bottom: 12),
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius:
                                BorderRadius.circular(12),
                            border: Border.all(
                                color: Colors.green.shade200),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.grey.shade200,
                                blurRadius: 6,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 44,
                                height: 44,
                                decoration: BoxDecoration(
                                  color: Colors.green.shade50,
                                  shape: BoxShape.circle,
                                ),
                                child: Center(
                                  child: Text(
                                    volunteerName.isNotEmpty
                                        ? volunteerName[0]
                                            .toUpperCase()
                                        : '?',
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      color:
                                          Colors.green.shade600,
                                      fontSize: 18,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      volunteerName,
                                      style: const TextStyle(
                                        fontWeight:
                                            FontWeight.bold,
                                        fontSize: 15,
                                      ),
                                    ),
                                    Text(
                                      volunteerEmail,
                                      style: TextStyle(
                                        color:
                                            Colors.grey.shade500,
                                        fontSize: 12,
                                      ),
                                    ),
                                    if (scannedAt != null)
                                      Row(
                                        children: [
                                          Icon(
                                              Icons
                                                  .qr_code_scanner,
                                              size: 12,
                                              color: Colors
                                                  .green.shade600),
                                          const SizedBox(width: 4),
                                          Text(
                                            'Scanned at ${scannedAt.hour}:${scannedAt.minute.toString().padLeft(2, '0')}',
                                            style: TextStyle(
                                              fontSize: 12,
                                              color: Colors
                                                  .green.shade600,
                                            ),
                                          ),
                                        ],
                                      ),
                                  ],
                                ),
                              ),
                              Container(
                                padding:
                                    const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 6),
                                decoration: BoxDecoration(
                                  color: Colors.green.shade50,
                                  borderRadius:
                                      BorderRadius.circular(20),
                                  border: Border.all(
                                      color:
                                          Colors.green.shade300),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(Icons.verified,
                                        size: 14,
                                        color:
                                            Colors.green.shade600),
                                    const SizedBox(width: 4),
                                    Text(
                                      'Certificate\nIssued',
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        fontSize: 11,
                                        color:
                                            Colors.green.shade600,
                                        fontWeight:
                                            FontWeight.bold,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    );
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}