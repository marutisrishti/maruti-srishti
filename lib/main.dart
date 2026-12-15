import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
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

class WelcomePage extends StatefulWidget {
  const WelcomePage({super.key});
  @override
  State<WelcomePage> createState() => _WelcomePageState();
}

class _WelcomePageState extends State<WelcomePage> {
  final emailController = TextEditingController();
  final passwordController = TextEditingController();
  bool loading = false;
  bool hidePassword = true;
  String? message;

  @override
  void dispose() {
    emailController.dispose();
    passwordController.dispose();
    super.dispose();
  }

  Future<void> resetPassword() async {
    final email = emailController.text.trim();
    if (email.isEmpty) {
      setState(() => message = 'Enter your account email first.');
      return;
    }
    setState(() { loading = true; message = null; });
    try {
      await FirebaseAuth.instance.sendPasswordResetEmail(email: email);
      setState(() => message = 'If an account exists for this email, a password-reset link has been sent. Check your inbox and spam folder.');
    } on FirebaseAuthException catch (e) {
      setState(() => message = switch (e.code) {
        'invalid-email' => 'Please enter a valid email address.',
        'too-many-requests' => 'Too many attempts. Please try again later.',
        _ => 'Could not send the reset email. Please check the email address and try again.',
      });
    } catch (_) {
      setState(() => message = 'Could not send the reset email. Please try again later.');
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> signIn() async {
    final email = emailController.text.trim();
    final password = passwordController.text;
    if (email.isEmpty || password.isEmpty) {
      setState(() => message = 'Enter your email and password.');
      return;
    }
    setState(() { loading = true; message = null; });
    try {
      final credential = await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: email,
        password: password,
      );
      final user = credential.user;
      if (user == null) throw Exception('Sign-in could not be completed.');

      final profile = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .get(const GetOptions(source: Source.server));
      final profileData = profile.data();
      final role = profileData?['role'];
      final rawActive = profileData?['active'];
      final active = rawActive == true;

      if (!profile.exists || !active || (role != 'admin' && role != 'resident')) {
        final diagnostic = !profile.exists
            ? 'Profile document not found in users collection.'
            : 'Profile found. role=${role ?? 'missing'}; active value=${rawActive ?? 'missing'}; active data type=${rawActive.runtimeType}; fields returned=${profileData?.keys.toList() ?? []}; Firebase project=${Firebase.app().options.projectId}.';
        await FirebaseAuth.instance.signOut();
        setState(() {
          message = 'Account verification failed: $diagnostic Please ask the authorised society administrator to check the users document.';
          loading = false;
        });
        return;
      }

      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => AuthenticatedHomePage(
            role: role as String,
            email: user.email ?? email,
            uid: user.uid,
          ),
        ),
      );
    } on FirebaseAuthException catch (e) {
      setState(() => message = switch (e.code) {
        'invalid-email' => 'Please enter a valid email address.',
        'user-disabled' => 'This account has been disabled. Contact the administrator.',
        'user-not-found' || 'wrong-password' || 'invalid-credential' => 'Email or password is incorrect.',
        'too-many-requests' => 'Too many attempts. Please try again later.',
        _ => 'Sign-in failed. Please check your connection and try again.',
      });
    } catch (_) {
      setState(() => message = 'Could not verify your account. Please try again later.');
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Maruti Srishti')),
    body: Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const CircleAvatar(
                radius: 42,
                backgroundColor: navy,
                child: Icon(Icons.apartment, color: Colors.white, size: 46),
              ),
              const SizedBox(height: 16),
              const Text('MARUTI SRISHTI', style: TextStyle(
                fontSize: 25, fontWeight: FontWeight.w800, color: navy,
              )),
              const Text('Society Maintenance Management'),
              const SizedBox(height: 28),
              TextField(
                controller: emailController,
                keyboardType: TextInputType.emailAddress,
                autocorrect: false,
                decoration: const InputDecoration(
                  labelText: 'Email address',
                  prefixIcon: Icon(Icons.email_outlined),
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: passwordController,
                obscureText: hidePassword,
                onSubmitted: (_) => loading ? null : signIn(),
                decoration: InputDecoration(
                  labelText: 'Password',
                  prefixIcon: const Icon(Icons.lock_outline),
                  border: const OutlineInputBorder(),
                  suffixIcon: IconButton(
                    onPressed: () => setState(() => hidePassword = !hidePassword),
                    icon: Icon(hidePassword ? Icons.visibility : Icons.visibility_off),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              if (message != null) ...[
                Text(message!, textAlign: TextAlign.center,
                  style: const TextStyle(color: red)),
                const SizedBox(height: 12),
              ],
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: loading ? null : resetPassword,
                  child: const Text('Forgot password?'),
                ),
              ),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: loading ? null : signIn,
                  icon: loading
                    ? const SizedBox(width: 18, height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2))
                    : const Icon(Icons.login),
                  label: Text(loading ? 'Signing in...' : 'Secure sign in'),
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'Accounts are created and activated by the authorised society administrator. Self-registration is disabled.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.black54, fontSize: 12),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class AuthenticatedHomePage extends StatelessWidget {
  const AuthenticatedHomePage({
    super.key,
    required this.role,
    required this.email,
    required this.uid,
  });
  final String role;
  final String email;
  final String uid;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Maruti Srishti'),
      actions: [
        IconButton(
          tooltip: 'Sign out',
          onPressed: () async {
            await FirebaseAuth.instance.signOut();
            if (context.mounted) {
              Navigator.pushAndRemoveUntil(
                context,
                MaterialPageRoute(builder: (_) => const WelcomePage()),
                (_) => false,
              );
            }
          },
          icon: const Icon(Icons.logout),
        ),
      ],
    ),
    body: MembersManagementPage(role: role, uid: uid, email: email),
  );
}

