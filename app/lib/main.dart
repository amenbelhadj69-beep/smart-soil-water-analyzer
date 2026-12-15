
import 'package:flutter/material.dart';

void main() {
  runApp(const SoilSmartApp());
}

class SoilSmartApp extends StatelessWidget {
  const SoilSmartApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'SoilSmart',
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF477A50),
          surface: const Color(0xFFF8FAF6),
        ),
        scaffoldBackgroundColor: const Color(0xFFF8FAF6),
      ),
      home: const HomePage(),
    );
  }
}

class AnalysisRecord {
  final double ph;
  final double ec;
  final String soilType;
  final String crop;
  final DateTime date;
  final String condition;

  AnalysisRecord({
    required this.ph,
    required this.ec,
    required this.soilType,
    required this.crop,
    required this.date,
    required this.condition,
  });
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int selectedIndex = 0;
  final List<AnalysisRecord> history = [];

  void addRecord(AnalysisRecord record) {
    setState(() {
      history.insert(0, record);
    });
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      DashboardPage(
        history: history,
        onAnalyze: () => setState(() => selectedIndex = 1),
      ),
      AnalysisPage(onSave: addRecord),
      HistoryPage(history: history),
      const SettingsPage(),
    ];

    return Scaffold(
      body: SafeArea(child: pages[selectedIndex]),
      bottomNavigationBar: NavigationBar(
        selectedIndex: selectedIndex,
        onDestinationSelected: (index) {
          setState(() => selectedIndex = index);
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.science_outlined),
            selectedIcon: Icon(Icons.science),
            label: 'Analysis',
          ),
          NavigationDestination(
            icon: Icon(Icons.history),
            label: 'History',
          ),
          NavigationDestination(
            icon: Icon(Icons.settings_outlined),
            label: 'Settings',
          ),
        ],
      ),
    );
  }
}

class DashboardPage extends StatelessWidget {
  final List<AnalysisRecord> history;
  final VoidCallback onAnalyze;

  const DashboardPage({
    super.key,
    required this.history,
    required this.onAnalyze,
  });

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        const Row(
          children: [
            CircleAvatar(
              backgroundColor: Color(0xFFE4EEE1),
              child: Icon(Icons.eco, color: Color(0xFF477A50)),
            ),
            SizedBox(width: 12),
            Text(
              'SoilSmart',
              style: TextStyle(
                fontSize: 25,
                fontWeight: FontWeight.bold,
                color: Color(0xFF315B39),
              ),
            ),
          ],
        ),
        const SizedBox(height: 28),
        const Text(
          'Welcome back!',
          style: TextStyle(fontSize: 27, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        const Text(
          'Understand your soil and make better agricultural decisions.',
          style: TextStyle(color: Colors.black54, fontSize: 15),
        ),
        const SizedBox(height: 25),
        Container(
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            color: const Color(0xFF477A50),
            borderRadius: BorderRadius.circular(22),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(Icons.eco, color: Colors.white, size: 35),
              const SizedBox(height: 15),
              const Text(
                'Start a new soil analysis',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 21,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Enter your soil measurements and discover their interpretation.',
                style: TextStyle(color: Colors.white70),
              ),
              const SizedBox(height: 20),
              FilledButton(
                onPressed: onAnalyze,
                style: FilledButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: const Color(0xFF315B39),
                ),
                child: const Text('Start analysis'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 25),
        const Text(
          'Measurements',
          style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(
              child: measurementCard(
                'pH',
                'Soil acidity',
                Icons.science_outlined,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: measurementCard(
                'EC',
                'Electrical conductivity',
                Icons.bolt_outlined,
              ),
            ),
          ],
        ),
        const SizedBox(height: 25),
        Text(
          'Recent analyses (${history.length})',
          style: const TextStyle(fontSize: 19, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),
        if (history.isEmpty)
          const Card(
            child: Padding(
              padding: EdgeInsets.all(20),
              child: Text('No analysis yet. Start your first analysis!'),
            ),
          )
        else
          ...history.take(3).map(
                (record) => ListTile(
              leading: const CircleAvatar(
                child: Icon(Icons.eco),
              ),
              title: Text(record.crop),
              subtitle: Text(record.condition),
              trailing: Text(record.ph.toStringAsFixed(1)),
            ),
          ),
      ],
    );
  }

  Widget measurementCard(String title, String subtitle, IconData icon) {
    return Card(
      elevation: 0,
      color: const Color(0xFFEAF1E7),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: const Color(0xFF477A50), size: 28),
            const SizedBox(height: 12),
            Text(
              title,
              style: const TextStyle(
                fontSize: 23,
                fontWeight: FontWeight.bold,
              ),
            ),
            Text(subtitle, style: const TextStyle(fontSize: 12)),
          ],
        ),
      ),
    );
  }
}

class AnalysisPage extends StatefulWidget {
  final Function(AnalysisRecord) onSave;

  const AnalysisPage({super.key, required this.onSave});

  @override
  State<AnalysisPage> createState() => _AnalysisPageState();
}

class _AnalysisPageState extends State<AnalysisPage> {
  final phController = TextEditingController();
  final ecController = TextEditingController();

  String soilType = 'Loamy';
  String crop = 'Olive';
  AnalysisRecord? result;

  final crops = [
    'Olive',
    'Durum wheat',
    'Barley',
    'Tomato',
    'Orange',
    'Lemon',
    'Mandarin',
    'Date palm',
  ];

  @override
  void dispose() {
    phController.dispose();
    ecController.dispose();
    super.dispose();
  }

