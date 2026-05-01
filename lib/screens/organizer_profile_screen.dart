import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../services/auth_service.dart';
import 'login_screen.dart';
import 'change_password_screen.dart';

class OrganizerProfileScreen extends StatefulWidget {
  const OrganizerProfileScreen({super.key});

  @override
  State<OrganizerProfileScreen> createState() =>
      _OrganizerProfileScreenState();
}

class _OrganizerProfileScreenState
    extends State<OrganizerProfileScreen> {
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _orgNameController = TextEditingController();
  final _orgTypeController = TextEditingController();
  final _addressController = TextEditingController();
  final _descriptionController = TextEditingController();
  bool _isEditing = false;
  bool _isLoading = false;

  final List<String> _orgTypes = [
    'NGO',
    'University Club',
    'Government Organization',
    'Social Enterprise',
    'Religious Organization',
    'Community Group',
    'Other',
  ];
  String _selectedOrgType = 'NGO';

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    final uid = FirebaseAuth.instance.currentUser!.uid;
    final doc = await FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .get();

    if (doc.exists) {
      final data = doc.data() as Map<String, dynamic>;
      setState(() {
        _nameController.text = data['name'] ?? '';
        _phoneController.text = data['phone'] ?? '';
        _orgNameController.text = data['orgName'] ?? '';
        _addressController.text = data['address'] ?? '';
        _descriptionController.text = data['description'] ?? '';
        _selectedOrgType = data['orgType'] ?? 'NGO';
        _orgTypeController.text = data['orgType'] ?? 'NGO';
      });
    }
  }

  Future<void> _saveProfile() async {
    setState(() => _isLoading = true);
    final uid = FirebaseAuth.instance.currentUser!.uid;

    await FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .update({
      'name': _nameController.text.trim(),
      'phone': _phoneController.text.trim(),
      'orgName': _orgNameController.text.trim(),
      'orgType': _selectedOrgType,
      'address': _addressController.text.trim(),
      'description': _descriptionController.text.trim(),
    });

    setState(() {
      _isLoading = false;
      _isEditing = false;
    });

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('✅ Profile updated successfully!'),
        backgroundColor: Colors.green,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser!.uid;
    final authService = AuthService();

    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      appBar: AppBar(
        backgroundColor: Colors.blue.shade600,
        elevation: 0,
        automaticallyImplyLeading: false,
        title: const Text(
          'Organization Profile',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () {
              if (_isEditing) {
                _saveProfile();
              } else {
                setState(() => _isEditing = true);
              }
            },
            child: Text(
              _isEditing ? 'Save' : 'Edit',
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 16,
              ),
            ),
          ),
        ],
      ),
      body: StreamBuilder<DocumentSnapshot>(
        stream: FirebaseFirestore.instance
            .collection('users')
            .doc(uid)
            .snapshots(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) {
            return const Center(
                child: CircularProgressIndicator());
          }

          final data =
              snapshot.data!.data() as Map<String, dynamic>;
          final name = data['name'] ?? 'Organizer';
          final email = data['email'] ?? '';
          final orgName = data['orgName'] ?? '';

          return SingleChildScrollView(
            child: Column(
              children: [
                // Profile Header
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        Colors.blue.shade700,
                        Colors.blue.shade500,
                      ],
                    ),
                  ),
                  child: Column(
                    children: [
                      // Avatar
                      Container(
                        width: 90,
                        height: 90,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          shape: BoxShape.circle,
                          border: Border.all(
                              color: Colors.white, width: 3),
                        ),
                        child: Center(
                          child: Icon(
                            Icons.business,
                            size: 44,
                            color: Colors.blue.shade600,
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        orgName.isNotEmpty ? orgName : name,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        email,
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 14,
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Stats
                      StreamBuilder<QuerySnapshot>(
                        stream: FirebaseFirestore.instance
                            .collection('events')
                            .where('organizerId', isEqualTo: uid)
                            .snapshots(),
                        builder: (context, eventSnapshot) {
                          final totalEvents =
                              eventSnapshot.data?.docs.length ?? 0;
                          int totalVolunteers = 0;
                          if (eventSnapshot.hasData) {
                            for (var doc
                                in eventSnapshot.data!.docs) {
                              final d = doc.data()
                                  as Map<String, dynamic>;
                              final registered =
                                  d['registeredVolunteers']
                                          as List? ??
                                      [];
                              totalVolunteers +=
                                  registered.length;
                            }
                          }

                          return Row(
                            mainAxisAlignment:
                                MainAxisAlignment.spaceEvenly,
                            children: [
                              _profileStat(
                                  totalEvents.toString(), 'Events'),
                              Container(
                                  width: 1,
                                  height: 30,
                                  color: Colors.white
                                      .withOpacity(0.3)),
                              _profileStat(
                                  totalVolunteers.toString(),
                                  'Volunteers'),
                              Container(
                                  width: 1,
                                  height: 30,
                                  color: Colors.white
                                      .withOpacity(0.3)),
                              _profileStat('0', 'Completed'),
                            ],
                          );
                        },
                      ),
                    ],
                  ),
                ),

                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Organization Info
                      _sectionTitle('Organization Information'),
                      const SizedBox(height: 12),

                      // Org Name
                      _buildField(
                        label: 'Organization Name',
                        controller: _orgNameController,
                        icon: Icons.business_outlined,
                        enabled: _isEditing,
                        hintText: 'Enter organization name',
                      ),
                      const SizedBox(height: 12),

                      // Org Type
                      if (_isEditing)
                        Column(
                          crossAxisAlignment:
                              CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Organization Type',
                              style: TextStyle(
                                fontSize: 14,
                                color: Colors.grey,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 12),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius:
                                    BorderRadius.circular(12),
                                border: Border.all(
                                    color: Colors.grey.shade300),
                              ),
                              child: DropdownButtonHideUnderline(
                                child: DropdownButton<String>(
                                  value: _selectedOrgType,
                                  isExpanded: true,
                                  icon: const Icon(
                                      Icons.keyboard_arrow_down),
                                  items: _orgTypes.map((type) {
                                    return DropdownMenuItem(
                                      value: type,
                                      child: Text(type),
                                    );
                                  }).toList(),
                                  onChanged: (val) {
                                    setState(() =>
                                        _selectedOrgType = val!);
                                  },
                                ),
                              ),
                            ),
                            const SizedBox(height: 12),
                          ],
                        )
                      else
                        _buildField(
                          label: 'Organization Type',
                          controller: TextEditingController(
                              text: data['orgType'] ?? 'NGO'),
                          icon: Icons.category_outlined,
                          enabled: false,
                        ),

                      const SizedBox(height: 12),

                      // Description
                      _buildField(
                        label: 'Description',
                        controller: _descriptionController,
                        icon: Icons.description_outlined,
                        enabled: _isEditing,
                        maxLines: 3,
                        hintText:
                            'Tell us about your organization...',
                      ),

                      const SizedBox(height: 24),

                      // Contact Info
                      _sectionTitle('Contact Information'),
                      const SizedBox(height: 12),

                      // Contact Name
                      _buildField(
                        label: 'Contact Person',
                        controller: _nameController,
                        icon: Icons.person_outlined,
                        enabled: _isEditing,
                      ),
                      const SizedBox(height: 12),

                      // Phone
                      _buildField(
                        label: 'Phone Number',
                        controller: _phoneController,
                        icon: Icons.phone_outlined,
                        enabled: _isEditing,
                        keyboardType: TextInputType.phone,
                      ),
                      const SizedBox(height: 12),

                      // Address
                      _buildField(
                        label: 'Address',
                        controller: _addressController,
                        icon: Icons.location_on_outlined,
                        enabled: _isEditing,
                        maxLines: 2,
                        hintText: 'Enter organization address',
                      ),

                      const SizedBox(height: 24),

                      // Account Settings
                      _sectionTitle('Account Settings'),
                      const SizedBox(height: 12),

                      // Change Password
                      _settingsTile(
                        icon: Icons.lock_outlined,
                        title: 'Change Password',
                        subtitle: 'Update your password',
                        color: Colors.blue,
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) =>
                                  const ChangePasswordScreen(),
                            ),
                          );
                        },
                      ),
                      const SizedBox(height: 10),

                      // Logout
                      _settingsTile(
                        icon: Icons.logout,
                        title: 'Logout',
                        subtitle: 'Sign out of your account',
                        color: Colors.red,
                        onTap: () {
                          showDialog(
                            context: context,
                            builder: (context) => AlertDialog(
                              title: const Text('Logout'),
                              content: const Text(
                                  'Are you sure you want to logout?'),
                              actions: [
                                TextButton(
                                  onPressed: () =>
                                      Navigator.pop(context),
                                  child: const Text('Cancel'),
                                ),
                                ElevatedButton(
                                  onPressed: () async {
                                    Navigator.pop(context);
                                    await authService.logout();
                                    Navigator.pushReplacement(
                                      context,
                                      MaterialPageRoute(
                                        builder: (context) =>
                                            const LoginScreen(),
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
                                    'Logout',
                                    style: TextStyle(
                                        color: Colors.white),
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),

                      const SizedBox(height: 30),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _profileStat(String value, String label) {
    return Column(
      children: [
        Text(
          value,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 22,
            fontWeight: FontWeight.bold,
          ),
        ),
        Text(
          label,
          style: const TextStyle(
            color: Colors.white70,
            fontSize: 12,
          ),
        ),
      ],
    );
  }

  Widget _sectionTitle(String title) {
    return Text(
      title,
      style: const TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.bold,
      ),
    );
  }

  Widget _buildField({
    required String label,
    required TextEditingController controller,
    required IconData icon,
    required bool enabled,
    TextInputType keyboardType = TextInputType.text,
    int maxLines = 1,
    String? hintText,
  }) {
    return TextField(
      controller: controller,
      enabled: enabled,
      keyboardType: keyboardType,
      maxLines: maxLines,
      decoration: InputDecoration(
        labelText: label,
        hintText: hintText,
        prefixIcon: Icon(icon),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.grey.shade300),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.grey.shade300),
        ),
        disabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.grey.shade200),
        ),
        filled: true,
        fillColor: enabled ? Colors.white : Colors.grey.shade50,
      ),
    );
  }

  Widget _settingsTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required Color color,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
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
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: color.withOpacity(0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: color, size: 22),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 15,
                    ),
                  ),
                  Text(
                    subtitle,
                    style: TextStyle(
                      color: Colors.grey.shade500,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
            Icon(Icons.arrow_forward_ios,
                size: 14, color: Colors.grey.shade400),
          ],
        ),
      ),
    );
  }
}