class MembersManagementPage extends StatefulWidget {
  const MembersManagementPage({
    super.key,
    required this.role,
    required this.uid,
    required this.email,
  });
  final String role;
  final String uid;
  final String email;

  @override
  State<MembersManagementPage> createState() => _MembersManagementPageState();
}

class _MembersManagementPageState extends State<MembersManagementPage> {
  bool get isAdmin => widget.role == 'admin';

  String? validateFlatId(String value) {
    final flat = value.trim();
    if (flat.isEmpty) return 'Enter a flat number.';
    if (!RegExp(r'^[A-Za-z0-9-]{1,20}$').hasMatch(flat)) {
      return 'Use only letters, numbers and hyphens (up to 20 characters).';
    }
    return null;
  }

  Future<void> showMemberForm({String? existingFlat, Map<String, dynamic>? existing}) async {
    final flatController = TextEditingController(text: existingFlat ?? '');
    final nameController = TextEditingController(text: existing?['name'] as String? ?? '');
    bool active = existing?['active'] as bool? ?? true;
    String? errorText;

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(existing == null ? 'Add flat / resident' : 'Edit resident'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: flatController,
                  enabled: existing == null,
                  textCapitalization: TextCapitalization.characters,
                  decoration: const InputDecoration(
                    labelText: 'Flat number (example: A-101)',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: nameController,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(
                    labelText: 'Resident name',
                    border: OutlineInputBorder(),
                  ),
                ),
                if (existing != null)
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Active flat'),
                    value: active,
                    onChanged: (value) => setDialogState(() => active = value),
                  ),
                if (errorText != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(errorText!, style: const TextStyle(color: red)),
                  ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () async {
                final flatId = flatController.text.trim().toUpperCase();
                final flatError = validateFlatId(flatId);
                final name = nameController.text.trim();
                if (flatError != null || name.isEmpty) {
                  setDialogState(() => errorText = flatError ?? 'Enter the resident name.');
                  return;
                }
                try {
                  final ref = FirebaseFirestore.instance.collection('members').doc(flatId);
                  final now = FieldValue.serverTimestamp();
                  if (existing == null) {
                    await ref.set({
                      'flatId': flatId,
                      'name': name,
                      'active': true,
                      'createdAt': now,
                      'updatedAt': now,
                    });
                  } else {
                    await ref.update({
                      'name': name,
                      'active': active,
                      'updatedAt': now,
                    });
                  }
                  if (dialogContext.mounted) Navigator.pop(dialogContext);
                } on FirebaseException catch (e) {
                  setDialogState(() => errorText = e.code == 'permission-denied'
                      ? 'Permission denied. Ask the authorised administrator to check access.'
                      : 'Could not save this record. Please try again.');
                } catch (_) {
                  setDialogState(() => errorText = 'Could not save this record. Please try again.');
                }
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
    flatController.dispose();
    nameController.dispose();
  }

  Widget memberCard(String flatId, Map<String, dynamic> member, {required bool admin}) {
    final name = member['name'] is String ? member['name'] as String : 'Name not set';
    final active = member['active'] == true;
    return Card(
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: active ? navy : Colors.black26,
          child: const Icon(Icons.apartment, color: Colors.white),
        ),
        title: Text(name),
        subtitle: Text('Flat ' + flatId + ' • ' + (active ? 'Active' : 'Inactive')),
        trailing: admin
            ? IconButton(
                tooltip: 'Edit resident',
                icon: const Icon(Icons.edit_outlined),
                onPressed: () => showMemberForm(existingFlat: flatId, existing: member),
              )
            : null,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (isAdmin) {
      return Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Row(
              children: [
                const Expanded(
                  child: Text('Members & Flats', style: TextStyle(fontSize: 21, fontWeight: FontWeight.bold)),
                ),
                FilledButton.icon(
                  onPressed: () => showMemberForm(),
                  icon: const Icon(Icons.add),
                  label: const Text('Add'),
                ),
              ],
            ),
          ),
          Expanded(
            child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: FirebaseFirestore.instance.collection('members').orderBy('flatId').snapshots(),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return const Center(child: Padding(
                    padding: EdgeInsets.all(24),
                    child: Text('Could not load members. Check your internet connection and Firestore permissions.'),
                  ));
                }
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                final docs = snapshot.data?.docs ?? [];
                if (docs.isEmpty) {
                  return const Center(child: Text('No flats added yet. Tap Add to create the first record.'));
                }
                return ListView.builder(
                  padding: const EdgeInsets.fromLTRB(12, 4, 12, 20),
                  itemCount: docs.length,
                  itemBuilder: (context, index) {
                    final doc = docs[index];
                    return memberCard(doc.id, doc.data(), admin: true);
                  },
                );
              },
            ),
          ),
        ],
      );
    }

    return FutureBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      future: FirebaseFirestore.instance.collection('users').doc(widget.uid).get(),
      builder: (context, profileSnapshot) {
        if (profileSnapshot.hasError) {
          return const Center(child: Text('Could not load your resident profile. Please contact the society administrator.'));
        }
        if (!profileSnapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final flatId = profileSnapshot.data?.data()?['flatId'];
        if (flatId is! String || flatId.isEmpty) {
          return const Center(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: Text('Your account is not linked to a flat yet. Please contact the authorised society administrator.'),
            ),
          );
        }
        return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
          stream: FirebaseFirestore.instance.collection('members').doc(flatId).snapshots(),
          builder: (context, memberSnapshot) {
            if (memberSnapshot.hasError) {
              return const Center(child: Text('Could not load your flat details. Please contact the society administrator.'));
            }
            if (!memberSnapshot.hasData) {
              return const Center(child: CircularProgressIndicator());
            }
            if (!memberSnapshot.data!.exists) {
              return const Center(child: Text('Your flat record has not been created yet.'));
            }
            final member = memberSnapshot.data!.data()!;
            if (member['active'] != true) {
              return const Center(child: Text('This flat is inactive. Please contact the society administrator.'));
            }
            return ListView(
              padding: const EdgeInsets.all(16),
              children: [
                const Text('My Flat', style: TextStyle(fontSize: 21, fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                memberCard(flatId, member, admin: false),
                const SizedBox(height: 12),
                Text('Signed in as ' + widget.email, style: const TextStyle(color: Colors.black54)),
              ],
            );
          },
        );
      },
    );
  }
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
