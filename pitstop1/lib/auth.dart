import 'pit_preferences.dart';
import "package:firebase_core/firebase_core.dart" show FirebaseException;

import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';

import 'core.dart';
import 'firestore_service.dart';

// ==========================================
// GOOGLE SIGN IN
// ==========================================

Future<void>? _googleSignInInit;

Future<void> initializeGoogleSignIn() {
  return _googleSignInInit ??=
      GoogleSignIn.instance.initialize();
}

Future<void> signInWithGoogle(BuildContext context) async {
  try {
    await initializeGoogleSignIn();

    final googleUser =
    await GoogleSignIn.instance.authenticate();

    final googleAuth = googleUser.authentication;
    final idToken = googleAuth.idToken;

    if (idToken == null) {
      throw Exception('Google ID token is missing.');
    }

    final credential = GoogleAuthProvider.credential(
      idToken: idToken,
    );

    final userCredential =
    await FirebaseAuth.instance.signInWithCredential(
      credential,
    );

    final user = userCredential.user;

    if (user == null) {
      throw Exception('Unable to get user information.');
    }

    final email = user.email ?? googleUser.email;

    final name = user.displayName?.trim().isNotEmpty == true
        ? user.displayName!.trim()
        : email.split('@').first;

    await FirestoreService().saveUserProfile(
      name: name,
      email: email,
    );

    S.user = name.split(' ').first;
    S.email = email;

    if (context.mounted) {
      toApp(context);
    }
  } on FirebaseAuthException catch (ex) {
    if (context.mounted) {
      toast(context, authErrorMessage(ex));
    }
  } catch (ex) {
    debugPrint('GOOGLE SIGN IN ERROR: $ex');

    if (context.mounted) {
      if (ex.toString().toLowerCase().contains('cancel')) {
        return;
      }

      toast(
        context,
        'Google Sign In failed. Please try again.',
      );
    }
  }
}

// ==========================================
// SPLASH SCREEN
// ==========================================

class SplashScr extends StatefulWidget {
  const SplashScr({super.key});

  @override
  State<SplashScr> createState() => _SplashS();
}

class _SplashS extends State<SplashScr> {
  @override
  void initState() {
    super.initState();

    Future.delayed(const Duration(milliseconds: 2600), () {
      if (mounted) {
        if (FirebaseAuth.instance.currentUser != null) {
          toApp(context);
        } else {
          Navigator.pushReplacementNamed(context, '/onboarding');
        }
      }
    });
  }

