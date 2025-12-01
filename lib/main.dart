import 'package:appwrite/appwrite.dart';
import 'package:appwrite/models.dart';
import 'package:flutter/material.dart';
import 'package:flutter_appwrite/app_config.dart';

void main() {
  Client client = Client().setEndpoint("https://cloud.appwrite.io/v1").setProject(AppConfig.projectId);
  Databases db = Databases(client);
  runApp(MyApp(databases: db,));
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
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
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

  Future<void> fetchTasks() async {
    listNotes = await getTasks();
    setState(() {});
  }

  Future<List<Document>> getTasks() async {
    try {
      final response = await widget.databases.listDocuments(
        databaseId: AppConfig.databaseId,
        collectionId: AppConfig.tableId,
      );
      return response.documents;
    } on AppwriteException catch (e) {
      print(e.message);
      return [];
    }
  }

  Future<bool> createNotes(String title, String description) async {
    try {
      final newTask = await widget.databases.createDocument(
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
        listNotes.add(newTask);
      });
      return true;
    } on AppwriteException catch (e) {
      print(e.message);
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
      print(e.message);
      return false;
    }
  }

  Future<bool> updateNotes(String taskID, bool completed) async {
    try {
      final updatedTask = await widget.databases.updateDocument(
          databaseId: AppConfig.databaseId,
          collectionId: AppConfig.tableId,
          documentId: taskID,
          data: {
            'completed': completed,
          });

      final index = listNotes.indexWhere((task) => task.$id == taskID);

      if (index != -1) {
        setState(() {
          listNotes[index] = updatedTask;
        });
      }
      return true;
    } on AppwriteException catch (e) {
      print(e.message);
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
      body: Center(
        child: Expanded(
          child: listNotes.isEmpty
              ? const Center(
            child: Text("No tasks yet"),
          )
              : ListView.builder(
            itemCount: listNotes.length,
            itemBuilder: (context, index) {
              final task = listNotes[index];
              return Dismissible(
                key: Key(task.$id),
                onDismissed: (_) => deleteNotes(task.$id),
                background: Container(
                  color: Colors.red,
                  alignment: Alignment.centerRight,
                  child: const Icon(Icons.delete, color: Colors.white),
                ),
                child: CheckboxListTile(
                  title: Text(task.data['title']),
                  subtitle: Text(task.data['description']),
                  value: task.data['completed'] as bool,
                  onChanged: (value) {
                    if (value != null) {
                      updateNotes(task.$id, value);
                    }
                  },
                ),
              );
            },
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed:() {
          showDialog(
              context: context,
              builder: (context) {
                return AlertDialog(
                  title: const Text('Add Task'),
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
