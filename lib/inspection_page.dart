import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:http/http.dart' as http;

class InspectionPage extends StatefulWidget {
  const InspectionPage({super.key});

  @override
  State<InspectionPage> createState() => _InspectionPageState();
}

class _InspectionPageState extends State<InspectionPage> {
  final picker = ImagePicker();
  final roomCtrl = TextEditingController();

  File? image;
  String defect = "";
  double confidence = 0;
  String risk = "";
  bool loading = false;

  // -----------------------------
  // PICK IMAGE FROM CAMERA
  // -----------------------------
  Future<void> pickImage() async {
    final file = await picker.pickImage(source: ImageSource.camera);
    if (file != null) {
      setState(() {
        image = File(file.path);
        defect = "";
      });
    }
  }

  // -----------------------------
  // CALL AI API
  // -----------------------------
  Future<void> generate() async {
    if (image == null || loading) return;

    setState(() => loading = true);

    try {
      final request = http.MultipartRequest(
        "POST",
        Uri.parse("http://192.168.31.99:5000/predict"),
      );

      request.files.add(
        await http.MultipartFile.fromPath("image", image!.path),
      );

      final streamedResponse =
      await request.send().timeout(const Duration(seconds: 20));

      final response =
      await http.Response.fromStream(streamedResponse);

      if (response.statusCode != 200) {
        throw Exception("Server error ${response.statusCode}");
      }

      final data = jsonDecode(response.body);

      setState(() {
        defect = data["defect"] ?? "Unknown";
        confidence = (data["confidence"] as num?)?.toDouble() ?? 0;
        risk = data["risk"] ?? "Low";
        loading = false;
      });

    } catch (e) {
      setState(() => loading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Prediction failed: $e")),
      );
    }
  }


  // -----------------------------
  // SAVE RESULT (RETURN DATA)
  // -----------------------------
  void save() {
    Navigator.pop(context, {
      "room": roomCtrl.text,
      "defect": defect,
      "confidence": confidence.toStringAsFixed(2),
      "risk": risk,
    });
  }

  // -----------------------------
  // UI
  // -----------------------------
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("AI Building Inspection"),
        backgroundColor: Colors.blueAccent,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            // IMAGE AREA
            Expanded(
              flex: 3,
              child: GestureDetector(
                onTap: pickImage,
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.blue[50],
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: Colors.blueAccent),
                  ),
                  child: image == null
                      ? const Center(
                    child: Text(
                      "Tap to capture image",
                      style: TextStyle(fontSize: 16),
                    ),
                  )
                      : ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: Image.file(
                      image!,
                      fit: BoxFit.cover,
                      width: double.infinity,
                    ),
                  ),
                ),
              ),
            ),

            const SizedBox(height: 16),

            // ROOM NAME
            TextField(
              controller: roomCtrl,
              decoration: InputDecoration(
                hintText: "Room / Area name",
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),

            const SizedBox(height: 12),

            // GENERATE BUTTON
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: loading ? null : generate,
                child: loading
                    ? const SizedBox(
                  height: 20,
                  width: 20,
                  child: CircularProgressIndicator(
                    color: Colors.white,
                    strokeWidth: 2,
                  ),
                )
                    : const Text("Generate AI Result"),
              ),
            ),

            // RESULT CARD
            if (defect.isNotEmpty) ...[
              const SizedBox(height: 12),
              Card(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                elevation: 4,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        "Defect: $defect",
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        "Confidence: ${confidence.toStringAsFixed(2)}%",
                        style: const TextStyle(fontSize: 14),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        "Risk Level: $risk",
                        style: TextStyle(
                          fontSize: 14,
                          color: risk == "High"
                              ? Colors.red
                              : risk == "Medium"
                              ? Colors.orange
                              : Colors.green,
                        ),
                      ),
                      const SizedBox(height: 12),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: save,
                          child: const Text("Save Inspection"),
                        ),
                      ),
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
}
