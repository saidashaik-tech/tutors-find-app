import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:url_launcher/url_launcher.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  runApp(MyApp());
}

class MyApp extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Tutor App',
      theme: ThemeData(primarySwatch: Colors.purple),
      home: HomeScreen(),
    );
  }
}

// ================= HOME =================

class HomeScreen extends StatefulWidget {
  @override
  _HomeScreenState createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  String searchText = "";

  Future<void> openSupport() async {
    final url = Uri.parse("https://wa.me/91XXXXXXXXXX");
    await launchUrl(url, mode: LaunchMode.externalApplication);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text("Find Tutors"),
        actions: [
          IconButton(
            icon: Icon(Icons.support_agent),
            onPressed: openSupport,
          )
        ],
      ),
      floatingActionButton: FloatingActionButton(
        child: Icon(Icons.add),
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => AddTutorScreen()),
          );
        },
      ),
      body: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            TextField(
              decoration: InputDecoration(
                hintText: "Search by name, subject, location",
                prefixIcon: Icon(Icons.search),
                border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(30)),
              ),
              onChanged: (val) {
                setState(() {
                  searchText = val.toLowerCase();
                });
              },
            ),
            SizedBox(height: 10),

            Expanded(
              child: StreamBuilder<QuerySnapshot>(
                stream: FirebaseFirestore.instance
                    .collection('tutors')
                    .snapshots(),
                builder: (context, snapshot) {
                  if (!snapshot.hasData) {
                    return Center(child: CircularProgressIndicator());
                  }

                  var docs = snapshot.data!.docs;

                  return ListView.builder(
                    itemCount: docs.length,
                    itemBuilder: (context, index) {
                      var data =
                          docs[index].data() as Map<String, dynamic>;

                      String name =
                          (data['name'] ?? "").toLowerCase();
                      String subject =
                          (data['subject'] ?? "").toLowerCase();
                      String location =
                          (data['location'] ?? "").toLowerCase();

                      if (searchText.isNotEmpty &&
                          !name.contains(searchText) &&
                          !subject.contains(searchText) &&
                          !location.contains(searchText)) {
                        return SizedBox();
                      }

                      return Card(
                        margin: EdgeInsets.symmetric(vertical: 6),
                        child: ListTile(
                          leading: CircleAvatar(
                            radius: 25,
                            backgroundColor: Colors.grey[300],
                            child: (data['image'] != null &&
                                    data['image'] != "")
                                ? ClipOval(
                                    child: Image.network(
                                      data['image'],
                                      width: 50,
                                      height: 50,
                                      fit: BoxFit.cover,
                                      errorBuilder:
                                          (_, __, ___) =>
                                              Icon(Icons.person),
                                    ),
                                  )
                                : Icon(Icons.person),
                          ),
                          title: Text(data['name'] ?? ""),
                          subtitle: Text(
                              "${data['subject'] ?? ''} • ${data['location'] ?? ''}"),
                          trailing:
                              Text("₹${data['price'] ?? 0}"),
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) =>
                                    TutorProfileScreen(tutor: data),
                              ),
                            );
                          },
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ================= PROFILE =================

class TutorProfileScreen extends StatelessWidget {
  final Map<String, dynamic> tutor;

  const TutorProfileScreen({required this.tutor});

  Future<void> openWhatsApp(String phone) async {
    if (phone.isEmpty) return;
    final url = Uri.parse("https://wa.me/91$phone");
    await launchUrl(url, mode: LaunchMode.externalApplication);
  }

  Future<void> openSupport() async {
    final url = Uri.parse("https://wa.me/91XXXXXXXXXX");
    await launchUrl(url, mode: LaunchMode.externalApplication);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text("Tutor Profile")),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            CircleAvatar(
              radius: 40,
              backgroundColor: Colors.grey[300],
              child: (tutor['image'] != null &&
                      tutor['image'] != "")
                  ? ClipOval(
                      child: Image.network(
                        tutor['image'],
                        width: 80,
                        height: 80,
                        fit: BoxFit.cover,
                        errorBuilder:
                            (_, __, ___) => Icon(Icons.person),
                      ),
                    )
                  : Icon(Icons.person, size: 40),
            ),
            SizedBox(height: 20),
            Text(tutor['name'] ?? "",
                style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold)),
            SizedBox(height: 10),
            Text(
                "${tutor['subject'] ?? ''} • ${tutor['location'] ?? ''}"),
            SizedBox(height: 10),
            Text("₹${tutor['price'] ?? 0}/hr"),
            SizedBox(height: 20),

            ElevatedButton(
              onPressed: () =>
                  openWhatsApp(tutor['phone'] ?? ""),
              child: Text("Contact on WhatsApp"),
            ),

            SizedBox(height: 10),

            ElevatedButton(
              onPressed: openSupport,
              child: Text("Customer Support"),
            ),
          ],
        ),
      ),
    );
  }
}

// ================= ADD TUTOR =================

class AddTutorScreen extends StatefulWidget {
  @override
  _AddTutorScreenState createState() => _AddTutorScreenState();
}

class _AddTutorScreenState extends State<AddTutorScreen> {
  final name = TextEditingController();
  final subject = TextEditingController();
  final exp = TextEditingController();
  final price = TextEditingController();
  final phone = TextEditingController();
  final location = TextEditingController();
  final image = TextEditingController();

  bool isLoading = false;

  void save() async {
    if (isLoading) return;

    if (name.text.isEmpty ||
        subject.text.isEmpty ||
        price.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Fill required fields")),
      );
      return;
    }

    setState(() => isLoading = true);

    try {
      await FirebaseFirestore.instance.collection('tutors').add({
        "name": name.text,
        "subject": subject.text,
        "exp": exp.text,
        "price": int.tryParse(price.text) ?? 0,
        "phone": phone.text,
        "location": location.text,
        "image": image.text.trim(),
      });

      Navigator.pop(context);
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Error saving tutor")),
      );
    }

    setState(() => isLoading = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text("Add Tutor")),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: SingleChildScrollView(
          child: Column(
            children: [
              TextField(controller: name, decoration: InputDecoration(labelText: "Name")),
              TextField(controller: subject, decoration: InputDecoration(labelText: "Subject")),
              TextField(controller: exp, decoration: InputDecoration(labelText: "Experience")),
              TextField(controller: price, decoration: InputDecoration(labelText: "Price")),
              TextField(controller: phone, decoration: InputDecoration(labelText: "Phone")),
              TextField(controller: location, decoration: InputDecoration(labelText: "Location")),
              TextField(controller: image, decoration: InputDecoration(labelText: "Image URL")),

              SizedBox(height: 20),

              isLoading
                  ? CircularProgressIndicator()
                  : ElevatedButton(
                      onPressed: save,
                      child: Text("Save"),
                    ),
            ],
          ),
        ),
      ),
    );
  }
}