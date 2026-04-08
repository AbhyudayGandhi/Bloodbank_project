import 'package:flutter/material.dart';
import '../services/api_service.dart';

const List<String> kBloodGroups = [
  'A+', 'A-', 'B+', 'B-', 'AB+', 'AB-', 'O+', 'O-'
];

// ── Netflix palette ──────────────────────────────────────────────
const _kBg        = Color(0xFF0A0A0A);
const _kSurface   = Color(0xFF141414);
const _kCard      = Color(0xFF1A1A1A);
const _kRed       = Color(0xFFE50914);
const _kRedLight  = Color(0xFFFF3B30);
const _kRedDark   = Color(0xFF8B0000);
const _kRedMuted  = Color(0xFF3D0000);
const _kGrey      = Color(0xFF808080);
const _kGreyLight = Color(0xFFB3B3B3);

enum DonorSort { newest, name, bloodGroup, eligible }

class DonorsScreen extends StatefulWidget {
  const DonorsScreen({super.key});

  @override
  State<DonorsScreen> createState() => _DonorsScreenState();
}

class _DonorsScreenState extends State<DonorsScreen> {
  List<dynamic> _donors = [];
  bool _isLoading = true;
  String? _error;
  DonorSort _sort = DonorSort.newest;

  @override
  void initState() {
    super.initState();
    _loadDonors();
  }

  Future<void> _loadDonors() async {
    setState(() { _isLoading = true; _error = null; });
    try {
      final data = await ApiService.getDonors();
      setState(() {
        _donors = data;
        _isLoading = false;
        _applySorting();
      });
    } catch (e) {
      setState(() { _error = e.toString(); _isLoading = false; });
    }
  }

  void _applySorting() {
    switch (_sort) {
      case DonorSort.newest:
        // Highest donor_id first (most recently inserted)
        _donors.sort((a, b) =>
            (b['donor_id'] as int).compareTo(a['donor_id'] as int));
        break;
      case DonorSort.name:
        _donors.sort((a, b) =>
            (a['name'] ?? '').compareTo(b['name'] ?? ''));
        break;
      case DonorSort.bloodGroup:
        _donors.sort((a, b) =>
            kBloodGroups.indexOf(a['blood_group'] ?? 'A+')
                .compareTo(kBloodGroups.indexOf(b['blood_group'] ?? 'A+')));
        break;
      case DonorSort.eligible:
        _donors.sort((a, b) {
          final ae = a['eligibility_status'] == 1 || a['eligibility_status'] == true ? 0 : 1;
          final be = b['eligibility_status'] == 1 || b['eligibility_status'] == true ? 0 : 1;
          return ae.compareTo(be);
        });
        break;
    }
  }

