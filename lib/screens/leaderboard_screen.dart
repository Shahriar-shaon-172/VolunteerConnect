import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class LeaderboardScreen extends StatelessWidget {
  const LeaderboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser!.uid;

    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      appBar: AppBar(
        backgroundColor: Colors.blue.shade600,
        elevation: 0,
        title: const Text(
          '🏆 Leaderboard',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: FutureBuilder<QuerySnapshot>(
        future: FirebaseFirestore.instance
            .collection('users')
            .where('role', isEqualTo: 'volunteer')
            .get(),
        builder: (context, userSnapshot) {
          if (!userSnapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final users = userSnapshot.data!.docs;

          return FutureBuilder<QuerySnapshot>(
            future: FirebaseFirestore.instance
                .collection('applications')
                .where('status', isEqualTo: 'approved')
                .get(),
            builder: (context, appSnapshot) {
              if (!appSnapshot.hasData) {
                return const Center(child: CircularProgressIndicator());
              }

              // Count approved applications per volunteer
              final Map<String, int> volunteerPoints = {};
              for (var app in appSnapshot.data!.docs) {
                final data = app.data() as Map<String, dynamic>;
                final volunteerId = data['volunteerId'] as String;
                volunteerPoints[volunteerId] =
                    (volunteerPoints[volunteerId] ?? 0) + 1;
              }

              // Build leaderboard list
              final leaderboard = users.map((user) {
                final data = user.data() as Map<String, dynamic>;
                return {
                  'uid': user.id,
                  'name': data['name'] ?? 'Unknown',
                  'email': data['email'] ?? '',
                  'points': volunteerPoints[user.id] ?? 0,
                };
              }).toList();

              // Sort by points descending
              leaderboard.sort((a, b) =>
                  (b['points'] as int).compareTo(a['points'] as int));

              if (leaderboard.isEmpty) {
                return Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.leaderboard,
                          size: 60, color: Colors.grey.shade300),
                      const SizedBox(height: 12),
                      Text(
                        'No volunteers yet!',
                        style: TextStyle(color: Colors.grey.shade500),
                      ),
                    ],
                  ),
                );
              }

              // Find current user rank
              final myRank = leaderboard
                      .indexWhere((v) => v['uid'] == uid) +
                  1;
              final myData = leaderboard.firstWhere(
                (v) => v['uid'] == uid,
                orElse: () => {'points': 0, 'name': ''},
              );

              return Column(
                children: [
                  // Top 3 Podium
                  if (leaderboard.length >= 3)
                    Container(
                      color: Colors.blue.shade600,
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          // 2nd Place
                          _podiumItem(
                            leaderboard[1],
                            '🥈',
                            2,
                            80,
                            Colors.grey.shade300,
                          ),
                          const SizedBox(width: 12),
                          // 1st Place
                          _podiumItem(
                            leaderboard[0],
                            '🥇',
                            1,
                            110,
                            Colors.amber.shade300,
                          ),
                          const SizedBox(width: 12),
                          // 3rd Place
                          _podiumItem(
                            leaderboard[2],
                            '🥉',
                            3,
                            60,
                            Colors.orange.shade300,
                          ),
                        ],
                      ),
                    ),

                  // My Rank Card
                  if (myRank > 0)
                    Container(
                      margin: const EdgeInsets.all(16),
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            Colors.blue.shade600,
                            Colors.blue.shade400
                          ],
                        ),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.2),
                              shape: BoxShape.circle,
                            ),
                            child: Center(
                              child: Text(
                                '#$myRank',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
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
                                const Text(
                                  'Your Rank',
                                  style: TextStyle(
                                    color: Colors.white70,
                                    fontSize: 12,
                                  ),
                                ),
                                Text(
                                  myData['name'] as String,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 16,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                '${myData['points']}',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 24,
                                ),
                              ),
                              const Text(
                                'points',
                                style: TextStyle(
                                  color: Colors.white70,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),

                  // Full List
                  Expanded(
                    child: ListView.builder(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 8),
                      itemCount: leaderboard.length,
                      itemBuilder: (context, index) {
                        final volunteer = leaderboard[index];
                        final isMe = volunteer['uid'] == uid;
                        final rank = index + 1;

                        return Container(
                          margin: const EdgeInsets.only(bottom: 10),
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: isMe
                                ? Colors.blue.shade50
                                : Colors.white,
                            borderRadius: BorderRadius.circular(12),
                            border: isMe
                                ? Border.all(
                                    color: Colors.blue.shade300,
                                    width: 1.5)
                                : null,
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
                              // Rank
                              Container(
                                width: 36,
                                height: 36,
                                decoration: BoxDecoration(
                                  color: rank == 1
                                      ? Colors.amber.shade100
                                      : rank == 2
                                          ? Colors.grey.shade200
                                          : rank == 3
                                              ? Colors.orange.shade100
                                              : Colors.grey.shade100,
                                  borderRadius:
                                      BorderRadius.circular(8),
                                ),
                                child: Center(
                                  child: Text(
                                    rank == 1
                                        ? '🥇'
                                        : rank == 2
                                            ? '🥈'
                                            : rank == 3
                                                ? '🥉'
                                                : '$rank',
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: rank <= 3 ? 18 : 14,
                                      color: Colors.grey.shade700,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),

                              // Avatar
                              Container(
                                width: 40,
                                height: 40,
                                decoration: BoxDecoration(
                                  color: isMe
                                      ? Colors.blue.shade600
                                      : Colors.grey.shade300,
                                  shape: BoxShape.circle,
                                ),
                                child: Center(
                                  child: Text(
                                    (volunteer['name'] as String)
                                        .isNotEmpty
                                        ? (volunteer['name']
                                                as String)[0]
                                            .toUpperCase()
                                        : '?',
                                    style: TextStyle(
                                      color: isMe
                                          ? Colors.white
                                          : Colors.grey.shade600,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 16,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),

                              // Name & Email
                              Expanded(
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Text(
                                          volunteer['name'] as String,
                                          style: TextStyle(
                                            fontWeight: FontWeight.bold,
                                            fontSize: 15,
                                            color: isMe
                                                ? Colors.blue.shade700
                                                : Colors.black87,
                                          ),
                                        ),
                                        if (isMe) ...[
                                          const SizedBox(width: 6),
                                          Container(
                                            padding: const EdgeInsets
                                                .symmetric(
                                                horizontal: 6,
                                                vertical: 2),
                                            decoration: BoxDecoration(
                                              color:
                                                  Colors.blue.shade600,
                                              borderRadius:
                                                  BorderRadius.circular(
                                                      10),
                                            ),
                                            child: const Text(
                                              'You',
                                              style: TextStyle(
                                                color: Colors.white,
                                                fontSize: 10,
                                                fontWeight:
                                                    FontWeight.bold,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ],
                                    ),
                                    Text(
                                      volunteer['email'] as String,
                                      style: TextStyle(
                                        color: Colors.grey.shade500,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ],
                                ),
                              ),

                              // Points
                              Column(
                                crossAxisAlignment:
                                    CrossAxisAlignment.end,
                                children: [
                                  Text(
                                    '${volunteer['points']}',
                                    style: TextStyle(
                                      fontSize: 22,
                                      fontWeight: FontWeight.bold,
                                      color: isMe
                                          ? Colors.blue.shade600
                                          : Colors.grey.shade700,
                                    ),
                                  ),
                                  Text(
                                    'pts',
                                    style: TextStyle(
                                      color: Colors.grey.shade500,
                                      fontSize: 11,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
                ],
              );
            },
          );
        },
      ),
    );
  }

  Widget _podiumItem(
    Map<String, dynamic> volunteer,
    String medal,
    int rank,
    double height,
    Color color,
  ) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(medal, style: const TextStyle(fontSize: 28)),
        const SizedBox(height: 4),
        Container(
          width: 50,
          height: 50,
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.9),
            shape: BoxShape.circle,
            border: Border.all(color: color, width: 3),
          ),
          child: Center(
            child: Text(
              (volunteer['name'] as String).isNotEmpty
                  ? (volunteer['name'] as String)[0].toUpperCase()
                  : '?',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 20,
                color: Colors.blue.shade600,
              ),
            ),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          (volunteer['name'] as String).split(' ').first,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 12,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        Text(
          '${volunteer['points']} pts',
          style: TextStyle(
            color: Colors.white.withOpacity(0.8),
            fontSize: 11,
          ),
        ),
        const SizedBox(height: 6),
        Container(
          width: 80,
          height: height,
          decoration: BoxDecoration(
            color: color,
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(8),
              topRight: Radius.circular(8),
            ),
          ),
          child: Center(
            child: Text(
              '#$rank',
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 18,
                color: Colors.white,
              ),
            ),
          ),
        ),
      ],
    );
  }
}