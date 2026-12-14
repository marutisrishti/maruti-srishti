import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  String? firebaseError;
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
  } catch (error) {
    firebaseError = error.toString();
  }
  runApp(MarutiSrishtiApp(firebaseError: firebaseError));
}

const navy = Color(0xFF173B63);
const green = Color(0xFF23845B);
const orange = Color(0xFFE28A32);
const red = Color(0xFFC94B4B);

class MarutiSrishtiApp extends StatelessWidget {
  const MarutiSrishtiApp({super.key, this.firebaseError});
  final String? firebaseError;
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Maruti Srishti',
    debugShowCheckedModeBanner: false,
    theme: ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(seedColor: navy),
      scaffoldBackgroundColor: const Color(0xFFF3F6FA),
      appBarTheme: const AppBarTheme(backgroundColor: navy, foregroundColor: Colors.white),
      cardTheme: const CardThemeData(color: Colors.white, elevation: 1),
    ),
    home: firebaseError == null ? const WelcomePage() : FirebaseConnectionErrorPage(error: firebaseError!),
  );
}

String rupees(int value) => '₹${value.toString().replaceAllMapped(RegExp(r'(\d)(?=(\d{3})+(?!\d))'), (m) => '${m[1]},')}';

class Member {
  Member(this.flat, this.name);
  final String flat;
  final String name;
}
class Payment {
  Payment(this.flat, this.month, this.amount, this.mode);
  final String flat, month, mode;
  final int amount;
}
class Expense {
  Expense(this.title, this.category, this.amount);
  final String title, category;
  final int amount;
}
class VisitorRequest {
  VisitorRequest(this.id, this.visitorName, this.flat, this.purpose, this.status);
  final int id;
  final String visitorName, flat, purpose;
  String status;
}

class DemoData extends ChangeNotifier {
  final int monthlyFee = 1500;
  int opening = 10000;
  final members = <Member>[
    Member('A-101', 'Amit Kumar'), Member('A-102', 'Neha Singh'),
    Member('A-103', 'Ravi Sharma'), Member('A-104', 'Pooja Verma'),
    Member('B-201', 'Sanjay Gupta'),
  ];
  final payments = <Payment>[
    Payment('A-101', monthNow, 1500, 'Online'),
    Payment('A-103', monthNow, 1500, 'Cash'),
    Payment('B-201', monthNow, 1500, 'Online'),
  ];
  final expenses = <Expense>[
    Expense('Security salary', 'Salary', 5000),
    Expense('Common electricity', 'Electricity', 1800),
  ];
  int nextVisitorId = 2;
  final visitors = <VisitorRequest>[
    VisitorRequest(1, 'Demo visitor', 'A-102', 'Personal visit', 'Pending'),
  ];
  static String get monthNow {
    final d = DateTime.now();
    const months = ['January','February','March','April','May','June','July','August','September','October','November','December'];
    return '${months[d.month - 1]} ${d.year}';
  }
  int get income => payments.fold(0, (a, p) => a + p.amount);
  int get spent => expenses.fold(0, (a, e) => a + e.amount);
  int get balance => opening + income - spent;
  int get pending => (members.length * monthlyFee - payments.where((p) => p.month == monthNow).fold(0, (a,p) => a+p.amount)).clamp(0, 1 << 30).toInt();
  bool paid(String flat) => payments.any((p) => p.flat == flat && p.month == monthNow);
  void notify() => notifyListeners();
}
final data = DemoData();


class FirebaseConnectionErrorPage extends StatelessWidget {
  const FirebaseConnectionErrorPage({super.key, required this.error});
  final String error;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Maruti Srishti')),
    body: Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.cloud_off, size: 56, color: red),
            const SizedBox(height: 16),
            const Text(
              'Firebase connection could not be started',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
            SelectableText(error, textAlign: TextAlign.center),
            const SizedBox(height: 12),
            const Text(
              'Demo records are still local to this app and have not been uploaded.',
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    ),
  );
}

class WelcomePage extends StatelessWidget {
  const WelcomePage({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Maruti Srishti')),
    body: Center(child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        const CircleAvatar(radius: 44, backgroundColor: navy, child: Icon(Icons.apartment, color: Colors.white, size: 48)),
        const SizedBox(height: 18),
        const Text('MARUTI SRISHTI', style: TextStyle(fontSize: 25, fontWeight: FontWeight.w800, color: navy)),
        const Text('Society Maintenance Management'),
        const SizedBox(height: 30),
        const Text('Firebase initialized • Demo records only', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        const SizedBox(height: 14),
        SizedBox(width: double.infinity, child: FilledButton.icon(
          icon: const Icon(Icons.admin_panel_settings), label: const Text('Continue as Admin'),
          onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const MainPage(admin: true))),
        )),
        const SizedBox(height: 10),
        SizedBox(width: double.infinity, child: OutlinedButton.icon(
          icon: const Icon(Icons.person), label: const Text('Continue as Resident'),
          onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const MainPage(admin: false))),
        )),
        const SizedBox(height: 20),
        const Text('DEMO ONLY • Sample data • Not connected to a server', textAlign: TextAlign.center, style: TextStyle(color: Colors.grey, fontSize: 12)),
      ]),
    )),
  );
}

