import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'quiz_attempt_screen.dart';

class EventDetailScreen extends StatefulWidget {
  final String eventId;
  final Map<String, dynamic> eventData;

  const EventDetailScreen({
    super.key,
    required this.eventId,
    required this.eventData,
  });

  @override
  State<EventDetailScreen> createState() => _EventDetailScreenState();
}

class _EventDetailScreenState extends State<EventDetailScreen> {
  bool _isApplying = false;

  final Map<String, Color> _categoryColors = {
    'Environment': Colors.green,
    'Education': Colors.purple,
    'Health': Colors.red,
    'Disaster Relief': Colors.orange,
    'Social Welfare': Colors.blue,
    'Animal Welfare': Colors.teal,
    'Other': Colors.grey,
  };

  Future<void> _applyToEvent() async {
    final uid = FirebaseAuth.instance.currentUser!.uid;
    final hasQuiz = widget.eventData['hasQuiz'] ?? false;

    setState(() => _isApplying = true);

    try {
      final eventRef = FirebaseFirestore.instance
          .collection('events')
          .doc(widget.eventId);
      final eventDoc = await eventRef.get();
      final data = eventDoc.data() as Map<String, dynamic>;
      final registered =
          List<String>.from(data['registeredVolunteers'] ?? []);

      if (registered.contains(uid)) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('You have already applied to this event!'),
            backgroundColor: Colors.orange,
          ),
        );
        setState(() => _isApplying = false);
        return;
      }

      registered.add(uid);
      await eventRef.update({'registeredVolunteers': registered});

      await FirebaseFirestore.instance
          .collection('applications')
          .add({
        'eventId': widget.eventId,
        'volunteerId': uid,
        'eventTitle': data['title'],
        'status': 'pending',
        'appliedAt': FieldValue.serverTimestamp(),
        'quizCompleted': !hasQuiz,
      });

      setState(() => _isApplying = false);

      if (hasQuiz) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Applied! Now complete the quiz 📝'),
            backgroundColor: Colors.blue,
          ),
        );
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (context) => QuizAttemptScreen(
              eventId: widget.eventId,
              eventTitle: data['title'],
            ),
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Successfully applied! 🎉'),
            backgroundColor: Colors.green,
          ),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      setState(() => _isApplying = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser!.uid;
    final data = widget.eventData;
    final date = (data['date'] as Timestamp).toDate();
    final category = data['category'] ?? 'Other';
    final color = _categoryColors[category] ?? Colors.grey;
    final hasQuiz = data['hasQuiz'] ?? false;
    final quota = int.tryParse(data['quota'].toString()) ?? 0;

    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      body: StreamBuilder<DocumentSnapshot>(
        stream: FirebaseFirestore.instance
            .collection('events')
            .doc(widget.eventId)
            .snapshots(),
        builder: (context, snapshot) {
          List<String> registered = List<String>.from(
              data['registeredVolunteers'] ?? []);
          bool hasApplied = registered.contains(uid);

          if (snapshot.hasData && snapshot.data!.exists) {
            final liveData =
                snapshot.data!.data() as Map<String, dynamic>;
            registered = List<String>.from(
                liveData['registeredVolunteers'] ?? []);
            hasApplied = registered.contains(uid);
          }

          final isFull = quota > 0 && registered.length >= quota;

          return CustomScrollView(
            slivers: [
              // App Bar
              SliverAppBar(
                expandedHeight: 200,
                pinned: true,
                backgroundColor: color,
                leading: IconButton(
                  icon: const Icon(Icons.arrow_back,
                      color: Colors.white),
                  onPressed: () => Navigator.pop(context),
                ),
                flexibleSpace: FlexibleSpaceBar(
                  background: Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          color,
                          color.withOpacity(0.7),
                        ],
                      ),
                    ),
                    child: Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const SizedBox(height: 40),
                          Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.2),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.volunteer_activism,
                              color: Colors.white,
                              size: 48,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),

              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Title & Category
                      Text(
                        data['title'] ?? '',
                        style: const TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 4),
                            decoration: BoxDecoration(
                              color: color.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              category,
                              style: TextStyle(
                                color: color,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          if (hasQuiz) ...[
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 12, vertical: 4),
                              decoration: BoxDecoration(
                                color: Colors.purple.shade50,
                                borderRadius:
                                    BorderRadius.circular(20),
                                border: Border.all(
                                    color: Colors.purple.shade200),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(Icons.quiz,
                                      size: 14,
                                      color: Colors.purple.shade600),
                                  const SizedBox(width: 4),
                                  Text(
                                    'Quiz Required',
                                    style: TextStyle(
                                      color: Colors.purple.shade600,
                                      fontWeight: FontWeight.w600,
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ],
                      ),

                      const SizedBox(height: 20),

                      // Info Cards
                      Row(
                        children: [
                          _infoCard(
                            icon: Icons.calendar_today,
                            label: 'Date',
                            value:
                                '${date.day}/${date.month}/${date.year}',
                            color: Colors.blue,
                          ),
                          const SizedBox(width: 12),
                          _infoCard(
                            icon: Icons.people,
                            label: 'Volunteers',
                            value: '${registered.length}/$quota',
                            color: isFull ? Colors.red : Colors.green,
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Container(
                        width: double.infinity,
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
                        child: Row(
                          children: [
                            Icon(Icons.location_on,
                                color: Colors.red.shade400, size: 20),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                data['location'] ?? '',
                                style: const TextStyle(fontSize: 15),
                              ),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 20),

                      // Description
                      const Text(
                        'About this Event',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Container(
                        width: double.infinity,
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
                        child: Text(
                          data['description'] ?? '',
                          style: TextStyle(
                            color: Colors.grey.shade700,
                            fontSize: 15,
                            height: 1.6,
                          ),
                        ),
                      ),

                      // Quiz Info
                      if (hasQuiz) ...[
                        const SizedBox(height: 20),
                        const Text(
                          'Quiz Information',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: Colors.purple.shade50,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                                color: Colors.purple.shade200),
                          ),
                          child: Column(
                            crossAxisAlignment:
                                CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Icon(Icons.info_outline,
                                      color: Colors.purple.shade600,
                                      size: 20),
                                  const SizedBox(width: 8),
                                  Text(
                                    'This event requires a quiz',
                                    style: TextStyle(
                                      color: Colors.purple.shade700,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'After applying, you must complete a quiz. Your score will be reviewed by the organizer.',
                                style: TextStyle(
                                  color: Colors.purple.shade600,
                                  fontSize: 13,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],

                      const SizedBox(height: 100),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),

      // Bottom Apply Button
      bottomNavigationBar: StreamBuilder<DocumentSnapshot>(
        stream: FirebaseFirestore.instance
            .collection('events')
            .doc(widget.eventId)
            .snapshots(),
        builder: (context, snapshot) {
          List<String> registered = List<String>.from(
              data['registeredVolunteers'] ?? []);
          bool hasApplied = registered.contains(uid);

          if (snapshot.hasData && snapshot.data!.exists) {
            final liveData =
                snapshot.data!.data() as Map<String, dynamic>;
            registered = List<String>.from(
                liveData['registeredVolunteers'] ?? []);
            hasApplied = registered.contains(uid);
          }

          final isFull = quota > 0 && registered.length >= quota;

          return Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              boxShadow: [
                BoxShadow(
                  color: Colors.grey.shade200,
                  blurRadius: 10,
                  offset: const Offset(0, -2),
                ),
              ],
            ),
            child: SafeArea(
              child: SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  onPressed: hasApplied || isFull || _isApplying
                      ? null
                      : _applyToEvent,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: hasApplied
                        ? Colors.grey.shade300
                        : isFull
                            ? Colors.red.shade100
                            : hasQuiz
                                ? Colors.purple
                                : color,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: _isApplying
                      ? const CircularProgressIndicator(
                          color: Colors.white)
                      : Row(
                          mainAxisAlignment:
                              MainAxisAlignment.center,
                          children: [
                            Icon(
                              hasApplied
                                  ? Icons.check_circle
                                  : isFull
                                      ? Icons.block
                                      : hasQuiz
                                          ? Icons.quiz
                                          : Icons.volunteer_activism,
                              color: hasApplied
                                  ? Colors.grey.shade600
                                  : Colors.white,
                              size: 20,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              hasApplied
                                  ? '✓ Already Applied'
                                  : isFull
                                      ? 'Event Full'
                                      : hasQuiz
                                          ? 'Apply & Take Quiz'
                                          : 'Apply Now',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: hasApplied
                                    ? Colors.grey.shade600
                                    : Colors.white,
                              ),
                            ),
                          ],
                        ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _infoCard({
    required IconData icon,
    required String label,
    required String value,
    required Color color,
  }) {
    return Expanded(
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
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: color, size: 20),
            const SizedBox(height: 6),
            Text(
              label,
              style: TextStyle(
                color: Colors.grey.shade500,
                fontSize: 12,
              ),
            ),
            Text(
              value,
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 16,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}