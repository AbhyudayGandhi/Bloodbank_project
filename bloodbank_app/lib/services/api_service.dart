import 'dart:convert';
import 'package:http/http.dart' as http;

class ApiService {
  static const String baseUrl = "http://10.0.2.2:5000";

  // ─── DONORS ───────────────────────────────────────────

  static Future<List<dynamic>> getDonors() async {
    final response = await http.get(Uri.parse("$baseUrl/donors"));
    if (response.statusCode == 200) return json.decode(response.body);
    throw Exception("Failed to load donors");
  }

  static Future<void> addDonor(Map<String, dynamic> data) async {
    final response = await http.post(
      Uri.parse("$baseUrl/donors"),
      headers: {"Content-Type": "application/json"},
      body: json.encode(data),
    );
    if (response.statusCode != 200) throw Exception("Failed to add donor");
  }

  static Future<List<dynamic>> getCompatibleDonors(String bloodGroup) async {
    final encoded = Uri.encodeComponent(bloodGroup);
    final response =
        await http.get(Uri.parse("$baseUrl/compatible-donors/$encoded"));
    if (response.statusCode == 200) return json.decode(response.body);
    throw Exception("Failed to load compatible donors");
  }

  // ─── INVENTORY ────────────────────────────────────────

  static Future<List<dynamic>> getInventory() async {
    final response = await http.get(Uri.parse("$baseUrl/inventory"));
    if (response.statusCode == 200) return json.decode(response.body);
    throw Exception("Failed to load inventory");
  }

  static Future<void> addInventory(Map<String, dynamic> data) async {
    final response = await http.post(
      Uri.parse("$baseUrl/inventory"),
      headers: {"Content-Type": "application/json"},
      body: json.encode(data),
    );
    if (response.statusCode != 200) throw Exception("Failed to add inventory");
  }

  static Future<List<dynamic>> getInventorySummary() async {
    final response =
        await http.get(Uri.parse("$baseUrl/inventory/summary"));
    if (response.statusCode == 200) return json.decode(response.body);
    throw Exception("Failed to load inventory summary");
  }

  // ─── REQUESTS ─────────────────────────────────────────

  static Future<List<dynamic>> getRequests() async {
    final response = await http.get(Uri.parse("$baseUrl/requests"));
    if (response.statusCode == 200) return json.decode(response.body);
    throw Exception("Failed to load requests");
  }

  static Future<List<dynamic>> getPendingRequests() async {
    final response =
        await http.get(Uri.parse("$baseUrl/requests/pending"));
    if (response.statusCode == 200) return json.decode(response.body);
    throw Exception("Failed to load pending requests");
  }

  static Future<void> createRequest(Map<String, dynamic> data) async {
    final response = await http.post(
      Uri.parse("$baseUrl/requests"),
      headers: {"Content-Type": "application/json"},
      body: json.encode(data),
    );
    if (response.statusCode != 200) throw Exception("Failed to create request");
  }

  static Future<void> approveRequest(int requestId) async {
    final response = await http.post(
      Uri.parse("$baseUrl/requests/$requestId/approve"),
      headers: {"Content-Type": "application/json"},
    );
    if (response.statusCode != 200)
      throw Exception("Failed to approve request");
  }
}