  void analyze() {
    final ph = double.tryParse(phController.text.replaceAll(',', '.'));
    final ec = double.tryParse(ecController.text.replaceAll(',', '.'));

    if (ph == null || ec == null || ph < 0 || ph > 14 || ec < 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Enter a valid pH (0–14) and EC value.'),
        ),
      );
      return;
    }

    final condition = ph < 5.5
        ? 'Acidic soil'
        : ph > 7.5
        ? 'Alkaline soil'
        : 'pH within the general reference range';

    final record = AnalysisRecord(
      ph: ph,
      ec: ec,
      soilType: soilType,
      crop: crop,
      date: DateTime.now(),
      condition: condition,
    );

    widget.onSave(record);

    setState(() {
      result = record;
    });
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        const Text(
          'Soil Analysis',
          style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        const Text(
          'Enter your measurements and soil information.',
          style: TextStyle(color: Colors.black54),
        ),
        const SizedBox(height: 24),
        inputLabel('Soil pH'),
        TextField(
          controller: phController,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: const InputDecoration(
            hintText: 'Example: 6.8',
            suffixText: 'pH',
            border: OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 20),
        inputLabel('Electrical Conductivity (EC)'),
        TextField(
          controller: ecController,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: const InputDecoration(
            hintText: 'Example: 1.2',
            suffixText: 'mS/cm',
            border: OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 20),
        inputLabel('Soil type'),
        DropdownButtonFormField<String>(
          value: soilType,
          decoration: const InputDecoration(border: OutlineInputBorder()),
          items: ['Sandy', 'Loamy', 'Clayey', 'Unknown']
              .map((value) => DropdownMenuItem(
            value: value,
            child: Text(value),
          ))
              .toList(),
          onChanged: (value) {
            if (value != null) setState(() => soilType = value);
          },
        ),
        const SizedBox(height: 20),
        inputLabel('Selected crop'),
        DropdownButtonFormField<String>(
          value: crop,
          decoration: const InputDecoration(border: OutlineInputBorder()),
          items: crops
              .map((value) => DropdownMenuItem(
            value: value,
            child: Text(value),
          ))
              .toList(),
          onChanged: (value) {
            if (value != null) setState(() => crop = value);
          },
        ),
        const SizedBox(height: 25),
        SizedBox(
          height: 52,
          child: FilledButton.icon(
            onPressed: analyze,
            icon: const Icon(Icons.analytics_outlined),
            label: const Text('Analyze soil'),
          ),
        ),
        if (result != null) ...[
          const SizedBox(height: 25),
          ReportCard(record: result!),
        ],
        const SizedBox(height: 20),
        const Text(
          'Demo mode: measurements are entered manually. No sensors or backend are connected.',
          style: TextStyle(color: Colors.black54, fontSize: 12),
        ),
      ],
    );
  }

  Widget inputLabel(String label) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 9),
      child: Text(
        label,
        style: const TextStyle(fontWeight: FontWeight.w600),
      ),
    );
  }
}

class ReportCard extends StatelessWidget {
  final AnalysisRecord record;

  const ReportCard({super.key, required this.record});

  @override
  Widget build(BuildContext context) {
    final ecStatus = record.ec > 4
        ? 'High EC: possible salinity concern'
        : record.ec > 2
        ? 'Moderate EC: check crop tolerance'
        : 'Lower EC reading';

    return Card(
      color: const Color(0xFFEAF1E7),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Analysis report',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            reportRow('pH', record.ph.toStringAsFixed(2)),
            reportRow('EC', '${record.ec.toStringAsFixed(2)} mS/cm'),
            reportRow('Soil type', record.soilType),
            reportRow('Selected crop', record.crop),
            const Divider(height: 25),
            const Text(
              'pH interpretation',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            Text(record.condition),
            const SizedBox(height: 12),
            const Text(
              'EC interpretation',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            Text(ecStatus),
            const SizedBox(height: 12),
            const Text(
              'Note: These are simplified demonstration rules, not a laboratory diagnosis or validated crop recommendation.',
              style: TextStyle(fontSize: 12, color: Colors.black54),
            ),
          ],
        ),
      ),
    );
  }

  Widget reportRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}

class HistoryPage extends StatelessWidget {
  final List<AnalysisRecord> history;

  const HistoryPage({super.key, required this.history});

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        const Text(
          'Analysis History',
          style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 20),
        if (history.isEmpty)
          const Card(
            child: Padding(
              padding: EdgeInsets.all(20),
              child: Text('No saved analyses yet.'),
            ),
          )
        else
          ...history.map(
                (record) => Card(
              child: ListTile(
                leading: const CircleAvatar(
                  child: Icon(Icons.science_outlined),
                ),
                title: Text(record.crop),
                subtitle: Text(
                  '${record.date.day}/${record.date.month}/${record.date.year} • ${record.condition}',
                ),
                trailing: Text('pH ${record.ph.toStringAsFixed(1)}'),
              ),
            ),
          ),
      ],
    );
  }
}

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: const [
        Text(
          'Settings',
          style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold),
        ),
        SizedBox(height: 20),
        ListTile(
          leading: Icon(Icons.info_outline),
          title: Text('About SoilSmart'),
          subtitle: Text('Soil analysis demonstration application'),
        ),
        ListTile(
          leading: Icon(Icons.developer_mode),
          title: Text('Application mode'),
          subtitle: Text('Demo mode – backend not connected'),
        ),
        ListTile(
          leading: Icon(Icons.memory),
          title: Text('Hardware'),
          subtitle: Text('ESP32 integration planned'),
        ),
      ],
    );
  }
}
