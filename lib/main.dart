import 'package:appwrite/appwrite.dart';
import 'package:appwrite/models.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_appwrite/app_config.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  Client client = Client().setEndpoint("https://sgp.cloud.appwrite.io/v1").setProject(AppConfig.projectId);
  Databases db = Databases(client);
  runApp(MyApp(databases: db));
}

class MyApp extends StatelessWidget {
  const MyApp(
      {super.key, required this.databases});

  final Databases databases;
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Flutter Demo',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.blue),
        useMaterial3: true,
      ),
      home: MyHomePage(databases: databases,),
    );
  }
}

class MyHomePage extends StatefulWidget {
  const MyHomePage({super.key, required this.databases});

  final Databases databases;

  @override
  State<MyHomePage> createState() => _MyHomePageState();
}

class _MyHomePageState extends State<MyHomePage> {
  List<Document> listNotes = [];

  final TextEditingController titleController = TextEditingController();
  final TextEditingController descriptionController = TextEditingController();

  @override
  initState() {
    super.initState();
    fetchListNotes();
  }

  Future<void> fetchListNotes() async {
    listNotes = await getListNotes();
    setState(() {});
  }

  Future<List<Document>> getListNotes() async {
    try {
      final response = await widget.databases.listDocuments(
        databaseId: AppConfig.databaseId,
        collectionId: AppConfig.tableId,
      );
      return response.documents;
    } on AppwriteException catch (e) {
      if (kDebugMode) {
        print(e.message);
      }
      return [];
    }
  }

  Future<bool> createNotes(String title, String description) async {
    try {
      final newNotes = await widget.databases.createDocument(
        databaseId: AppConfig.databaseId,
        collectionId: AppConfig.tableId,
        documentId: ID.unique(),
        data: {
          'title': title,
          'description': description,
          'completed': false,
        },
      );

      setState(() {
        listNotes.add(newNotes);
      });
      return true;
    } on AppwriteException catch (e) {
      if (kDebugMode) {
        print(e.message);
      }
      return false;
    }
  }

  Future<bool> deleteNotes(String taskId) async {
    try {
      await widget.databases.deleteDocument(
        databaseId: AppConfig.databaseId,
        collectionId: AppConfig.tableId,
        documentId: taskId,
      );
      return true;
    } on AppwriteException catch (e) {
      if (kDebugMode) {
        print(e.message);
      }
      return false;
    }
  }

  Future<bool> updateNotes(String notesID, bool completed) async {
    try {
      final updatedNotes = await widget.databases.updateDocument(
          databaseId: AppConfig.databaseId,
          collectionId: AppConfig.tableId,
          documentId: notesID,
          data: {
            'completed': completed,
          });

      final index = listNotes.indexWhere((notes) => notes.$id == notesID);

      if (index != -1) {
        setState(() {
          listNotes[index] = updatedNotes;
        });
      }
      return true;
    } on AppwriteException catch (e) {
      if (kDebugMode) {
        print(e.message);
      }
      return false;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
        title: Text('Notes'),
      ),
      body: RefreshIndicator(
        onRefresh: fetchListNotes,
        child: listNotes.isEmpty
            ? const Center(
          child: Text("No notes yet"),
        ) : ListView.builder(
          itemCount: listNotes.length,
          itemBuilder: (context, index) {
            final notes = listNotes[index];
            return Dismissible(
              key: Key(notes.$id),
              onDismissed: (_) => deleteNotes(notes.$id),
              background: Container(
                color: Colors.red,
                alignment: Alignment.centerRight,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text('Delete', style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: Colors.white
                    ),),
                    Icon(Icons.delete, color: Colors.white),
                  ],
                ),
              ),
              child: CheckboxListTile(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(4.0)
                ),
                side: WidgetStateBorderSide.resolveWith(
                        (states) => BorderSide(width: 1.0, color: Colors.blue)
                ),
                title: Text(notes.data['title']),
                subtitle: Text(notes.data['description']),
                value: notes.data['completed'] as bool,
                onChanged: (value) {
                  if (value != null) {
                    updateNotes(notes.$id, value);
                  }
                },
              ),
            );
          },
        ),
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: Colors.blue,
        onPressed:() {
          showDialog(
              context: context,
              builder: (context) {
                return AlertDialog(
                  title: const Text('Add Notes'),
                  content: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      TextField(
                        controller: titleController,
                        decoration: const InputDecoration(labelText: 'Title'),
                      ),
                      TextField(
                        controller: descriptionController,
                        decoration: const InputDecoration(labelText: 'Description'),
                      ),
                    ],
                  ),
                  actions: [
                    TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
                    TextButton(
                      onPressed: () {
                        if (titleController.text.isNotEmpty && descriptionController.text.isNotEmpty) {
                          createNotes(titleController.text, descriptionController.text);
                          Navigator.pop(context);
                        }
                      },
                      child: const Text('Add'),
                    ),
                  ],
                );
              });
        },
        tooltip: 'Add Notes',
        child: const Icon(Icons.add),
      ), // This trailing comma makes auto-formatting nicer for build methods.
    );
  }
}
