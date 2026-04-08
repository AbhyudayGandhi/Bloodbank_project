import 'package:flutter/material.dart';
import '../services/api_service.dart';

const List<String> kBloodGroups = [
  'A+', 'A-', 'B+', 'B-', 'AB+', 'AB-', 'O+', 'O-'
];

// ── Netflix palette ──────────────────────────────────────────────
const _kBg        = Color(0xFF0A0A0A);
const _kCard      = Color(0xFF1A1A1A);
const _kRed       = Color(0xFFE50914);
const _kRedLight  = Color(0xFFFF3B30);
const _kRedDark   = Color(0xFF8B0000);
const _kRedMuted  = Color(0xFF3D0000);
const _kGrey      = Color(0xFF808080);
const _kGreyLight = Color(0xFFB3B3B3);

class RequestScreen extends StatefulWidget {
  const RequestScreen({super.key});

  @override
  State<RequestScreen> createState() => _RequestScreenState();
}

class _RequestScreenState extends State<RequestScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  List<dynamic> _allRequests    = [];
  List<dynamic> _pendingRequests = [];
  bool _isLoading = true;
  String? _error;
  Set<int> _approvingIds = {};

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _loadRequests();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadRequests() async {
    setState(() { _isLoading = true; _error = null; });
    try {
      final all     = await ApiService.getRequests();
      final pending = await ApiService.getPendingRequests();

      // Sort All: APPROVED first (newest id), then COMPLETED, then PENDING
      all.sort((a, b) {
        const order = {'APPROVED': 0, 'COMPLETED': 1, 'PENDING': 2};
        final oa = order[a['status']] ?? 3;
        final ob = order[b['status']] ?? 3;
        if (oa != ob) return oa.compareTo(ob);
        return (b['request_id'] as int).compareTo(a['request_id'] as int);
      });

      setState(() {
        _allRequests     = all;
        _pendingRequests = pending;
        _isLoading = false;
      });
    } catch (e) {
      setState(() { _error = e.toString(); _isLoading = false; });
    }
  }

  Future<void> _approveRequest(int requestId) async {
    setState(() => _approvingIds.add(requestId));
    try {
      await ApiService.approveRequest(requestId);
      _showSnack("Request #$requestId approved!", isError: false);
      _loadRequests();
    } catch (e) {
      _showSnack("Error: $e", isError: true);
    } finally {
      setState(() => _approvingIds.remove(requestId));
    }
  }

  void _showCreateRequestSheet() {
    final recipCtrl  = TextEditingController();
    final unitsCtrl  = TextEditingController();
    String selBlood  = 'A+';
    final formKey    = GlobalKey<FormState>();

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
                Container(width: 40, height: 4,
                  margin: const EdgeInsets.only(bottom: 20),
                  decoration: BoxDecoration(
                    color: _kGrey.withOpacity(0.4),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                Row(children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: _kRedMuted, borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(Icons.assignment_add, color: _kRedLight, size: 20),
                  ),
                  const SizedBox(width: 12),
                  const Text("New Blood Request",
                      style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700,
                          color: Colors.white, letterSpacing: 0.3)),
                ]),
                const SizedBox(height: 24),
                TextFormField(
                  controller: recipCtrl,
                  style: const TextStyle(color: Colors.white, fontSize: 14),
                  keyboardType: TextInputType.number,
                  decoration: _inputDec("Recipient ID", Icons.person_outline),
                  validator: (v) =>
                      (v == null || v.isEmpty) ? "Recipient ID required" : null,
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  value: selBlood,
                  dropdownColor: _kCard,
                  decoration: _inputDec("Blood Type", Icons.bloodtype_outlined),
                  items: kBloodGroups.map((g) => DropdownMenuItem(
                    value: g,
                    child: Text(g, style: const TextStyle(color: Colors.white)),
                  )).toList(),
                  onChanged: (v) => ss(() => selBlood = v!),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: unitsCtrl,
                  style: const TextStyle(color: Colors.white, fontSize: 14),
                  keyboardType: TextInputType.number,
                  decoration: _inputDec("Units Required", Icons.inventory_2_outlined),
                  validator: (v) =>
                      (v == null || v.isEmpty) ? "Units required" : null,
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity, height: 52,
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
                        await ApiService.createRequest({
                          'recipient_id': int.parse(recipCtrl.text.trim()),
                          'blood_group': selBlood,
                          'units': int.parse(unitsCtrl.text.trim()),
                        });
                        Navigator.pop(ctx);
                        _loadRequests();
                        _showSnack("Request submitted!", isError: false);
                      } catch (e) {
                        _showSnack("Error: $e", isError: true);
                      }
                    },
                    child: const Text("Submit Request",
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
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
      borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none,
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: const BorderSide(color: _kRed, width: 1.5),
    ),
    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
  );

  // ── Status helpers ────────────────────────────────────────────
  Color _statusColor(String status) {
    switch (status.toUpperCase()) {
      case 'APPROVED':  return const Color(0xFFFF9500); // Amber — approved
      case 'COMPLETED': return const Color(0xFF636366); // Grey — done
      default:          return _kRedLight;               // Red — pending
    }
  }

  IconData _statusIcon(String status) {
    switch (status.toUpperCase()) {
      case 'APPROVED':  return Icons.check_circle_rounded;
      case 'COMPLETED': return Icons.done_all_rounded;
      default:          return Icons.hourglass_top_rounded;
    }
  }

  // ── Urgency / stock status ─────────────────────────────────────
  Color _urgencyColor(String? level) {
    switch ((level ?? '').toUpperCase()) {
      case 'HIGH':   return const Color(0xFFFF3B30);
      case 'LOW':    return const Color(0xFFFF9500);
      default:       return const Color(0xFF30D158);
    }
  }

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
                  const Text("Requests",
                      style: TextStyle(
                        color: Colors.white, fontWeight: FontWeight.w800,
                        fontSize: 26, letterSpacing: -0.5,
                      )),
                  const SizedBox(width: 8),
                  if (!_isLoading)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(
                        color: _kRedMuted, borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text("${_allRequests.length}",
                          style: const TextStyle(
                            color: _kRedLight, fontSize: 12, fontWeight: FontWeight.w700,
                          )),
                    ),
                ],
              ),
              background: Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter, end: Alignment.bottomCenter,
                    colors: [Color(0xFF1A0000), _kBg],
                  ),
                ),
              ),
            ),
            actions: [
              IconButton(
                icon: const Icon(Icons.refresh_rounded, color: _kGreyLight),
                onPressed: _loadRequests,
              ),
            ],
            bottom: PreferredSize(
              preferredSize: const Size.fromHeight(46),
              child: Container(
                color: _kBg,
                child: TabBar(
                  controller: _tabController,
                  indicatorColor: _kRed,
                  indicatorWeight: 2,
                  labelColor: Colors.white,
                  unselectedLabelColor: _kGrey,
                  labelStyle: const TextStyle(
                      fontWeight: FontWeight.w700, fontSize: 13),
                  tabs: [
                    Tab(text: "All  ${_allRequests.length}"),
                    Tab(
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Text("Pending"),
                          if (_pendingRequests.isNotEmpty) ...[
                            const SizedBox(width: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 7, vertical: 2),
                              decoration: BoxDecoration(
                                color: _kRed,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text("${_pendingRequests.length}",
                                  style: const TextStyle(
                                    color: Colors.white, fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                  )),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
        body: _isLoading
            ? const Center(child: CircularProgressIndicator(color: _kRed))
            : _error != null
                ? _buildError()
                : TabBarView(
                    controller: _tabController,
                    children: [
                      // ── All tab ──
                      RefreshIndicator(
                        color: _kRed, backgroundColor: _kCard,
                        onRefresh: _loadRequests,
                        child: _allRequests.isEmpty
                            ? _buildEmpty("No requests yet",
                                Icons.assignment_outlined)
                            : ListView.builder(
                                padding: const EdgeInsets.fromLTRB(
                                    14, 8, 14, 100),
                                itemCount: _allRequests.length,
                                itemBuilder: (_, i) => _buildCard(
                                    _allRequests[i] as Map<String, dynamic>),
                              ),
                      ),
                      // ── Pending tab ──
                      RefreshIndicator(
                        color: _kRed, backgroundColor: _kCard,
                        onRefresh: _loadRequests,
                        child: _pendingRequests.isEmpty
                            ? _buildEmpty("No pending requests",
                                Icons.check_circle_outline_rounded)
                            : ListView.builder(
                                padding: const EdgeInsets.fromLTRB(
                                    14, 8, 14, 100),
                                itemCount: _pendingRequests.length,
                                itemBuilder: (_, i) => _buildCard(
                                    _pendingRequests[i] as Map<String, dynamic>,
                                    showApprove: true),
                              ),
                      ),
                    ],
                  ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: _kRed,
        foregroundColor: Colors.white,
        elevation: 4,
        onPressed: _showCreateRequestSheet,
        icon: const Icon(Icons.add_rounded),
        label: const Text("New Request",
            style: TextStyle(fontWeight: FontWeight.w600, letterSpacing: 0.3)),
      ),
    );
  }

  Widget _buildCard(Map<String, dynamic> req, {bool showApprove = false}) {
    final id          = req['request_id'] as int;
    final blood       = req['blood_group'] ?? '-';
    final units       = req['units_required']?.toString() ?? '-';
    final status      = req['status'] ?? 'PENDING';
    final date        = req['request_date'] ?? '-';
    final recipientId = req['recipient_id']?.toString() ?? '-';
    final sColor      = _statusColor(status);
    final sIcon       = _statusIcon(status);
    final isApproving = _approvingIds.contains(id);
    final isPending   = status.toUpperCase() == 'PENDING';

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: _kCard,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isPending
              ? _kRed.withOpacity(0.25)
              : sColor.withOpacity(0.15),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Header row ──────────────────────────────────────
            Row(
              children: [
                // Blood drop badge
                Container(
                  width: 46, height: 46,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [_kRedDark, _kRedMuted],
                      begin: Alignment.topLeft, end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(13),
                  ),
                  alignment: Alignment.center,
                  child: Text(blood,
                      style: const TextStyle(
                        color: Colors.white, fontWeight: FontWeight.w800,
                        fontSize: 12, letterSpacing: 0.5,
                      )),
                ),
                const SizedBox(width: 12),
                // ID + recipient
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text("Request  #$id",
                          style: const TextStyle(
                            color: Colors.white, fontWeight: FontWeight.w700,
                            fontSize: 15,
                          )),
                      const SizedBox(height: 2),
                      Text("Recipient · $recipientId",
                          style: const TextStyle(
                              color: _kGrey, fontSize: 12)),
                    ],
                  ),
                ),
                // Status pill
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 9, vertical: 4),
                  decoration: BoxDecoration(
                    color: sColor.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: sColor.withOpacity(0.35)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(sIcon, size: 12, color: sColor),
                      const SizedBox(width: 4),
                      Text(status,
                          style: TextStyle(
                            color: sColor, fontSize: 11,
                            fontWeight: FontWeight.w700,
                          )),
                    ],
                  ),
                ),
              ],
            ),

            const SizedBox(height: 10),
            // ── Info chips ──────────────────────────────────────
            Row(
              children: [
                _chip(Icons.water_drop_outlined, "$units units"),
                const SizedBox(width: 8),
                _chip(Icons.calendar_today_outlined, date),
              ],
            ),

            // ── Approve button (pending tab only) ──────────────
            if (showApprove && isPending) ...[
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity, height: 44,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _kRed,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                  ),
                  onPressed: isApproving ? null : () => _approveRequest(id),
                  child: isApproving
                      ? const SizedBox(
                          width: 18, height: 18,
                          child: CircularProgressIndicator(
                            color: Colors.white, strokeWidth: 2,
                          ),
                        )
                      : const Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.check_rounded, size: 18),
                            SizedBox(width: 6),
                            Text("Approve Request",
                                style: TextStyle(
                                  fontSize: 14, fontWeight: FontWeight.w700,
                                  letterSpacing: 0.3,
                                )),
                          ],
                        ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _chip(IconData icon, String text) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
    decoration: BoxDecoration(
      color: const Color(0xFF242424),
      borderRadius: BorderRadius.circular(8),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 12, color: _kGrey),
        const SizedBox(width: 5),
        Text(text, style: const TextStyle(color: _kGreyLight, fontSize: 12)),
      ],
    ),
  );

  Widget _buildError() => Center(
    child: Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const Icon(Icons.cloud_off_rounded, color: _kRedDark, size: 52),
        const SizedBox(height: 12),
        const Text("Couldn't load requests",
            style: TextStyle(color: Colors.white, fontSize: 16)),
        const SizedBox(height: 8),
        TextButton(
          onPressed: _loadRequests,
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
