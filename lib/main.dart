import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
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
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: null,
                  icon: const Icon(Icons.person_add_alt_1),
                  label: const Text('Resident registration temporarily unavailable'),
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                'Please contact the authorised society administrator to receive a manually created resident account.',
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


class ResidentRegistrationPage extends StatefulWidget {
  const ResidentRegistrationPage({super.key});
  @override
  State<ResidentRegistrationPage> createState() => _ResidentRegistrationPageState();
}

class _ResidentRegistrationPageState extends State<ResidentRegistrationPage> {
  final name = TextEditingController();
  final flat = TextEditingController();
  final email = TextEditingController();
  final password = TextEditingController();
  final invitation = TextEditingController();
  bool busy = false;
  bool hidePassword = true;
  bool emailSent = false;
  String? message;
  bool success = false;

  @override
  void dispose() {
    name.dispose(); flat.dispose(); email.dispose();
    password.dispose(); invitation.dispose();
    super.dispose();
  }

  Future<void> createAccount() async {
    if (name.text.trim().length < 2 ||
        flat.text.trim().isEmpty ||
        email.text.trim().isEmpty ||
        password.text.length < 6 ||
        invitation.text.trim().isEmpty) {
      setState(() => message = 'Please complete every field. Password must be at least 6 characters.');
      return;
    }
    setState(() { busy = true; message = null; });
    try {
      final credential = await FirebaseAuth.instance.createUserWithEmailAndPassword(
        email: email.text.trim(),
        password: password.text,
      );
      await credential.user!.sendEmailVerification();
      if (!mounted) return;
      setState(() {
        emailSent = true;
        message = 'Verification email sent. Open the link in your email, return here, then tap Verify & activate.';
      });
    } on FirebaseAuthException catch (e) {
      setState(() => message = switch (e.code) {
        'email-already-in-use' => 'This email already has an account. Please sign in instead.',
        'invalid-email' => 'Enter a valid email address.',
        'weak-password' => 'Choose a stronger password with at least 6 characters.',
        'too-many-requests' => 'Too many attempts. Please try again later.',
        _ => 'Could not create the account. Please check your details and try again.',
      });
    } catch (_) {
      setState(() => message = 'Could not start registration. Please try again later.');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> activateAccount() async {
    setState(() { busy = true; message = null; });
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) throw Exception('Registration session expired. Please start again.');
      await user.reload();
      final refreshedUser = FirebaseAuth.instance.currentUser;
      if (refreshedUser == null || !refreshedUser.emailVerified) {
        setState(() => message = 'Email is not verified yet. Open the verification link first.');
        return;
      }
      await refreshedUser.getIdToken(true);
      final callable = FirebaseFunctions.instanceFor(region: 'asia-south1')
          .httpsCallable('activateVerifiedResident');
      await callable.call({
        'name': name.text.trim(),
        'invitationCode': invitation.text.trim().toUpperCase(),
      });
      await FirebaseAuth.instance.signOut();
      if (!mounted) return;
      setState(() {
        success = true;
        message = 'Registration complete. Your account is active. You can now sign in.';
      });
    } on FirebaseFunctionsException catch (e) {
      setState(() => message = switch (e.code) {
        'not-found' => 'Invitation code is invalid. Please check with the society administrator.',
        'failed-precondition' => e.message ?? 'Please verify your email and check that the invitation is valid.',
        'already-exists' => 'This account or flat is already registered. Contact the society administrator.',
        'permission-denied' => 'Registration security check is not configured or access was denied. Please contact the administrator.',
        'unauthenticated' => 'Please sign in again and retry.',
        _ => 'Could not activate the account. Please try again later.',
      });
    } catch (_) {
      setState(() => message = 'Could not verify or activate your account. Please try again.');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> resendVerification() async {
    setState(() { busy = true; message = null; });
    try {
      await FirebaseAuth.instance.currentUser?.sendEmailVerification();
      setState(() => message = 'A new verification email has been sent.');
    } catch (_) {
      setState(() => message = 'Could not resend the email. Please try again later.');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Resident registration')),
    body: Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Icon(Icons.apartment, color: navy, size: 48),
              const SizedBox(height: 8),
              const Text('Create resident account',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              const Text(
                'Use the one-time invitation code issued by the authorised society administrator for your flat.',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 20),
              if (!emailSent) ...[
                TextField(controller: name, textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(labelText: 'Full name', border: OutlineInputBorder())),
                const SizedBox(height: 12),
                TextField(controller: flat, textCapitalization: TextCapitalization.characters,
                  decoration: const InputDecoration(labelText: 'Flat number (for reference)', border: OutlineInputBorder())),
                const SizedBox(height: 12),
                TextField(controller: email, keyboardType: TextInputType.emailAddress, autocorrect: false,
                  decoration: const InputDecoration(labelText: 'Email address', border: OutlineInputBorder())),
                const SizedBox(height: 12),
                TextField(controller: password, obscureText: hidePassword,
                  decoration: InputDecoration(labelText: 'Create password', border: const OutlineInputBorder(),
                    suffixIcon: IconButton(
                      onPressed: () => setState(() => hidePassword = !hidePassword),
                      icon: Icon(hidePassword ? Icons.visibility : Icons.visibility_off)))),
                const SizedBox(height: 12),
                TextField(controller: invitation, textCapitalization: TextCapitalization.characters,
                  decoration: const InputDecoration(labelText: 'Invitation code', border: OutlineInputBorder())),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: busy ? null : createAccount,
                  child: Text(busy ? 'Please wait...' : 'Create account & send verification email'),
                ),
              ] else ...[
                const Card(child: Padding(
                  padding: EdgeInsets.all(16),
                  child: Text('1. Open the verification email.\n2. Tap its verification link.\n3. Return to this screen and activate your account.'),
                )),
                OutlinedButton(
                  onPressed: busy ? null : resendVerification,
                  child: const Text('Resend verification email'),
                ),
                const SizedBox(height: 8),
                FilledButton(
                  onPressed: busy ? null : activateAccount,
                  child: Text(busy ? 'Checking...' : 'Verify & activate account'),
                ),
              ],
              if (message != null) ...[
                const SizedBox(height: 16),
                Text(message!, textAlign: TextAlign.center,
                  style: TextStyle(color: success ? green : red)),
              ],
              if (success) TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Return to sign in'),
              ),
              const SizedBox(height: 12),
              const Text(
                'The flat is assigned by the invitation code. Registration does not grant administrator access.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12, color: Colors.black54),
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
          tooltip: 'Maintenance',
          icon: const Icon(Icons.payments_outlined),
          onPressed: () => Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => MaintenancePage(
                role: role,
                uid: uid,
              ),
            ),
          ),
        ),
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

  Future<void> generateInvitation() async {
    final flatController = TextEditingController();
    String? errorText;
    bool busy = false;
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Generate resident invitation'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Enter the flat number. The code is single-use and expires after 7 days.'),
              const SizedBox(height: 12),
              TextField(
                controller: flatController,
                textCapitalization: TextCapitalization.characters,
                decoration: InputDecoration(
                  labelText: 'Flat number',
                  border: const OutlineInputBorder(),
                  errorText: errorText,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Only share the code privately with the intended resident.',
                style: TextStyle(fontSize: 12, color: Colors.black54),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: busy ? null : () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            FilledButton.icon(
              onPressed: busy ? null : () async {
                final flatId = flatController.text.trim().toUpperCase();
                if (validateFlatId(flatId) != null) {
                  setDialogState(() => errorText = 'Enter a valid flat number.');
                  return;
                }
                setDialogState(() { busy = true; errorText = null; });
                try {
                  final callable = FirebaseFunctions.instanceFor(region: 'asia-south1')
                      .httpsCallable('createResidentInvitation');
                  final result = await callable.call({'flatId': flatId});
                  final data = Map<String, dynamic>.from(result.data as Map);
                  final code = data['code'] as String;
                  if (!dialogContext.mounted) return;
                  Navigator.pop(dialogContext);
                  await showDialog<void>(
                    context: this.context,
                    builder: (codeContext) => AlertDialog(
                      title: const Text('Invitation code created'),
                      content: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          SelectableText(
                            code,
                            textAlign: TextAlign.center,
                            style: const TextStyle(fontSize: 19, fontWeight: FontWeight.bold, letterSpacing: 1.2),
                          ),
                          const SizedBox(height: 12),
                          const Text('Flat: ' + ' '),
                          Text(flatId, style: const TextStyle(fontWeight: FontWeight.bold)),
                          const SizedBox(height: 8),
                          const Text('Valid for 7 days. This code can be used once. It will not be shown again.'),
                        ],
                      ),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(codeContext),
                          child: const Text('Close'),
                        ),
                        FilledButton.icon(
                          onPressed: () {
                            Clipboard.setData(ClipboardData(text: code));
                            ScaffoldMessenger.of(this.context).showSnackBar(
                              const SnackBar(content: Text('Invitation code copied. Share it privately.')),
                            );
                          },
                          icon: const Icon(Icons.copy),
                          label: const Text('Copy code'),
                        ),
                      ],
                    ),
                  );
                } on FirebaseFunctionsException catch (e) {
                  setDialogState(() {
                    busy = false;
                    errorText = switch (e.code) {
                      'permission-denied' => 'Admin access or App Check is not configured. Contact the authorised app administrator.',
                      'not-found' => 'This flat is not active in Members & Flats.',
                      'failed-precondition' => e.message ?? 'This flat already has an active resident account.',
                      'unauthenticated' => 'Please sign in again.',
                      _ => 'Could not generate a code. Please try again later.',
                    };
                  });
                } catch (_) {
                  setDialogState(() {
                    busy = false;
                    errorText = 'Invitation service is unavailable. The backend must be deployed and App Check configured.';
                  });
                }
              },
              icon: busy
                  ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Icon(Icons.vpn_key_outlined),
              label: Text(busy ? 'Generating...' : 'Generate'),
            ),
          ],
        ),
      ),
    );
    flatController.dispose();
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
                OutlinedButton.icon(
                  onPressed: null,
                  icon: const Icon(Icons.vpn_key_outlined),
                  label: const Text('Invites unavailable'),
                ),
                const SizedBox(width: 8),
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


