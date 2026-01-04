import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'inspection_page.dart';
import 'create_home_page.dart';
import 'login_page.dart';

class HomeDashboardPage extends StatefulWidget {
  final String homeName;
  const HomeDashboardPage({super.key, required this.homeName});

  @override
  State<HomeDashboardPage> createState() => _HomeDashboardPageState();
}

class _HomeDashboardPageState extends State<HomeDashboardPage> {
  Map<String, dynamic> homes = {};
  List rooms = [];

  @override
  void initState() {
    super.initState();
    loadHomes();
  }

  Future<void> loadHomes() async {
    final prefs = await SharedPreferences.getInstance();
    homes = jsonDecode(prefs.getString("homes") ?? "{}");
    rooms = homes[widget.homeName] ?? [];
    setState(() {});
  }

  Future<void> saveHomes() async {
    final prefs = await SharedPreferences.getInstance();
    homes[widget.homeName] = rooms;
    await prefs.setString("homes", jsonEncode(homes));
  }

  Future<void> deleteRoom(int index) async {
    rooms.removeAt(index);
    await saveHomes();
    setState(() {});
  }

  Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove("loggedIn");
    await prefs.remove("currentHome");

    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const LoginPage()),
          (_) => false,
    );
  }

  Future<void> deleteHome() async {
    final prefs = await SharedPreferences.getInstance();
    homes.remove(widget.homeName);
    await prefs.setString("homes", jsonEncode(homes));

    if (homes.isNotEmpty) {
      String next = homes.keys.first;
      await prefs.setString("currentHome", next);
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => HomeDashboardPage(homeName: next)),
      );
    } else {
      await prefs.remove("currentHome");
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const CreateHomePage()),
      );
    }
  }

  // ===================== LOGIC =====================

  String calculateOverallRisk() {
    if (rooms.any((r) => r["risk"].toString().toLowerCase() == "high")) {
      return "HIGH";
    }
    if (rooms.any((r) => r["risk"].toString().toLowerCase() == "medium")) {
      return "MEDIUM";
    }
    return "LOW";
  }

  List<String> generatePriorityStatements() {
    Map<String, int> defectCount = {};

    for (var r in rooms) {
      final risk = r["risk"].toString().toLowerCase();
      final defect = r["defect"].toString().toLowerCase();

      if (risk != "high") continue;
      if (defect == "none" || defect == "good" || defect == "no_defect") {
        continue;
      }

      defectCount[defect] = (defectCount[defect] ?? 0) + 1;
    }

    if (defectCount.isEmpty) {
      return ["GOOD"];
    }

    return defectCount.entries.map((e) {
      return "${capitalize(e.key)} in ${e.value}/${rooms.length} rooms";
    }).toList();
  }

  String capitalize(String s) {
    if (s.isEmpty) return s;
    return s[0].toUpperCase() + s.substring(1);
  }

  // ===================== UI =====================

  @override
  Widget build(BuildContext context) {
    final overallRisk = calculateOverallRisk();
    final priorities = generatePriorityStatements();

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.homeName),
        backgroundColor: Colors.blueAccent,
        actions: [
          PopupMenuButton<String>(
            onSelected: (value) async {
              final prefs = await SharedPreferences.getInstance();

              if (value == "new") {
                Navigator.pushReplacement(
                  context,
                  MaterialPageRoute(builder: (_) => const CreateHomePage()),
                );
              } else if (value == "delete") {
                deleteHome();
              } else if (value == "logout") {
                logout();
              } else {
                await prefs.setString("currentHome", value);
                Navigator.pushReplacement(
                  context,
                  MaterialPageRoute(
                    builder: (_) => HomeDashboardPage(homeName: value),
                  ),
                );
              }
            },
            itemBuilder: (_) => [
              ...homes.keys.map(
                    (home) => PopupMenuItem(
                  value: home,
                  child: Row(
                    children: [
                      const Icon(Icons.home, size: 18),
                      const SizedBox(width: 8),
                      Text(home),
                    ],
                  ),
                ),
              ),
              const PopupMenuDivider(),
              const PopupMenuItem(value: "new", child: Text("➕ New Home")),
              const PopupMenuItem(value: "delete", child: Text("🗑 Delete Home")),
              const PopupMenuItem(value: "logout", child: Text("🚪 Logout")),
            ],
          )
        ],
      ),
      body: rooms.isEmpty
          ? const Center(
        child: Text("No rooms yet",
            style: TextStyle(fontSize: 18, color: Colors.black54)),
      )
          : ListView(
        padding: const EdgeInsets.all(16),
        children: [
          ...List.generate(
            rooms.length,
                (i) => Card(
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16)),
              margin: const EdgeInsets.symmetric(vertical: 8),
              elevation: 4,
              child: ListTile(
                leading: const Icon(Icons.meeting_room,
                    size: 36, color: Colors.blueAccent),
                title: Text(rooms[i]["room"],
                    style:
                    const TextStyle(fontWeight: FontWeight.bold)),
                subtitle: Text(
                    "Defect: ${rooms[i]["defect"]} | Risk: ${rooms[i]["risk"]}"),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(rooms[i]["confidence"],
                        style:
                        const TextStyle(fontWeight: FontWeight.bold)),
                    IconButton(
                      icon: const Icon(Icons.delete, color: Colors.red),
                      onPressed: () => deleteRoom(i),
                    )
                  ],
                ),
              ),
            ),
          ),

          const SizedBox(height: 16),

          Row(
            children: [
              Expanded(
                child: Card(
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16)),
                  elevation: 4,
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      children: [
                        const Text("Overall Risk",
                            style:
                            TextStyle(fontWeight: FontWeight.bold)),
                        const SizedBox(height: 8),
                        Text(
                          overallRisk,
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                            color: overallRisk == "HIGH"
                                ? Colors.red
                                : overallRisk == "MEDIUM"
                                ? Colors.orange
                                : Colors.green,
                          ),
                        )
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Card(
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16)),
                  elevation: 4,
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text("Priority Issues",
                            style:
                            TextStyle(fontWeight: FontWeight.bold)),
                        const SizedBox(height: 8),
                        ...priorities.map(
                              (p) => Text(
                            p,
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: p == "GOOD"
                                  ? Colors.green
                                  : Colors.red,
                            ),
                          ),
                        )
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: Colors.blueAccent,
        child: const Icon(Icons.add),
        onPressed: () async {
          final result = await Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const InspectionPage()),
          );
          if (result != null) {
            rooms.add(result);
            saveHomes();
            setState(() {});
          }
        },
      ),
    );
  }
}