class MainPage extends StatefulWidget {
  const MainPage({super.key, required this.admin});
  final bool admin;
  @override
  State<MainPage> createState() => _MainPageState();
}
class _MainPageState extends State<MainPage> {
  int tab = 0;
  @override
  Widget build(BuildContext context) {
    final labels = widget.admin ? ['Overview','Members','Payments','Expenses','Visitors'] : ['Overview','My dues','Accounts','Visitors'];
    return AnimatedBuilder(
      animation: data,
      builder: (context, _) => Scaffold(
        appBar: AppBar(title: Text('Maruti Srishti • ${labels[tab]}'), actions: [
          IconButton(tooltip: 'Exit demo', onPressed: () => Navigator.pop(context), icon: const Icon(Icons.logout)),
        ]),
        body: IndexedStack(index: tab, children: widget.admin
          ? [overview(), membersPage(), paymentsPage(), expensesPage(), visitorsPage()]
          : [overview(), duesPage(), accountsPage(), residentVisitorsPage()]),
        bottomNavigationBar: NavigationBar(
          selectedIndex: tab,
          onDestinationSelected: (v) => setState(() => tab = v),
          destinations: labels.map((s) => NavigationDestination(icon: Icon(_icon(s)), label: s)).toList(),
        ),
      ),
    );
  }
  IconData _icon(String s) => switch (s) {
    'Overview' => Icons.dashboard_outlined, 'Members' => Icons.groups_outlined,
    'Payments' => Icons.payments_outlined, 'Expenses' => Icons.receipt_long_outlined,
    'My dues' => Icons.payment_outlined, 'Visitors' => Icons.directions_walk, _ => Icons.account_balance_outlined,
  };
  Widget overview() => ListView(padding: const EdgeInsets.all(16), children: [
    Text('Society overview • ${DemoData.monthNow}', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
    const SizedBox(height: 14),
    GridView.count(shrinkWrap: true, physics: const NeverScrollableScrollPhysics(), crossAxisCount: 2, childAspectRatio: 1.45, crossAxisSpacing: 10, mainAxisSpacing: 10, children: [
      metric('Collected', rupees(data.income), green, Icons.savings),
      metric('Pending', rupees(data.pending), orange, Icons.pending_actions),
      metric('Expenses', rupees(data.spent), red, Icons.receipt_long),
      metric('Available balance', rupees(data.balance), navy, Icons.account_balance_wallet),
    ]),
    const SizedBox(height: 18),
    info('Total flats / members', '${data.members.length}'),
    info('Monthly maintenance per flat', rupees(data.monthlyFee)),
    const Padding(padding: EdgeInsets.all(8), child: Text('This preview uses sample records stored only on this device session.')),
  ]);
  Widget membersPage() => ListView(padding: const EdgeInsets.all(16), children: [
    Row(children: [const Expanded(child: Text('Members', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold))), FilledButton.icon(onPressed: addMember, icon: const Icon(Icons.add), label: const Text('Add'))]),
    ...data.members.map((m) => Card(child: ListTile(leading: const CircleAvatar(child: Icon(Icons.person)), title: Text(m.name), subtitle: Text(m.flat), trailing: Icon(data.paid(m.flat) ? Icons.check_circle : Icons.pending, color: data.paid(m.flat) ? green : orange)))),
  ]);
  Widget paymentsPage() => ListView(padding: const EdgeInsets.all(16), children: [
    Row(children: [const Expanded(child: Text('Maintenance payments', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold))), FilledButton.icon(onPressed: addPayment, icon: const Icon(Icons.add), label: const Text('Record'))]),
    info('Monthly charge', rupees(data.monthlyFee)), info('Collected', rupees(data.income)), info('Pending', rupees(data.pending)),
    ...data.payments.reversed.map((p) => Card(child: ListTile(leading: const Icon(Icons.receipt, color: green), title: Text('${p.flat} • ${rupees(p.amount)}'), subtitle: Text('${p.month} • ${p.mode}')))),
  ]);
  Widget expensesPage() => ListView(padding: const EdgeInsets.all(16), children: [
    Row(children: [const Expanded(child: Text('Society expenses', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold))), FilledButton.icon(onPressed: addExpense, icon: const Icon(Icons.add), label: const Text('Add'))]),
    info('Total expenses', rupees(data.spent)),
    ...data.expenses.reversed.map((e) => Card(child: ListTile(leading: const Icon(Icons.receipt_long, color: red), title: Text(e.title), subtitle: Text(e.category), trailing: Text(rupees(e.amount))))),
  ]);
  Widget visitorsPage() => ListView(padding: const EdgeInsets.all(16), children: [
    Row(children: [const Expanded(child: Text('Visitor requests', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold))), FilledButton.icon(onPressed: addVisitor, icon: const Icon(Icons.add), label: const Text('New entry'))]),
    const Padding(padding: EdgeInsets.symmetric(vertical: 8), child: Text('Security/admin records the visitor and selects the flat being visited. The resident must approve before entry.')),
    ...data.visitors.reversed.map((v) => Card(child: ListTile(
      leading: Icon(v.status == 'Approved' ? Icons.check_circle : v.status == 'Rejected' ? Icons.cancel : Icons.hourglass_top, color: v.status == 'Approved' ? green : v.status == 'Rejected' ? red : orange),
      title: Text(v.visitorName), subtitle: Text('Visiting flat ${v.flat} • ${v.purpose}'), trailing: Text(v.status, style: TextStyle(fontWeight: FontWeight.bold, color: v.status == 'Approved' ? green : v.status == 'Rejected' ? red : orange)),
    ))),
  ]);
  Widget residentVisitorsPage() {
    const residentFlat = 'A-102';
    final requests = data.visitors.where((v) => v.flat == residentFlat).toList().reversed;
    return ListView(padding: const EdgeInsets.all(16), children: [
      const Text('Visitor permission', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
      const SizedBox(height: 6),
      const Text('Demo resident flat: A-102. Approve or reject visitors who request entry to your flat.'),
      ...requests.map((v) => Card(child: ListTile(
        leading: const Icon(Icons.person_pin_circle, color: navy),
        title: Text(v.visitorName), subtitle: Text('Purpose: ${v.purpose} • Flat: ${v.flat}'),
        trailing: v.status == 'Pending' ? Wrap(children: [
          IconButton(tooltip: 'Approve', onPressed: () { v.status = 'Approved'; data.notify(); }, icon: const Icon(Icons.check_circle, color: green)),
          IconButton(tooltip: 'Reject', onPressed: () { v.status = 'Rejected'; data.notify(); }, icon: const Icon(Icons.cancel, color: red)),
        ]) : Text(v.status, style: TextStyle(fontWeight: FontWeight.bold, color: v.status == 'Approved' ? green : red)),
      ))),
      if (requests.isEmpty) const Padding(padding: EdgeInsets.only(top: 20), child: Text('No visitor requests for your flat.')),
      const Padding(padding: EdgeInsets.only(top: 12), child: Text('In the live version, security will see an approved/rejected result only after the resident responds.')),
    ]);
  }
  Future<void> addVisitor() async {
    final visitor = TextEditingController();
    final purpose = TextEditingController();
    String? flat = data.members.isEmpty ? null : data.members.first.flat;
    await showDialog(context: context, builder: (_) => StatefulBuilder(builder: (context, setLocal) => AlertDialog(
      title: const Text('New visitor entry'),
      content: Column(mainAxisSize: MainAxisSize.min, children: [
        TextField(controller: visitor, decoration: const InputDecoration(labelText: 'Visitor name')),
        DropdownButtonFormField<String>(value: flat, decoration: const InputDecoration(labelText: 'Whom are they visiting?'), items: data.members.map((m) => DropdownMenuItem(value: m.flat, child: Text('${m.flat} • ${m.name}'))).toList(), onChanged: (v) => setLocal(() => flat = v)),
        TextField(controller: purpose, decoration: const InputDecoration(labelText: 'Purpose of visit')),
      ]),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
        FilledButton(onPressed: () { if (visitor.text.trim().isEmpty || purpose.text.trim().isEmpty || flat == null) return; data.visitors.add(VisitorRequest(data.nextVisitorId++, visitor.text.trim(), flat!, purpose.text.trim(), 'Pending')); data.notify(); Navigator.pop(context); }, child: const Text('Send for permission')),
      ],
    )));
    visitor.dispose(); purpose.dispose();
  }
  Widget duesPage() {
    const flat = 'A-102';
    final isPaid = data.paid(flat);
    return ListView(padding: const EdgeInsets.all(16), children: [
      const Text('My maintenance', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
      info('Demo flat', flat), info('Month', DemoData.monthNow),
      info('Monthly charge', rupees(data.monthlyFee)),
      info('Payment status', isPaid ? 'Paid' : 'Pending'),
      info('Amount due', isPaid ? '₹0' : rupees(data.monthlyFee)),
      const Text('Demo resident only. Real resident accounts require secure individual login.'),
    ]);
  }
  Widget accountsPage() => ListView(padding: const EdgeInsets.all(16), children: [
    const Text('Society accounts', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
    info('Opening balance', rupees(data.opening)), info('Maintenance collected', rupees(data.income)),
    info('Expenses', rupees(data.spent)), info('Available balance', rupees(data.balance)),
  ]);
  Widget metric(String title, String value, Color color, IconData icon) => Card(child: Padding(padding: const EdgeInsets.all(14), child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [Icon(icon, color: color), Text(value, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)), Text(title, style: const TextStyle(color: Colors.black54))])));
  Widget info(String title, String value) => Card(child: ListTile(title: Text(title), trailing: Text(value, style: const TextStyle(fontWeight: FontWeight.bold, color: navy))));
  Future<void> addMember() async {
    final flat = TextEditingController(), name = TextEditingController();
    await showDialog(context: context, builder: (_) => AlertDialog(title: const Text('Add member'), content: Column(mainAxisSize: MainAxisSize.min, children: [TextField(controller: flat, decoration: const InputDecoration(labelText: 'Flat number')), TextField(controller: name, decoration: const InputDecoration(labelText: 'Resident name'))]), actions: [
      TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
      FilledButton(onPressed: () { if (flat.text.trim().isEmpty || name.text.trim().isEmpty) return; if (data.members.any((m) => m.flat.toLowerCase() == flat.text.trim().toLowerCase())) return; data.members.add(Member(flat.text.trim(), name.text.trim())); data.notify(); Navigator.pop(context); }, child: const Text('Save')),
    ]));
    flat.dispose(); name.dispose();
  }
  Future<void> addPayment() async {
    String? flat = data.members.isEmpty ? null : data.members.first.flat;
    String mode = 'Online'; final amount = TextEditingController(text: '${data.monthlyFee}');
    await showDialog(context: context, builder: (_) => StatefulBuilder(builder: (context, setLocal) => AlertDialog(title: const Text('Record payment'), content: Column(mainAxisSize: MainAxisSize.min, children: [
      DropdownButtonFormField<String>(value: flat, items: data.members.map((m) => DropdownMenuItem(value: m.flat, child: Text(m.flat))).toList(), onChanged: (v) => setLocal(() => flat = v)),
      TextField(controller: amount, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Amount (₹)')),
      DropdownButtonFormField<String>(value: mode, items: const [DropdownMenuItem(value: 'Online', child: Text('Online')), DropdownMenuItem(value: 'Cash', child: Text('Cash'))], onChanged: (v) => setLocal(() => mode = v ?? 'Online')),
    ]), actions: [
      TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
      FilledButton(onPressed: () { final n = int.tryParse(amount.text); if (flat == null || n == null || n <= 0 || data.paid(flat!)) return; data.payments.add(Payment(flat!, DemoData.monthNow, n, mode)); data.notify(); Navigator.pop(context); }, child: const Text('Save')),
    ])));
    amount.dispose();
  }
  Future<void> addExpense() async {
    final title = TextEditingController(), amount = TextEditingController();
    String category = 'Maintenance';
    await showDialog(context: context, builder: (_) => StatefulBuilder(builder: (context, setLocal) => AlertDialog(title: const Text('Add expense'), content: Column(mainAxisSize: MainAxisSize.min, children: [
      TextField(controller: title, decoration: const InputDecoration(labelText: 'Expense title')),
      TextField(controller: amount, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Amount (₹)')),
      DropdownButtonFormField<String>(value: category, items: ['Maintenance','Salary','Electricity','Water','Security','Cleaning','Repair','Other'].map((s) => DropdownMenuItem(value: s, child: Text(s))).toList(), onChanged: (v) => setLocal(() => category = v ?? 'Other')),
    ]), actions: [
      TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
      FilledButton(onPressed: () { final n = int.tryParse(amount.text); if (title.text.trim().isEmpty || n == null || n <= 0) return; data.expenses.add(Expense(title.text.trim(), category, n)); data.notify(); Navigator.pop(context); }, child: const Text('Save')),
    ])));
    title.dispose(); amount.dispose();
  }
}
