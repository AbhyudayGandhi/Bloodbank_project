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

class InventoryScreen extends StatefulWidget {
  const InventoryScreen({super.key});

  @override
  _InventoryScreenState createState() => _InventoryScreenState();
}

class _InventoryScreenState extends State<InventoryScreen> {
  List<dynamic> _inventory = [];
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadInventory();
  }

  Future<void> _loadInventory() async {
    setState(() { _isLoading = true; _error = null; });
    try {
      final data = await ApiService.getInventory();
      // Sort: newest blood_id first (most recently added)
      data.sort((a, b) =>
          (b['blood_id'] as int).compareTo(a['blood_id'] as int));
      setState(() { _inventory = data; _isLoading = false; });
    } catch (e) {
      setState(() { _error = e.toString(); _isLoading = false; });
    }
  }

  // Merge entries with same blood_group + expiry_date client-side for display
  List<Map<String, dynamic>> get _mergedInventory {
    final Map<String, Map<String, dynamic>> merged = {};
    for (final item in _inventory) {
      final key = '${item['blood_group']}_${item['expiry_date']}';
      if (merged.containsKey(key)) {
        merged[key]!['units_available'] =
            (merged[key]!['units_available'] as int) +
                (item['units_available'] as int);
        // Keep the latest blood_id for ordering
        if ((item['blood_id'] as int) > (merged[key]!['blood_id'] as int)) {
          merged[key]!['blood_id'] = item['blood_id'];
        }
      } else {
        merged[key] = Map<String, dynamic>.from(item);
      }
    }
    final result = merged.values.toList();
    result.sort((a, b) =>
        (b['blood_id'] as int).compareTo(a['blood_id'] as int));
    return result;
  }

  Color _urgencyColor(int units) {
    if (units <= 2) return const Color(0xFFFF3B30);
    if (units <= 5) return const Color(0xFFFF9500);
    return const Color(0xFF30D158);
  }

  String _urgencyLabel(int units) {
    if (units <= 2) return "Critical";
    if (units <= 5) return "Low";
    return "Adequate";
  }

  IconData _urgencyIcon(int units) {
    if (units <= 2) return Icons.warning_amber_rounded;
    if (units <= 5) return Icons.info_outline_rounded;
    return Icons.check_circle_outline_rounded;
  }

  void _showAddInventorySheet() {
    final unitsCtrl = TextEditingController();
    String selBlood = 'A+';
    DateTime? selExpiry;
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
                    child: const Icon(Icons.water_drop, color: _kRedLight, size: 20),
                  ),
                  const SizedBox(width: 12),
                  const Text("Add Blood Stock",
                      style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700,
                          color: Colors.white, letterSpacing: 0.3)),
                ]),
                const SizedBox(height: 24),
                // Note about merging
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: _kRedMuted.withOpacity(0.4),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: _kRed.withOpacity(0.3)),
                  ),
                  child: const Row(
                    children: [
                      Icon(Icons.merge_type_rounded, color: _kRedLight, size: 16),
                      SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          "Same blood type & expiry date will be merged automatically",
                          style: TextStyle(color: _kGreyLight, fontSize: 12),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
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
                  decoration: _inputDec("Units to Add", Icons.inventory_2_outlined),
                  validator: (v) => (v == null || v.isEmpty) ? "Units required" : null,
                ),
                const SizedBox(height: 12),
                // Date picker
                GestureDetector(
                  onTap: () async {
                    final p = await showDatePicker(
                      context: ctx,
                      initialDate: DateTime.now().add(const Duration(days: 30)),
                      firstDate: DateTime.now(),
                      lastDate: DateTime.now().add(const Duration(days: 365)),
                      builder: (ctx, child) => Theme(
                        data: ThemeData.dark().copyWith(
                          colorScheme: const ColorScheme.dark(primary: _kRed),
                        ),
                        child: child!,
                      ),
                    );
                    if (p != null) ss(() => selExpiry = p);
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                    decoration: BoxDecoration(
                      color: const Color(0xFF242424),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: selExpiry != null ? _kRed : Colors.transparent,
                        width: 1.5,
                      ),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.event_rounded, color: _kRedLight, size: 20),
                        const SizedBox(width: 12),
                        Text(
                          selExpiry == null
                              ? "Select Expiry Date"
                              : selExpiry!.toLocal().toString().split(' ')[0],
                          style: TextStyle(
                            color: selExpiry == null ? _kGrey : Colors.white,
                            fontSize: 14,
                          ),
                        ),
                        const Spacer(),
                        if (selExpiry != null)
                          const Icon(Icons.check_circle_rounded,
                              color: Color(0xFF30D158), size: 18),
                      ],
                    ),
                  ),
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
                      if (selExpiry == null) {
                        _showSnack("Please select expiry date", isError: true);
                        return;
                      }
                      try {
                        await ApiService.addInventory({
                          'blood_group': selBlood,
                          'units': int.parse(unitsCtrl.text.trim()),
                          'expiry_date':
                              selExpiry!.toLocal().toString().split(' ')[0],
                        });
                        Navigator.pop(ctx);
                        _loadInventory();
                        _showSnack("Stock updated!", isError: false);
                      } catch (e) {
                        _showSnack("Error: $e", isError: true);
                      }
                    },
                    child: const Text("Save Stock",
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

  @override
  Widget build(BuildContext context) {
    final items = _mergedInventory;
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
                  const Text("Inventory",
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
                      child: Text("${items.length}",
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
                onPressed: _loadInventory,
              ),
            ],
          ),
        ],
        body: _isLoading
            ? const Center(child: CircularProgressIndicator(color: _kRed))
            : _error != null
                ? _buildError()
                : items.isEmpty
                    ? _buildEmpty()
                    : RefreshIndicator(
                        color: _kRed,
                        backgroundColor: _kCard,
                        onRefresh: _loadInventory,
                        child: ListView.builder(
                          padding: const EdgeInsets.fromLTRB(14, 8, 14, 100),
                          itemCount: items.length,
                          itemBuilder: (_, i) => _buildInventoryCard(items[i]),
                        ),
                      ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: _kRed,
        foregroundColor: Colors.white,
        elevation: 4,
        onPressed: _showAddInventorySheet,
        icon: const Icon(Icons.add_rounded),
        label: const Text("Add Stock",
            style: TextStyle(fontWeight: FontWeight.w600, letterSpacing: 0.3)),
      ),
    );
  }

  Widget _buildInventoryCard(Map<String, dynamic> item) {
    final blood   = item['blood_group'] ?? '-';
    final units   = item['units_available'] as int? ?? 0;
    final expiry  = item['expiry_date'] ?? '-';
    final uColor  = _urgencyColor(units);
    final uLabel  = _urgencyLabel(units);
    final uIcon   = _urgencyIcon(units);

    // Days to expiry
    String expiryInfo = expiry;
    try {
      final exp = DateTime.parse(expiry);
      final days = exp.difference(DateTime.now()).inDays;
      expiryInfo = days < 0
          ? "Expired ${(-days)}d ago"
          : days == 0 ? "Expires today!" : "Expires in ${days}d";
    } catch (_) {}

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: _kCard,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: uColor.withOpacity(0.2)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            // Blood badge
            Container(
              width: 56, height: 56,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [_kRedDark, _kRedMuted],
                  begin: Alignment.topLeft, end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(16),
              ),
              alignment: Alignment.center,
              child: Text(blood,
                  style: const TextStyle(
                    color: Colors.white, fontWeight: FontWeight.w800,
                    fontSize: 14, letterSpacing: 0.5,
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
                      Text("$units Units",
                          style: const TextStyle(
                            color: Colors.white, fontWeight: FontWeight.w700,
                            fontSize: 17,
                          )),
                      const Spacer(),
                      // Urgency badge
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 9, vertical: 4),
                        decoration: BoxDecoration(
                          color: uColor.withOpacity(0.12),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: uColor.withOpacity(0.4)),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(uIcon, size: 12, color: uColor),
                            const SizedBox(width: 4),
                            Text(uLabel,
                                style: TextStyle(
                                  color: uColor, fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                )),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      const Icon(Icons.event_outlined, size: 13, color: _kGrey),
                      const SizedBox(width: 5),
                      Text(expiryInfo,
                          style: TextStyle(
                            color: expiryInfo.contains("Expired")
                                ? _kRedLight
                                : _kGreyLight,
                            fontSize: 12,
                          )),
                    ],
                  ),
                  const SizedBox(height: 8),
                  // Mini progress bar
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: (units / 20).clamp(0.0, 1.0),
                      backgroundColor: const Color(0xFF2A2A2A),
                      valueColor: AlwaysStoppedAnimation(uColor),
                      minHeight: 4,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildError() => Center(
    child: Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const Icon(Icons.cloud_off_rounded, color: _kRedDark, size: 52),
        const SizedBox(height: 12),
        const Text("Couldn't load inventory",
            style: TextStyle(color: Colors.white, fontSize: 16)),
        const SizedBox(height: 8),
        TextButton(
          onPressed: _loadInventory,
          child: const Text("Try Again",
              style: TextStyle(color: _kRedLight, fontWeight: FontWeight.w600)),
        ),
      ],
    ),
  );

  Widget _buildEmpty() => const Center(
    child: Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(Icons.water_drop_outlined, color: _kGrey, size: 52),
        SizedBox(height: 12),
        Text("No inventory found",
            style: TextStyle(color: _kGrey, fontSize: 15)),
      ],
    ),
  );
}