  @override
  Widget build(BuildContext c) => Scaffold(
    body: Container(
      decoration: const BoxDecoration(gradient: grad),
      child: Center(
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: 1),
          duration: const Duration(milliseconds: 1400),
          curve: Curves.elasticOut,
          builder: (_, t, __) => Opacity(
            opacity: t.clamp(0, 1),
            child: Transform.scale(
              scale: .6 + .4 * t,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: const EdgeInsets.all(26),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: tealGrad,
                      boxShadow: [
                        BoxShadow(
                          color: teal.withOpacity(.6),
                          blurRadius: 50,
                        ),
                      ],
                    ),
                    child: ClipOval(
                      child: pic(
                        'logo',
                        w: 120,
                        h: 120,
                        fit: BoxFit.cover,
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  const PitText(
                    'PitStop.',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 44,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 6),
                  const PitText(
                    'Your vehicle. Everything in one place.',
                    style: TextStyle(color: Colors.white70),
                  ),
                  const SizedBox(height: 40),
                  const SizedBox(
                    width: 120,
                    child: LinearProgressIndicator(
                      color: teal,
                      backgroundColor: Colors.white24,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

// ==========================================
// ONBOARDING SCREEN
// ==========================================

class OnboardingScr extends StatefulWidget {
  const OnboardingScr({super.key});

  @override
  State<OnboardingScr> createState() => _OnbS();
}

class _OnbS extends State<OnboardingScr> {
  final pc = PageController();
  int p = 0;

  final pages = const [
    [
      Icons.garage_rounded,
      'Your garage. Always with you.',
      'Every vehicle, document and service record. Organised in one place, ready when you need it.'
    ],
    [
      Icons.center_focus_strong_rounded,
      'Less guessing. More understanding.',
      'Make sense of dashboard warnings and workshop bills with your AI vehicle assistant.'
    ],
    [
      Icons.event_available_rounded,
      'Stay ahead of the road.',
      'Never miss a service. Keep reminders and expenses in check, and enjoy the journey.'
    ],
  ];

  void next() {
    if (p == 2) {
      Navigator.pushReplacementNamed(context, '/signup');
    } else {
      pc.nextPage(
        duration: const Duration(milliseconds: 400),
        curve: Curves.easeOut,
      );
    }
  }

  @override
  void dispose() {
    pc.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext c) => Scaffold(
    body: Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: nightMode(c)?const [Color(0xff0b2a4f),Color(0xff091726)]:const [Color(0xFFEAF5FF), Colors.white],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
      ),
      child: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const PitText(
                    'PitStop.',
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w900,
                      color: navy,
                    ),
                  ),
                  TextButton(
                    onPressed: () =>
                        Navigator.pushReplacementNamed(c, '/login'),
                    child: const PitText('Skip'),
                  ),
                ],
              ),
            ),
            Expanded(
              child: PageView.builder(
                controller: pc,
                itemCount: 3,
                onPageChanged: (i) => setState(() => p = i),
                itemBuilder: (_, i) => LayoutBuilder(
                  builder: (context, constraints) {
                    final imageHeight =
                    (constraints.maxHeight * .42)
                        .clamp(150.0, 240.0)
                        .toDouble();

                    return SingleChildScrollView(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Center(
                            child: Container(
                              width: double.infinity,
                              height: imageHeight,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(36),
                                gradient: i == 1 ? tealGrad : grad,
                                boxShadow: [
                                  BoxShadow(
                                    color: navy.withOpacity(.3),
                                    blurRadius: 40,
                                    offset: const Offset(0, 20),
                                  ),
                                ],
                              ),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(36),
                                child: pic(
                                  'onb${i + 1}',
                                  w: double.infinity,
                                  h: imageHeight,
                                  fit: BoxFit.cover,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 28),
                          const PitText(
                            'OWNERSHIP, SIMPLIFIED',
                            style: TextStyle(
                              letterSpacing: 2,
                              fontSize: 11,
                              color: teal,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 10),
                          PitText(
                            pages[i][1] as String,
                            style: const TextStyle(
                              fontSize: 32,
                              fontWeight: FontWeight.w900,
                              color: navy,
                              height: 1.1,
                            ),
                          ),
                          const SizedBox(height: 12),
                          PitText(
                            pages[i][2] as String,
                            style: const TextStyle(
                              color: mute,
                              fontSize: 15,
                              height: 1.4,
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (var i = 0; i < 3; i++)
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 300),
                    margin: const EdgeInsets.all(4),
                    width: p == i ? 28 : 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: p == i ? navy : navy.withOpacity(.2),
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.all(24),
              child: Btn(
                p == 2 ? 'Get Started' : 'Next',
                next,
                i: Icons.arrow_forward_rounded,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

// ==========================================
// AUTH FRAME
// ==========================================

class AuthFrame extends StatelessWidget {
  final String t, s;
  final List<Widget> kids;

  const AuthFrame(this.t, this.s, this.kids, {super.key});

  @override
  Widget build(BuildContext c) => Scaffold(
    body: Container(
      decoration: const BoxDecoration(gradient: grad),
      child: SafeArea(
        child: Column(
          children: [
            Align(
              alignment: Alignment.centerLeft,
              child: IconButton(
                onPressed: () => Navigator.maybePop(c),
                icon: const Icon(
                  Icons.arrow_back_rounded,
                  color: Colors.white,
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 20),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      gradient: tealGrad,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: ClipOval(
                      child: pic(
                        'logo',
                        w: 34,
                        h: 34,
                        fit: BoxFit.cover,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  const PitText(
                    'PitStop.',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 30,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: Container(
                width: double.infinity,
                decoration: BoxDecoration(
                  color: Theme.of(c).scaffoldBackgroundColor,
                  borderRadius: BorderRadius.vertical(
                    top: Radius.circular(36),
                  ),
                ),
                child: ListView(
                  padding: const EdgeInsets.all(24),
                  children: [
                    const Tag('SECURE ACCOUNT ACCESS', navy),
                    const SizedBox(height: 12),
                    Head(t, s),
                    ...kids,
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

// ==========================================
// NAVIGATION
// ==========================================

bool _opening = false;
Future<void> toApp(BuildContext c, {bool guest = false}) async {
  if (_opening) return;
  _opening = true;
  try {
    final account = FirebaseAuth.instance.currentUser;
    if (!guest && account == null) throw StateError('Sign in first');
    await S.open(guest ? null : account);
    if (c.mounted) Navigator.pushNamedAndRemoveUntil(c, '/shell', (_) => false);
  } catch (e) {
    if (!c.mounted) return;
    final code = e is FirebaseException ? e.code : 'Check connection';
    toast(c, 'Garage unavailable ($code). Check Firestore rules and retry.');
    Navigator.pushNamedAndRemoveUntil(c, '/login', (_) => false);
  } finally {
    _opening = false;
  }
}

// ==========================================
// AUTH ERROR MESSAGES
// ==========================================

String authErrorMessage(FirebaseAuthException e) {
  switch (e.code) {
    case 'email-already-in-use':
      return 'This email is already registered. Please login.';

    case 'invalid-email':
      return 'Please enter a valid email address.';

    case 'weak-password':
      return 'Choose a stronger password.';

    case 'user-not-found':
    case 'wrong-password':
    case 'invalid-credential':
      return 'Email or password is incorrect.';

    case 'user-disabled':
      return 'This account has been disabled.';

    case 'too-many-requests':
      return 'Too many attempts. Please try again later.';

    case 'network-request-failed':
      return 'Network error. Check your internet connection.';

    default:
      return e.message ?? 'Authentication failed. Please try again.';
  }
}

// ==========================================
// SIGNUP SCREEN
// ==========================================

class SignUpScr extends StatefulWidget {
  const SignUpScr({super.key});

  @override
  State<SignUpScr> createState() => _SUS();
}

class _SUS extends State<SignUpScr> {
  final n = TextEditingController();
  final e = TextEditingController();
  final p = TextEditingController();
  final p2 = TextEditingController();

  bool ok = false;
  bool loading = false;
  bool googleLoading = false;

  Future<void> googleLogin() async {
    if (loading || googleLoading) return;

    setState(() => googleLoading = true);

    await signInWithGoogle(context);

    if (mounted) {
      setState(() => googleLoading = false);
    }
  }

  Future<void> submit() async {
    if (n.text.trim().isEmpty ||
        !e.text.trim().contains('@')) {
      return toast(context, 'Enter a valid name and email');
    }

    if (p.text.length < 6) {
      return toast(context, 'Password must be at least 6 characters');
    }

    if (p.text != p2.text) {
      return toast(context, 'Passwords do not match');
    }

    if (!ok) {
      return toast(context, 'Please accept the terms and privacy notice');
    }

    if (loading || googleLoading) return;

    setState(() => loading = true);

    try {
      final credential =
      await FirebaseAuth.instance.createUserWithEmailAndPassword(
        email: e.text.trim(),
        password: p.text,
      );

      await credential.user?.updateDisplayName(n.text.trim());

      await FirestoreService().saveUserProfile(
        name: n.text.trim(),
        email: e.text.trim(),
      );

      S.user = n.text.trim().split(' ').first;
      S.email = e.text.trim();

      if (mounted) toApp(context);
    } on FirebaseAuthException catch (ex) {
      if (mounted) toast(context, authErrorMessage(ex));
    } catch (ex) {
      debugPrint('SIGNUP ERROR: $ex');

      if (mounted) {
        toast(context, ex.toString());
      }
    } finally {
      if (mounted) {
        setState(() => loading = false);
      }
    }
  }

  @override
  void dispose() {
    n.dispose();
    e.dispose();
    p.dispose();
    p2.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext c) => AuthFrame(
    'Start your journey.',
    'A simpler way to take care of your vehicles.',
    [
      Fld('Full name *', c: n, h: 'Your full name'),
      Fld(
        'Email *',
        c: e,
        h: 'you@example.com',
        k: TextInputType.emailAddress,
      ),
      Fld('Password *', c: p, ob: true),
      Fld('Confirm password *', c: p2, ob: true),

      CheckboxListTile(
        value: ok,
        onChanged: loading || googleLoading
            ? null
            : (v) => setState(() => ok = v ?? false),
        title: const PitText(
          'I agree to the terms and privacy notice.',
          style: TextStyle(fontSize: 13),
        ),
        controlAffinity: ListTileControlAffinity.leading,
        contentPadding: EdgeInsets.zero,
      ),

      Btn(
        loading ? 'Creating account...' : 'Create Account',
        submit,
        i: Icons.arrow_forward_rounded,
      ),

      const SizedBox(height: 12),

      const Center(child: PitText('OR')),

      const SizedBox(height: 12),

      Btn(
        googleLoading ? 'Connecting to Google...' : 'Continue with Google',
        googleLogin,
        out: true,
      ),

      TextButton(
        onPressed: loading || googleLoading
            ? null
            : () => Navigator.pushReplacementNamed(c, '/login'),
        child: const PitText('Already have an account? Login'),
      ),
    ],
  );
}

// ==========================================
// LOGIN SCREEN
// ==========================================

class LoginScr extends StatefulWidget {
  const LoginScr({super.key});

  @override
  State<LoginScr> createState() => _LS();
}

class _LS extends State<LoginScr> {
  final e = TextEditingController();
  final p = TextEditingController();

  bool loading = false;
  bool googleLoading = false;

  Future<void> googleLogin() async {
    if (loading || googleLoading) return;

    setState(() => googleLoading = true);

    await signInWithGoogle(context);

    if (mounted) {
      setState(() => googleLoading = false);
    }
  }

  Future<void> submit() async {
    if (!e.text.trim().contains('@')) {
      return toast(context, 'Enter a valid email address');
    }

    if (p.text.isEmpty) {
      return toast(context, 'Enter your password');
    }

    if (loading || googleLoading) return;

    setState(() => loading = true);

    try {
      final credential =
      await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: e.text.trim(),
        password: p.text,
      );

      final user = credential.user;

      S.email = user?.email ?? e.text.trim();

      S.user = user?.displayName?.trim().isNotEmpty == true
          ? user!.displayName!.trim().split(' ').first
          : (user?.email?.split('@').first ?? 'User');

      if (mounted) toApp(context);
    } on FirebaseAuthException catch (ex) {
      if (mounted) toast(context, authErrorMessage(ex));
    } catch (ex) {
      if (mounted) {
        toast(context, 'Something went wrong. Please try again.');
      }
    } finally {
      if (mounted) {
        setState(() => loading = false);
      }
    }
  }

  @override
  void dispose() {
    e.dispose();
    p.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext c) => AuthFrame(
    'Welcome back.',
    'Your garage is right where you left it.',
    [
      Fld(
        'Email *',
        c: e,
        k: TextInputType.emailAddress,
      ),

      Fld('Password *', c: p, ob: true),

      Align(
        alignment: Alignment.centerRight,
        child: TextButton(
          onPressed: loading || googleLoading
              ? null
              : () => go(c, '/forgot'),
          child: const PitText('Forgot password?'),
        ),
      ),

      Btn(
        loading ? 'Logging in...' : 'Login',
        submit,
        i: Icons.login_rounded,
      ),

      const SizedBox(height: 12),

      const Center(child: PitText('OR')),

      const SizedBox(height: 12),

      Btn(
        googleLoading ? 'Connecting to Google...' : 'Continue with Google',
        googleLogin,
        out: true,
      ),

      Btn(
        'Explore demo',
            () => toApp(c, guest: true),
        out: true,
      ),

      TextButton(
        onPressed: loading || googleLoading
            ? null
            : () => Navigator.pushReplacementNamed(c, '/signup'),
        child: const PitText('New to PitStop? Sign up'),
      ),

      Card2(
        const Row(
          children: [
            Icon(Icons.shield_outlined, color: navy),
            SizedBox(width: 10),
            Expanded(
              child: PitText(
                'Your account is protected by Firebase Authentication.',
                style: TextStyle(fontSize: 12, color: mute),
              ),
            ),
          ],
        ),
        color: sky,
      ),
    ],
  );
}

// ==========================================
// FORGOT PASSWORD SCREEN
// ==========================================

class ForgotScr extends StatefulWidget {
  const ForgotScr({super.key});

  @override
  State<ForgotScr> createState() => _FS();
}

class _FS extends State<ForgotScr> {
  final e = TextEditingController();

  bool loading = false;
  bool sent = false;

  Future<void> sendResetEmail() async {
    if (!e.text.trim().contains('@')) {
      return toast(context, 'Enter a valid email address');
    }

    if (loading) return;

    setState(() => loading = true);

    try {
      await FirebaseAuth.instance.sendPasswordResetEmail(
        email: e.text.trim(),
      );

      if (mounted) {
        setState(() => sent = true);
        toast(context, 'Password reset email sent. Check your inbox.');
      }
    } on FirebaseAuthException catch (ex) {
      if (mounted) {
        toast(context, authErrorMessage(ex));
      }
    } catch (ex) {
      if (mounted) {
        toast(context, 'Something went wrong. Please try again.');
      }
    } finally {
      if (mounted) {
        setState(() => loading = false);
      }
    }
  }

  @override
  void dispose() {
    e.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext c) => AuthFrame(
    'Forgot your password?',
    'We’ll help you get back into your garage.',
    [
      Fld(
        'Email *',
        c: e,
        h: 'you@example.com',
      ),

      Btn(
        loading
            ? 'Sending...'
            : sent
            ? 'Send again'
            : 'Send password reset email',
        sendResetEmail,
        i: Icons.send_rounded,
      ),

      if (sent)
        Card2(
          const PitText(
            'If an account exists for this email, Firebase will send a password reset link. Check your inbox and spam folder.',
            style: TextStyle(
              color: mute,
              fontSize: 12,
            ),
          ),
          color: sky,
        ),

      TextButton(
        onPressed: loading
            ? null
            : () => Navigator.pushReplacementNamed(c, '/login'),
        child: const PitText('Back to Login'),
      ),
    ],
  );
}