class MaintenancePage extends StatefulWidget {
  const MaintenancePage({super.key, required this.role, required this.uid});
  final String role;
  final String uid;

  @override
  State<MaintenancePage> createState() => _MaintenancePageState();
}

class _MaintenancePageState extends State<MaintenancePage> {
  final _db = FirebaseFirestore.instance;
  bool get isAdmin => widget.role == 'admin';

  String get _month {
    final now = DateTime.now();
    const names = ['January', 'February', 'March', 'April', 'May', 'June',
      'July', 'August', 'September', 'October', 'November', 'December'];
    return '${names[now.month - 1]} ${now.year}';
  }

  String _paymentId(String flatId, String month) =>
      '${flatId}_${month.replaceAll(' ', '_')}';

  Future<void> _setMonthlyFee() async {
    final controller = TextEditingController();
    final current = await _db.collection('societySummary').doc('maintenance').get();
    controller.text = (current.data()?['monthlyFee'] ?? '').toString();
    if (!mounted) { controller.dispose(); return; }
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Monthly maintenance amount'),
        content: TextField(
          controller: controller,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(prefixText: '₹ ', labelText: 'Amount per flat'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Cancel')),
          FilledButton(
            onPressed: () async {
              final amount = int.tryParse(controller.text.trim());
              if (amount == null || amount <= 0) return;
              await _db.collection('societySummary').doc('maintenance').set({
                'monthlyFee': amount,
                'updatedAt': FieldValue.serverTimestamp(),
                'updatedBy': widget.uid,
              }, SetOptions(merge: true));
              if (dialogContext.mounted) Navigator.pop(dialogContext);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
    controller.dispose();
  }

  Future<void> _recordCashPayment(int fee) async {
    final flatController = TextEditingController();
    final month = _month;
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Record cash payment'),
        content: TextField(
          controller: flatController,
          textCapitalization: TextCapitalization.characters,
          decoration: const InputDecoration(labelText: 'Flat number (e.g. A-101)'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Cancel')),
          FilledButton(
            onPressed: () async {
              final flatId = flatController.text.trim().toUpperCase();
              if (!RegExp(r'^[A-Z0-9-]{1,20}$').hasMatch(flatId)) return;
              final member = await _db.collection('members').doc(flatId).get();
              if (!member.exists || member.data()?['active'] != true) {
                if (dialogContext.mounted) {
                  ScaffoldMessenger.of(dialogContext).showSnackBar(
                    const SnackBar(content: Text('Active flat not found.')),
                  );
                }
                return;
              }
              final ref = _db.collection('payments').doc(_paymentId(flatId, month));
              try {
                await _db.runTransaction((tx) async {
                  final existing = await tx.get(ref);
                  if (existing.exists) {
                    throw Exception('Payment for this flat and month is already recorded.');
                  }
                  tx.set(ref, {
                    'flatId': flatId,
                    'month': month,
                    'amount': fee,
                    'mode': 'Cash',
                    'status': 'Paid',
                    'createdAt': FieldValue.serverTimestamp(),
                    'createdBy': widget.uid,
                  });
                });
                if (dialogContext.mounted) Navigator.pop(dialogContext);
              } catch (e) {
                if (dialogContext.mounted) {
                  ScaffoldMessenger.of(dialogContext).showSnackBar(
                    SnackBar(content: Text(e.toString().replaceFirst('Exception: ', ''))),
                  );
                }
              }
            },
            child: const Text('Save payment'),
          ),
        ],
      ),
    );
    flatController.dispose();
  }

  Widget _moneyCard(String title, String value, IconData icon) => Card(
    child: ListTile(leading: Icon(icon, color: navy), title: Text(title),
      trailing: Text(value, style: const TextStyle(fontWeight: FontWeight.bold))),
  );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Maintenance')),
      body: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
        stream: _db.collection('societySummary').doc('maintenance').snapshots(),
        builder: (context, settingsSnapshot) {
          if (settingsSnapshot.hasError) {
            return const Center(child: Text('Unable to load maintenance settings. Check Firestore permissions.'));
          }
          if (!settingsSnapshot.hasData) return const Center(child: CircularProgressIndicator());
          final feeValue = settingsSnapshot.data?.data()?['monthlyFee'];
          final fee = feeValue is num ? feeValue.toInt() : 0;
          if (isAdmin) {
            return ListView(
              padding: const EdgeInsets.all(16),
              children: [
                _moneyCard('Monthly charge per flat', fee > 0 ? rupees(fee) : 'Not set', Icons.currency_rupee),
                FilledButton.icon(
                  onPressed: _setMonthlyFee,
                  icon: const Icon(Icons.edit),
                  label: const Text('Set monthly amount'),
                ),
                const SizedBox(height: 8),
                FilledButton.icon(
                  onPressed: fee > 0 ? () => _recordCashPayment(fee) : null,
                  icon: const Icon(Icons.add_card),
                  label: const Text('Record cash payment'),
                ),
                const SizedBox(height: 16),
                const Text('Recent payment records', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                  stream: _db.collection('payments').orderBy('createdAt', descending: true).limit(100).snapshots(),
                  builder: (context, paymentsSnapshot) {
                    if (paymentsSnapshot.hasError) return const Text('Could not load payment records. Check Firestore permissions.');
                    if (!paymentsSnapshot.hasData) return const Padding(
                      padding: EdgeInsets.all(16), child: Center(child: CircularProgressIndicator()));
                    if (paymentsSnapshot.data!.docs.isEmpty) return const Padding(
                      padding: EdgeInsets.all(12), child: Text('No payments recorded yet.'));
                    return Column(children: paymentsSnapshot.data!.docs.map((doc) {
                      final p = doc.data();
                      final amount = (p['amount'] as num?)?.toInt() ?? 0;
                      return Card(child: ListTile(
                        leading: const Icon(Icons.receipt_long, color: green),
                        title: Text('${p['flatId'] ?? 'Unknown flat'} • ${rupees(amount)}'),
                        subtitle: Text('${p['month'] ?? ''} • ${p['mode'] ?? ''} • ${p['status'] ?? ''}'),
                      ));
                    }).toList());
                  },
                ),
              ],
            );
          }

          return FutureBuilder<DocumentSnapshot<Map<String, dynamic>>>(
            future: _db.collection('users').doc(widget.uid).get(),
            builder: (context, profileSnapshot) {
              if (profileSnapshot.hasError) return const Center(child: Text('Could not load your account.'));
              if (!profileSnapshot.hasData) return const Center(child: CircularProgressIndicator());
              final flatId = profileSnapshot.data?.data()?['flatId'];
              if (flatId is! String || flatId.isEmpty) {
                return const Center(child: Text('Your account is not linked to a flat. Contact the administrator.'));
              }
              return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                stream: _db.collection('payments').where('flatId', isEqualTo: flatId)
                    .orderBy('createdAt', descending: true).snapshots(),
                builder: (context, paymentsSnapshot) {
                  if (paymentsSnapshot.hasError) return const Center(child: Text('Could not load your payment history. Check Firestore permissions or indexes.'));
                  if (!paymentsSnapshot.hasData) return const Center(child: CircularProgressIndicator());
                  final records = paymentsSnapshot.data!.docs;
                  final current = records.where((d) => d.data()['month'] == _month && d.data()['status'] == 'Paid').toList();
                  final paid = current.isNotEmpty;
                  return ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      Text('Flat $flatId', style: const TextStyle(fontSize: 21, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 8),
                      _moneyCard('Month', _month, Icons.calendar_month),
                      _moneyCard('Monthly maintenance', fee > 0 ? rupees(fee) : 'Not announced', Icons.currency_rupee),
                      _moneyCard('Payment status', paid ? 'Paid' : 'Pending', paid ? Icons.check_circle : Icons.pending_actions),
                      _moneyCard('Amount due', paid || fee <= 0 ? rupees(0) : rupees(fee), Icons.account_balance_wallet),
                      const SizedBox(height: 12),
                      const Text('Payment history', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                      if (records.isEmpty) const Padding(
                        padding: EdgeInsets.all(12), child: Text('No payments recorded yet.')),
                      ...records.map((doc) {
                        final p = doc.data();
                        final amount = (p['amount'] as num?)?.toInt() ?? 0;
                        return Card(child: ListTile(
                          leading: const Icon(Icons.receipt, color: green),
                          title: Text('${p['month'] ?? ''} • ${rupees(amount)}'),
                          subtitle: Text('${p['mode'] ?? ''} • ${p['status'] ?? ''}'),
                        ));
                      }),
                      const Padding(
                        padding: EdgeInsets.only(top: 16),
                        child: Text('Online UPI payment will be enabled after secure Razorpay test integration. Do not send money using this screen yet.',
                          style: TextStyle(color: Colors.black54)),
                      ),
                    ],
                  );
                },
              );
            },
          );
        },
      ),
    );
  }
}
