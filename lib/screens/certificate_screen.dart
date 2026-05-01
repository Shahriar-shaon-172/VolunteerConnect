import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

class CertificateScreen extends StatelessWidget {
  const CertificateScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser!.uid;

    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      appBar: AppBar(
        backgroundColor: Colors.blue.shade600,
        elevation: 0,
        title: const Text(
          '🎓 My Certificates',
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
      body: FutureBuilder<DocumentSnapshot>(
        future: FirebaseFirestore.instance
            .collection('users')
            .doc(uid)
            .get(),
        builder: (context, userSnapshot) {
          final volunteerName = userSnapshot.hasData &&
                  userSnapshot.data!.exists
              ? (userSnapshot.data!.data()
                      as Map<String, dynamic>)['name'] ??
                  'Volunteer'
              : 'Volunteer';

          return StreamBuilder<QuerySnapshot>(
            stream: FirebaseFirestore.instance
                .collection('attendance')
                .where('volunteerId', isEqualTo: uid)
                .snapshots(),
            builder: (context, attendanceSnapshot) {
              if (!attendanceSnapshot.hasData) {
                return const Center(
                    child: CircularProgressIndicator());
              }

              final attendances =
                  attendanceSnapshot.data!.docs;

              if (attendances.isEmpty) {
                return Center(
                  child: Column(
                    mainAxisAlignment:
                        MainAxisAlignment.center,
                    children: [
                      Icon(Icons.card_membership,
                          size: 80,
                          color: Colors.grey.shade300),
                      const SizedBox(height: 16),
                      Text(
                        'No certificates yet!',
                        style: TextStyle(
                          color: Colors.grey.shade500,
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Scan QR code at events to earn certificates.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Colors.grey.shade400,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                );
              }

              return ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: attendances.length,
                itemBuilder: (context, index) {
                  final data = attendances[index].data()
                      as Map<String, dynamic>;
                  final eventTitle =
                      data['eventTitle'] ?? 'Event';
                  final scannedAt =
                      (data['scannedAt'] as Timestamp?)
                          ?.toDate();

                  return Container(
                    margin:
                        const EdgeInsets.only(bottom: 16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius:
                          BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.grey.shade200,
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Column(
                      children: [
                        // Certificate Preview Header
                        Container(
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
                                const BorderRadius.only(
                              topLeft: Radius.circular(16),
                              topRight: Radius.circular(16),
                            ),
                          ),
                          child: Column(
                            children: [
                              const Icon(
                                Icons.workspace_premium,
                                color: Colors.amber,
                                size: 40,
                              ),
                              const SizedBox(height: 8),
                              const Text(
                                'Certificate of Participation',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'VolunteerConnect',
                                style: TextStyle(
                                  color: Colors.white
                                      .withOpacity(0.8),
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),

                        // Certificate Details
                        Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            children: [
                              _detailRow(
                                Icons.person,
                                'Volunteer',
                                volunteerName,
                              ),
                              const SizedBox(height: 8),
                              _detailRow(
                                Icons.event,
                                'Event',
                                eventTitle,
                              ),
                              if (scannedAt != null) ...[
                                const SizedBox(height: 8),
                                _detailRow(
                                  Icons.calendar_today,
                                  'Date',
                                  '${scannedAt.day}/${scannedAt.month}/${scannedAt.year}',
                                ),
                              ],
                              const SizedBox(height: 8),
                              // QR Scan badge
                              Container(
                                width: double.infinity,
                                padding:
                                    const EdgeInsets.symmetric(
                                        horizontal: 12,
                                        vertical: 8),
                                decoration: BoxDecoration(
                                  color: Colors.green.shade50,
                                  borderRadius:
                                      BorderRadius.circular(8),
                                  border: Border.all(
                                      color: Colors
                                          .green.shade200),
                                ),
                                child: Row(
                                  children: [
                                    Icon(
                                        Icons.qr_code_scanner,
                                        size: 16,
                                        color: Colors
                                            .green.shade600),
                                    const SizedBox(width: 8),
                                    Text(
                                      'Verified by QR Attendance',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: Colors
                                            .green.shade700,
                                        fontWeight:
                                            FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 16),

                              // Download Button
                              SizedBox(
                                width: double.infinity,
                                child: ElevatedButton.icon(
                                  onPressed: () =>
                                      _generateAndDownloadCertificate(
                                    context: context,
                                    volunteerName:
                                        volunteerName,
                                    eventTitle: eventTitle,
                                    date: scannedAt,
                                  ),
                                  style:
                                      ElevatedButton.styleFrom(
                                    backgroundColor:
                                        Colors.blue.shade600,
                                    padding: const EdgeInsets
                                        .symmetric(vertical: 12),
                                    shape:
                                        RoundedRectangleBorder(
                                      borderRadius:
                                          BorderRadius.circular(
                                              10),
                                    ),
                                  ),
                                  icon: const Icon(
                                      Icons.download,
                                      color: Colors.white),
                                  label: const Text(
                                    'Download Certificate',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontWeight:
                                          FontWeight.bold,
                                    ),
                                  ),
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
          );
        },
      ),
    );
  }

  Widget _detailRow(
      IconData icon, String label, String value) {
    return Row(
      children: [
        Icon(icon, size: 16, color: Colors.grey.shade500),
        const SizedBox(width: 8),
        Text(
          '$label: ',
          style: TextStyle(
            color: Colors.grey.shade500,
            fontSize: 13,
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: const TextStyle(
              fontWeight: FontWeight.w600,
              fontSize: 13,
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _generateAndDownloadCertificate({
    required BuildContext context,
    required String volunteerName,
    required String eventTitle,
    DateTime? date,
  }) async {
    final dateStr = date != null
        ? '${date.day}/${date.month}/${date.year}'
        : 'N/A';

    final pdf = pw.Document();

    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4.landscape,
        build: (pw.Context context) {
          return pw.Container(
            decoration: pw.BoxDecoration(
              border: pw.Border.all(
                color: PdfColors.blue800,
                width: 8,
              ),
            ),
            padding: const pw.EdgeInsets.all(40),
            child: pw.Column(
              mainAxisAlignment:
                  pw.MainAxisAlignment.center,
              crossAxisAlignment:
                  pw.CrossAxisAlignment.center,
              children: [
                // Header
                pw.Container(
                  padding: const pw.EdgeInsets.symmetric(
                      horizontal: 40, vertical: 10),
                  decoration: pw.BoxDecoration(
                    color: PdfColors.blue800,
                    borderRadius: const pw.BorderRadius.all(
                        pw.Radius.circular(8)),
                  ),
                  child: pw.Text(
                    'VolunteerConnect',
                    style: pw.TextStyle(
                      fontSize: 24,
                      fontWeight: pw.FontWeight.bold,
                      color: PdfColors.white,
                    ),
                  ),
                ),

                pw.SizedBox(height: 30),

                // Title
                pw.Text(
                  'Certificate of Participation',
                  style: pw.TextStyle(
                    fontSize: 32,
                    fontWeight: pw.FontWeight.bold,
                    color: PdfColors.blue900,
                  ),
                ),

                pw.SizedBox(height: 20),

                pw.Text(
                  'This is to certify that',
                  style: pw.TextStyle(
                    fontSize: 16,
                    color: PdfColors.grey700,
                  ),
                ),

                pw.SizedBox(height: 16),

                // Volunteer Name
                pw.Container(
                  padding: const pw.EdgeInsets.symmetric(
                      horizontal: 40, vertical: 8),
                  decoration: pw.BoxDecoration(
                    border: pw.Border(
                      bottom: pw.BorderSide(
                        color: PdfColors.blue800,
                        width: 2,
                      ),
                    ),
                  ),
                  child: pw.Text(
                    volunteerName,
                    style: pw.TextStyle(
                      fontSize: 28,
                      fontWeight: pw.FontWeight.bold,
                      color: PdfColors.blue900,
                    ),
                  ),
                ),

                pw.SizedBox(height: 20),

                pw.Text(
                  'has successfully participated in the volunteer event',
                  style: pw.TextStyle(
                    fontSize: 16,
                    color: PdfColors.grey700,
                  ),
                ),

                pw.SizedBox(height: 16),

                // Event Name
                pw.Container(
                  padding: const pw.EdgeInsets.all(12),
                  decoration: pw.BoxDecoration(
                    color: PdfColors.blue50,
                    borderRadius: const pw.BorderRadius.all(
                        pw.Radius.circular(8)),
                    border: pw.Border.all(
                        color: PdfColors.blue200),
                  ),
                  child: pw.Text(
                    eventTitle,
                    style: pw.TextStyle(
                      fontSize: 20,
                      fontWeight: pw.FontWeight.bold,
                      color: PdfColors.blue800,
                    ),
                    textAlign: pw.TextAlign.center,
                  ),
                ),

                pw.SizedBox(height: 30),

                // Date & Signature
                pw.Row(
                  mainAxisAlignment:
                      pw.MainAxisAlignment.spaceAround,
                  children: [
                    pw.Column(
                      children: [
                        pw.Text(
                          dateStr,
                          style: pw.TextStyle(
                            fontSize: 14,
                            fontWeight: pw.FontWeight.bold,
                          ),
                        ),
                        pw.SizedBox(height: 4),
                        pw.Container(
                          width: 150,
                          height: 1,
                          color: PdfColors.grey,
                        ),
                        pw.SizedBox(height: 4),
                        pw.Text(
                          'Date',
                          style: pw.TextStyle(
                            fontSize: 12,
                            color: PdfColors.grey600,
                          ),
                        ),
                      ],
                    ),
                    pw.Column(
                      children: [
                        pw.Text(
                          'VolunteerConnect',
                          style: pw.TextStyle(
                            fontSize: 14,
                            fontWeight: pw.FontWeight.bold,
                            color: PdfColors.blue800,
                          ),
                        ),
                        pw.SizedBox(height: 4),
                        pw.Container(
                          width: 150,
                          height: 1,
                          color: PdfColors.grey,
                        ),
                        pw.SizedBox(height: 4),
                        pw.Text(
                          'Authorized Signature',
                          style: pw.TextStyle(
                            fontSize: 12,
                            color: PdfColors.grey600,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );

    await Printing.layoutPdf(
      onLayout: (PdfPageFormat format) async =>
          pdf.save(),
      name:
          'Certificate_${volunteerName}_$eventTitle.pdf',
    );
  }
}