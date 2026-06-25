import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../models/task_model.dart';
import 'home_screen.dart';
import 'planner_screen.dart';
import 'ai_screen.dart';
import 'notes_screen.dart';
import 'progress_screen.dart';
import 'profile_screen.dart';

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  int _currentIndex = 0;
  List<Task> tasks = [];
  bool _isLoading = true;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _tasksSubscription;

  CollectionReference<Map<String, dynamic>>? _userTasksRef() {
    final currentUser = FirebaseAuth.instance.currentUser;
    if (currentUser == null) {
      debugPrint('Task Firestore error: no logged-in user found.');
      return null;
    }

    final uid = currentUser.uid;

    return FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .collection('tasks');
  }

  @override
  void initState() {
    super.initState();
    _listenToTasks();
  }

  void _listenToTasks() {
    _tasksSubscription?.cancel();

    final tasksRef = _userTasksRef();
    if (tasksRef == null) {
      if (mounted) {
        setState(() => _isLoading = false);
      }
      return;
    }

    if (mounted) {
      setState(() => _isLoading = true);
    }

    debugPrint('Listening to tasks from ${tasksRef.path}');

    _tasksSubscription = tasksRef.snapshots().listen(
      (snapshot) {
        if (!mounted) return;

        final updatedTasks =
            snapshot.docs
                .map((doc) => Task.fromJson(doc.data(), doc.id))
                .toList()
              ..sort((a, b) {
                final aDate = a.dueDate;
                final bDate = b.dueDate;
                if (aDate == null && bDate == null) return 0;
                if (aDate == null) return 1;
                if (bDate == null) return -1;
                return aDate.compareTo(bDate);
              });

        setState(() {
          tasks = updatedTasks;
          _isLoading = false;
        });

        debugPrint('Received ${tasks.length} task(s) from Firestore stream.');
      },
      onError: (Object error) {
        if (error is FirebaseException) {
          debugPrint(
            'Failed to stream tasks from Firestore: ${error.code} ${error.message}',
          );
        } else {
          debugPrint('Unexpected error while streaming tasks: $error');
        }

        if (!mounted) return;
        setState(() => _isLoading = false);
        _showTaskError('Could not load tasks. Please try again.');
      },
    );
  }

  Future<bool> addTask(Task task) async {
    final tasksRef = _userTasksRef();
    if (tasksRef == null) {
      _showTaskError('Please log in before adding tasks.');
      return false;
    }

    try {
      debugPrint('Saving task "${task.title}" to ${tasksRef.path}');

      final docRef = await tasksRef.add(task.toJson());

      if (!mounted) return true;

      setState(() {
        task.id = docRef.id;
        if (!tasks.any((existingTask) => existingTask.id == docRef.id)) {
          tasks.add(task);
        }
        tasks.sort((a, b) {
          final aDate = a.dueDate;
          final bDate = b.dueDate;
          if (aDate == null && bDate == null) return 0;
          if (aDate == null) return 1;
          if (bDate == null) return -1;
          return aDate.compareTo(bDate);
        });
      });

      debugPrint('Task saved with Firestore id: ${docRef.id}');
      return true;
    } on FirebaseException catch (e) {
      debugPrint('Failed to save task to Firestore: ${e.code} ${e.message}');
      _showTaskError('Could not save task. Please try again.');
      return false;
    } catch (e) {
      debugPrint('Unexpected error while saving task: $e');
      _showTaskError('Could not save task. Please try again.');
      return false;
    }
  }

  Future<void> toggleTask(int index, bool value) async {
    final tasksRef = _userTasksRef();
    if (tasksRef == null) {
      _showTaskError('Please log in before updating tasks.');
      return;
    }

    if (index < 0 || index >= tasks.length) return;

    final previousValue = tasks[index].isDone;
    final taskId = tasks[index].id;
    setState(() => tasks[index].isDone = value);

    if (taskId == null) {
      debugPrint('Task update skipped: missing Firestore document id.');
      if (mounted) {
        setState(() => tasks[index].isDone = previousValue);
      }
      _showTaskError('Could not update task. Please reload and try again.');
      return;
    }

    try {
      debugPrint('Updating task $taskId isDone=$value');
      await tasksRef.doc(taskId).update({'isDone': value});
      debugPrint('Task $taskId updated.');
    } on FirebaseException catch (e) {
      debugPrint('Failed to update task $taskId: ${e.code} ${e.message}');
      if (mounted) {
        final currentIndex = tasks.indexWhere((task) => task.id == taskId);
        if (currentIndex != -1) {
          setState(() => tasks[currentIndex].isDone = previousValue);
        }
      }
      _showTaskError('Could not update task. Please try again.');
    } catch (e) {
      debugPrint('Unexpected error while updating task $taskId: $e');
      if (mounted) {
        final currentIndex = tasks.indexWhere((task) => task.id == taskId);
        if (currentIndex != -1) {
          setState(() => tasks[currentIndex].isDone = previousValue);
        }
      }
      _showTaskError('Could not update task. Please try again.');
    }
  }

  Future<void> deleteTask(int index) async {
    final tasksRef = _userTasksRef();
    if (tasksRef == null) {
      _showTaskError('Please log in before deleting tasks.');
      return;
    }

    if (index < 0 || index >= tasks.length) return;

    final removedTask = tasks[index];
    final taskId = tasks[index].id;

    setState(() => tasks.removeAt(index));

    if (taskId == null) {
      debugPrint('Task delete skipped: missing Firestore document id.');
      if (mounted) {
        setState(() => tasks.insert(index, removedTask));
      }
      _showTaskError('Could not delete task. Please reload and try again.');
      return;
    }

    try {
      debugPrint('Deleting task $taskId from ${tasksRef.path}/$taskId');
      await tasksRef.doc(taskId).delete();
      debugPrint('Task $taskId deleted.');
    } on FirebaseException catch (e) {
      debugPrint('Failed to delete task $taskId: ${e.code} ${e.message}');
      if (mounted) {
        setState(() => tasks.insert(index, removedTask));
      }
      _showTaskError('Could not delete task. Please try again.');
    } catch (e) {
      debugPrint('Unexpected error while deleting task $taskId: $e');
      if (mounted) {
        setState(() => tasks.insert(index, removedTask));
      }
      _showTaskError('Could not delete task. Please try again.');
    }
  }

  void _showTaskError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  void dispose() {
    _tasksSubscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final screens = [
      HomeScreen(
        tasks: tasks,
        onToggleTask: toggleTask,
        onNavigateToTab: (index) => setState(() => _currentIndex = index),
      ),
      PlannerScreen(
        tasks: tasks,
        onAddTask: addTask,
        onToggleTask: toggleTask,
        onDeleteTask: deleteTask,
      ),
      const NotesScreen(),
      const AiScreen(),
      ProgressScreen(tasks: tasks),
      ProfileScreen(tasks: tasks),
    ];

    return Scaffold(
      body: screens[_currentIndex],
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: (index) => setState(() => _currentIndex = index),
        type: BottomNavigationBarType.fixed,
        selectedItemColor: Theme.of(context).primaryColor,
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.home), label: 'Home'),
          BottomNavigationBarItem(
            icon: Icon(Icons.calendar_today),
            label: 'Planner',
          ),
          BottomNavigationBarItem(icon: Icon(Icons.menu_book), label: 'Notes'),
          BottomNavigationBarItem(icon: Icon(Icons.smart_toy), label: 'AI'),
          BottomNavigationBarItem(
            icon: Icon(Icons.bar_chart),
            label: 'Progress',
          ),
          BottomNavigationBarItem(icon: Icon(Icons.person), label: 'Profile'),
        ],
      ),
    );
  }
}