  void _showAddDonorSheet() {
    final nameCtrl = TextEditingController();
    final ageCtrl  = TextEditingController();
    final phoneCtrl = TextEditingController();
    final locCtrl  = TextEditingController();
    String selBlood = 'A+';
    final formKey = GlobalKey<FormState>();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: _kCard,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(
          left: 20, right: 20, top: 8,
          bottom: MediaQuery.of(ctx).viewInsets.bottom + 28,
        ),
        child: StatefulBuilder(
          builder: (ctx, ss) => Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Handle
                Container(width: 40, height: 4,
                  margin: const EdgeInsets.only(bottom: 20),
                  decoration: BoxDecoration(
                    color: _kGrey.withOpacity(0.4),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                // Header
                Row(children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: _kRedMuted, borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(Icons.person_add, color: _kRedLight, size: 20),
                  ),
                  const SizedBox(width: 12),
                  const Text("Add Donor",
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700,
                        color: Colors.white, letterSpacing: 0.3)),
                ]),
                const SizedBox(height: 24),
                _field(nameCtrl, "Full Name", Icons.person_outline),
                const SizedBox(height: 12),
                Row(children: [
                  Expanded(child: _field(ageCtrl, "Age", Icons.cake_outlined, isNumber: true)),
                  const SizedBox(width: 12),
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      value: selBlood,
                      dropdownColor: _kCard,
                      decoration: _inputDec("Blood Type", Icons.bloodtype_outlined),
                      items: kBloodGroups.map((g) => DropdownMenuItem(
                        value: g,
                        child: Text(g, style: const TextStyle(color: Colors.white)),
                      )).toList(),
                      onChanged: (v) => ss(() => selBlood = v!),
                    ),
                  ),
                ]),
                const SizedBox(height: 12),
                _field(phoneCtrl, "Phone", Icons.phone_outlined, isPhone: true),
                const SizedBox(height: 12),
                _field(locCtrl, "Location", Icons.location_on_outlined),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _kRed,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14)),
                    ),
                    onPressed: () async {
                      if (!formKey.currentState!.validate()) return;
                      try {
                        await ApiService.addDonor({
                          'name': nameCtrl.text.trim(),
                          'age': int.parse(ageCtrl.text.trim()),
                          'blood_group': selBlood,
                          'phone': phoneCtrl.text.trim(),
                          'location': locCtrl.text.trim(),
                        });
                        Navigator.pop(ctx);
                        // Reset sort to newest so new entry appears on top
                        setState(() => _sort = DonorSort.newest);
                        _loadDonors();
                        _showSnack("Donor added successfully", isError: false);
                      } catch (e) {
                        _showSnack("Error: $e", isError: true);
                      }
                    },
                    child: const Text("Save Donor",
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600,
                            letterSpacing: 0.5)),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showSnack(String msg, {required bool isError}) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg),
      backgroundColor: isError ? _kRedDark : const Color(0xFF1D6A39),
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
    ));
  }

  InputDecoration _inputDec(String label, IconData icon) => InputDecoration(
    labelText: label,
    labelStyle: const TextStyle(color: _kGrey, fontSize: 13),
    prefixIcon: Icon(icon, color: _kRedLight, size: 20),
    filled: true,
    fillColor: const Color(0xFF242424),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide.none,
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: const BorderSide(color: _kRed, width: 1.5),
    ),
    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
  );

  Widget _field(TextEditingController c, String label, IconData icon,
      {bool isNumber = false, bool isPhone = false}) =>
      TextFormField(
        controller: c,
        style: const TextStyle(color: Colors.white, fontSize: 14),
        keyboardType: isNumber
            ? TextInputType.number
            : isPhone ? TextInputType.phone : TextInputType.text,
        decoration: _inputDec(label, icon),
        validator: (v) => (v == null || v.isEmpty) ? "$label is required" : null,
      );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _kBg,
      body: NestedScrollView(
        headerSliverBuilder: (ctx, _) => [
          SliverAppBar(
            backgroundColor: _kBg,
            pinned: true,
            expandedHeight: 120,
            flexibleSpace: FlexibleSpaceBar(
              titlePadding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
              title: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  const Text("Donors",
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                        fontSize: 26,
                        letterSpacing: -0.5,
                      )),
                  const SizedBox(width: 8),
                  if (!_isLoading)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(
                        color: _kRedMuted,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text("${_donors.length}",
                          style: const TextStyle(
                            color: _kRedLight, fontSize: 12,
                            fontWeight: FontWeight.w700,
                          )),
                    ),
                ],
              ),
              background: Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Color(0xFF1A0000), _kBg],
                  ),
                ),
              ),
            ),
            actions: [
              IconButton(
                icon: const Icon(Icons.refresh_rounded, color: _kGreyLight),
                onPressed: _loadDonors,
              ),
            ],
          ),
        ],
        body: Column(
          children: [
            // Sort chips
            _buildSortBar(),
            // List
            Expanded(
              child: _isLoading
                  ? const Center(child: CircularProgressIndicator(color: _kRed))
                  : _error != null
                      ? _buildError()
                      : _donors.isEmpty
                          ? _buildEmpty("No donors found", Icons.people_outline)
                          : RefreshIndicator(
                              color: _kRed,
                              backgroundColor: _kCard,
                              onRefresh: _loadDonors,
                              child: ListView.builder(
                                padding: const EdgeInsets.fromLTRB(14, 4, 14, 100),
                                itemCount: _donors.length,
                                itemBuilder: (_, i) =>
                                    _buildDonorCard(_donors[i] as Map<String, dynamic>),
                              ),
                            ),
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: _kRed,
        foregroundColor: Colors.white,
        elevation: 4,
        onPressed: _showAddDonorSheet,
        icon: const Icon(Icons.add_rounded),
        label: const Text("Add Donor",
            style: TextStyle(fontWeight: FontWeight.w600, letterSpacing: 0.3)),
      ),
    );
  }

  Widget _buildSortBar() {
    final options = [
      (DonorSort.newest, "Newest"),
      (DonorSort.name, "Name"),
      (DonorSort.bloodGroup, "Blood Type"),
      (DonorSort.eligible, "Eligible"),
    ];
    return Container(
      color: _kBg,
      padding: const EdgeInsets.fromLTRB(14, 8, 14, 8),
      child: Row(
        children: [
          const Icon(Icons.sort_rounded, color: _kGrey, size: 16),
          const SizedBox(width: 8),
          Expanded(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: options.map((o) {
                  final active = _sort == o.$1;
                  return GestureDetector(
                    onTap: () => setState(() {
                      _sort = o.$1;
                      _applySorting();
                    }),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      margin: const EdgeInsets.only(right: 8),
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                      decoration: BoxDecoration(
                        color: active ? _kRed : const Color(0xFF242424),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: active ? _kRed : Colors.transparent,
                        ),
                      ),
                      child: Text(o.$2,
                          style: TextStyle(
                            color: active ? Colors.white : _kGrey,
                            fontSize: 12,
                            fontWeight: active ? FontWeight.w700 : FontWeight.w400,
                          )),
                    ),
                  );
                }).toList(),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDonorCard(Map<String, dynamic> d) {
    final name    = d['name'] ?? 'Unknown';
    final age     = d['age']?.toString() ?? '-';
    final blood   = d['blood_group'] ?? '-';
    final phone   = d['phone'] ?? '-';
    final lastDate = d['last_donation_date'];
    final location = d['location'] ?? '-';
    final eligible = d['eligibility_status'] == 1 || d['eligibility_status'] == true;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: _kCard,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: eligible ? _kRed.withOpacity(0.25) : const Color(0xFF2A2A2A),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Blood badge
            Container(
              width: 52, height: 52,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [_kRedDark, Color(0xFF3D0000)],
                  begin: Alignment.topLeft, end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(14),
              ),
              alignment: Alignment.center,
              child: Text(blood,
                  style: const TextStyle(
                    color: Colors.white, fontWeight: FontWeight.w800,
                    fontSize: 13, letterSpacing: 0.5,
                  )),
            ),
            const SizedBox(width: 14),
            // Info
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(name,
                            style: const TextStyle(
                              color: Colors.white, fontWeight: FontWeight.w700,
                              fontSize: 15,
                            )),
                      ),
                      _statusPill(eligible ? "Eligible" : "Ineligible", eligible),
                    ],
                  ),
                  const SizedBox(height: 6),
                  _metaRow(Icons.cake_outlined, "$age yrs  ·  $location"),
                  const SizedBox(height: 3),
                  _metaRow(Icons.phone_outlined, phone),
                  const SizedBox(height: 3),
                  _metaRow(
                    Icons.water_drop_outlined,
                    lastDate != null ? "Last donated: $lastDate" : "No donation yet",
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _statusPill(String label, bool eligible) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
    decoration: BoxDecoration(
      color: eligible ? _kRed.withOpacity(0.18) : const Color(0xFF2A2A2A),
      borderRadius: BorderRadius.circular(6),
      border: Border.all(
        color: eligible ? _kRed.withOpacity(0.5) : Colors.transparent,
      ),
    ),
    child: Text(label,
        style: TextStyle(
          color: eligible ? _kRedLight : _kGrey,
          fontSize: 11, fontWeight: FontWeight.w600,
        )),
  );

  Widget _metaRow(IconData icon, String text) => Row(
    children: [
      Icon(icon, size: 13, color: _kGrey),
      const SizedBox(width: 5),
      Expanded(
        child: Text(text,
            style: const TextStyle(color: _kGreyLight, fontSize: 12),
            overflow: TextOverflow.ellipsis),
      ),
    ],
  );

  Widget _buildError() => Center(
    child: Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const Icon(Icons.cloud_off_rounded, color: _kRedDark, size: 52),
        const SizedBox(height: 12),
        const Text("Couldn't load donors",
            style: TextStyle(color: Colors.white, fontSize: 16)),
        const SizedBox(height: 8),
        TextButton(
          onPressed: _loadDonors,
          child: const Text("Try Again",
              style: TextStyle(color: _kRedLight, fontWeight: FontWeight.w600)),
        ),
      ],
    ),
  );

  Widget _buildEmpty(String msg, IconData icon) => Center(
    child: Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(icon, color: _kGrey, size: 52),
        const SizedBox(height: 12),
        Text(msg, style: const TextStyle(color: _kGrey, fontSize: 15)),
      ],
    ),
  );
}
