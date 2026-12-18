import 'package:flutter/material.dart';

import 'taskflow.dart';

/// Demo host: a bare-bones HRMS-style shell with TaskFlow plugged into one
/// of its tabs. A real host app does the same thing with one widget.
void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const DemoHostApp());
}

class DemoHostApp extends StatelessWidget {
  const DemoHostApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'TaskFlow',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(colorSchemeSeed: Colors.indigo, useMaterial3: true),
      darkTheme: ThemeData(
        colorSchemeSeed: Colors.indigo,
        brightness: Brightness.dark,
        useMaterial3: true,
      ),
      home: const HostShell(),
    );
  }
}

class HostShell extends StatefulWidget {
  const HostShell({super.key});

  @override
  State<HostShell> createState() => _HostShellState();
}

class _HostShellState extends State<HostShell> {
  int _index = 1;

  // In a real HRMS this would be the signed-in employee's id.
  final TaskStorage _storage = LocalTaskStorage(namespace: 'demo-employee');

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _index,
        children: [
          const _PlaceholderTab(icon: Icons.dashboard_outlined, label: 'Dashboard'),
          TaskFlowModule(storage: _storage, title: 'My tasks'),
          const _PlaceholderTab(icon: Icons.beach_access_outlined, label: 'Leave'),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: const [
          NavigationDestination(
              icon: Icon(Icons.dashboard_outlined), label: 'Dashboard'),
          NavigationDestination(icon: Icon(Icons.checklist), label: 'Tasks'),
          NavigationDestination(
              icon: Icon(Icons.beach_access_outlined), label: 'Leave'),
        ],
      ),
    );
  }
}

/// Stand-in for the host app's own screens.
class _PlaceholderTab extends StatelessWidget {
  const _PlaceholderTab({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(label)),
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 48, color: Theme.of(context).colorScheme.outline),
            const SizedBox(height: 12),
            Text('$label screen of the host app'),
          ],
        ),
      ),
    );
  }
}
