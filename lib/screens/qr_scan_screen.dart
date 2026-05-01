import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class QRScanScreen extends StatefulWidget {
  const QRScanScreen({super.key});

  @override
  State<QRScanScreen> createState() => _QRScanScreenState();
}

class _QRScanScreenState extends State<QRScanScreen> {
  MobileScannerController cameraController =
      MobileScannerController();
  bool _isProcessing = false;
  bool _scanComplete = false;
  String _resultMessage = '';
  bool _isSuccess = false;

  Future<void> _processQRCode(String qrData) async {
    if (_isProcessing || _scanComplete) return;

    setState(() => _isProcessing = true);

    // Validate QR format
    if (!qrData.startsWith('volunteer_connect_event:')) {
      setState(() {
        _isProcessing = false;
        _resultMessage = '❌ Invalid QR code!';
        _isSuccess = false;
        _scanComplete = true;
      });
      return;
    }

    final eventId = qrData.replaceFirst(
        'volunteer_connect_event:', '');
    final uid = FirebaseAuth.instance.currentUser!.uid;

    try {
      // Check if event exists
      final eventDoc = await FirebaseFirestore.instance
          .collection('events')
          .doc(eventId)
          .get();

      if (!eventDoc.exists) {
        setState(() {
          _isProcessing = false;
          _resultMessage = '❌ Event not found!';
          _isSuccess = false;
          _scanComplete = true;
        });
        return;
      }

      final eventData = eventDoc.data() as Map<String, dynamic>;

      // Check if volunteer applied and approved
      final appQuery = await FirebaseFirestore.instance
          .collection('applications')
          .where('eventId', isEqualTo: eventId)
          .where('volunteerId', isEqualTo: uid)
          .get();

      if (appQuery.docs.isEmpty) {
        setState(() {
          _isProcessing = false;
          _resultMessage =
              '❌ You have not applied to this event!';
          _isSuccess = false;
          _scanComplete = true;
        });
        return;
      }

      final appData =
          appQuery.docs.first.data() as Map<String, dynamic>;
      if (appData['status'] != 'approved') {
        setState(() {
          _isProcessing = false;
          _resultMessage =
              '❌ Your application is not approved yet!';
          _isSuccess = false;
          _scanComplete = true;
        });
        return;
      }

      // Check if already marked attendance
      final existingAttendance = await FirebaseFirestore.instance
          .collection('attendance')
          .where('eventId', isEqualTo: eventId)
          .where('volunteerId', isEqualTo: uid)
          .get();

      if (existingAttendance.docs.isNotEmpty) {
        setState(() {
          _isProcessing = false;
          _resultMessage =
              '✅ Attendance already recorded!';
          _isSuccess = true;
          _scanComplete = true;
        });
        return;
      }

      // Mark attendance
      await FirebaseFirestore.instance
          .collection('attendance')
          .add({
        'eventId': eventId,
        'eventTitle': eventData['title'] ?? '',
        'volunteerId': uid,
        'scannedAt': FieldValue.serverTimestamp(),
      });

      // Update application
      await appQuery.docs.first.reference
          .update({'attendanceMarked': true});

      setState(() {
        _isProcessing = false;
        _resultMessage =
            '✅ Attendance marked successfully!\n${eventData['title']}';
        _isSuccess = true;
        _scanComplete = true;
      });
    } catch (e) {
      setState(() {
        _isProcessing = false;
        _resultMessage = '❌ Error: $e';
        _isSuccess = false;
        _scanComplete = true;
      });
    }
  }

  @override
  void dispose() {
    cameraController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        elevation: 0,
        title: const Text(
          'Scan QR Code',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.flash_on, color: Colors.white),
            onPressed: () => cameraController.toggleTorch(),
          ),
        ],
      ),
      body: _scanComplete
          ? _buildResultScreen()
          : Stack(
              children: [
                // Camera
                MobileScanner(
                  controller: cameraController,
                  onDetect: (capture) {
                    final barcodes = capture.barcodes;
                    if (barcodes.isNotEmpty) {
                      final barcode = barcodes.first;
                      if (barcode.rawValue != null) {
                        _processQRCode(barcode.rawValue!);
                      }
                    }
                  },
                ),

                // Overlay
                Container(
                  decoration: BoxDecoration(
                    color: Colors.black.withOpacity(0.5),
                  ),
                ),

                // Scan Frame
                Center(
                  child: Container(
                    width: 250,
                    height: 250,
                    decoration: BoxDecoration(
                      border: Border.all(
                        color: Colors.blue.shade400,
                        width: 3,
                      ),
                      borderRadius: BorderRadius.circular(12),
                      color: Colors.transparent,
                    ),
                    child: Stack(
                      children: [
                        // Corner decorations
                        Positioned(
                          top: 0,
                          left: 0,
                          child: _corner(true, true),
                        ),
                        Positioned(
                          top: 0,
                          right: 0,
                          child: _corner(true, false),
                        ),
                        Positioned(
                          bottom: 0,
                          left: 0,
                          child: _corner(false, true),
                        ),
                        Positioned(
                          bottom: 0,
                          right: 0,
                          child: _corner(false, false),
                        ),
                      ],
                    ),
                  ),
                ),

                // Instructions
                Positioned(
                  bottom: 80,
                  left: 0,
                  right: 0,
                  child: Column(
                    children: [
                      if (_isProcessing)
                        const CircularProgressIndicator(
                          color: Colors.white,
                        )
                      else
                        const Icon(
                          Icons.qr_code_scanner,
                          color: Colors.white,
                          size: 36,
                        ),
                      const SizedBox(height: 16),
                      Text(
                        _isProcessing
                            ? 'Processing...'
                            : 'Point camera at the QR code',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
    );
  }

  Widget _buildResultScreen() {
    return Container(
      color: Colors.white,
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 120,
                height: 120,
                decoration: BoxDecoration(
                  color: _isSuccess
                      ? Colors.green.shade50
                      : Colors.red.shade50,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  _isSuccess ? Icons.check_circle : Icons.cancel,
                  size: 70,
                  color: _isSuccess ? Colors.green : Colors.red,
                ),
              ),
              const SizedBox(height: 24),
              Text(
                _isSuccess ? 'Success!' : 'Failed!',
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                  color: _isSuccess ? Colors.green : Colors.red,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                _resultMessage,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 16,
                  color: Colors.grey.shade600,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 40),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () {
                        setState(() {
                          _scanComplete = false;
                          _isProcessing = false;
                          _resultMessage = '';
                        });
                      },
                      style: OutlinedButton.styleFrom(
                        padding:
                            const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: const Text('Scan Again'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () => Navigator.pop(context),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.blue.shade600,
                        padding:
                            const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: const Text(
                        'Done',
                        style: TextStyle(color: Colors.white),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _corner(bool isTop, bool isLeft) {
    return Container(
      width: 30,
      height: 30,
      decoration: BoxDecoration(
        border: Border(
          top: isTop
              ? BorderSide(color: Colors.blue.shade400, width: 4)
              : BorderSide.none,
          bottom: !isTop
              ? BorderSide(color: Colors.blue.shade400, width: 4)
              : BorderSide.none,
          left: isLeft
              ? BorderSide(color: Colors.blue.shade400, width: 4)
              : BorderSide.none,
          right: !isLeft
              ? BorderSide(color: Colors.blue.shade400, width: 4)
              : BorderSide.none,
        ),
      ),
    );
  }
}