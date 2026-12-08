import 'dart:async';

import 'package:flutter/material.dart';
import '../features/auth/domain/demo_auth_repository.dart';
import '../features/auth/presentation/login_controller.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key, required this.auth, required this.lessonBuilder});

  final DemoAuthRepository auth;
  final WidgetBuilder lessonBuilder;

  @override
  LoginScreenState createState() => LoginScreenState();
}

class LoginScreenState extends State<LoginScreen> {
  final _usernameController = TextEditingController();
  final _passwordController = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  bool _rememberMe = false;
  late final LoginController _loginController;
  bool get _isLoading => _loginController.isSubmitting;
  int _tapCount = 0; // Counter for logo taps

  @override
  void initState() {
    super.initState();
    _loginController = LoginController(widget.auth)
      ..addListener(_refreshLogin);
  }

  void _refreshLogin() => setState(() {});

  void _openLesson() {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute<void>(builder: widget.lessonBuilder),
    );
  }

  Future<void> _login() async {
    if (!_formKey.currentState!.validate()) return;
    final result = await _loginController.submit(
      _usernameController.text,
      _passwordController.text,
    );
    if (!mounted) return;
    if (result == LoginResult.accepted) {
      _openLesson();
    } else if (result != LoginResult.ignored) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(result == LoginResult.rejected
              ? 'Invalid credentials'
              : 'Could not open the demo. Try again.'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  void _handleLogoTap() {
    setState(() => _tapCount++);
    
    if (_tapCount == 4) {
      _openLesson();
      _tapCount = 0; // Reset counter after navigation
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${4 - _tapCount} taps left to shortcut'),
          duration: const Duration(milliseconds: 300),
        ),
      );
    }
  }

  @override
  void dispose() {
    _loginController.removeListener(_refreshLogin);
    _loginController.dispose();
    _usernameController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Colors.blue.shade300, Colors.blue.shade700],
          ),
        ),
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              child: Padding(
                padding: const EdgeInsets.all(24.0),
                child: Card(
                  elevation: 8,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(24.0),
                    child: Form(
                      key: _formKey,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          // Logo with secret tap shortcut
                          GestureDetector(
                            onTap: _handleLogoTap,
                            child: const CircleAvatar(
                              radius: 50,
                              backgroundColor: Colors.blue,
                              child: Icon(
                                Icons.drive_eta,
                                size: 50,
                                color: Colors.white,
                              ),
                            ),
                          ),
                          const SizedBox(height: 24),
                          // Rest of the login form remains the same...
                          const Text(
                            'Driving School',
                            style: TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 32),
                          TextFormField(
                            controller: _usernameController,
                            decoration: InputDecoration(
                              labelText: 'Username',
                              prefixIcon: const Icon(Icons.person),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                            validator: (value) =>
                                value == null || value.isEmpty ? 'Please enter username' : null,
                          ),
                          const SizedBox(height: 16),
                          TextFormField(
                            controller: _passwordController,
                            decoration: InputDecoration(
                              labelText: 'Password',
                              prefixIcon: const Icon(Icons.lock),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                            obscureText: true,
                            validator: (value) =>
                                value == null || value.isEmpty ? 'Please enter password' : null,
                          ),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              Checkbox(
                                value: _rememberMe,
                                onChanged: (value) {
                                  setState(() {
                                    _rememberMe = value ?? false;
                                  });
                                },
                              ),
                              const Text('Remember me'),
                              const Spacer(),
                              TextButton(
                                onPressed: () {},
                                child: const Text('Forgot Password?'),
                              ),
                            ],
                          ),
                          SizedBox(
                            width: double.infinity,
                            height: 50,
                            child: ElevatedButton(
                              onPressed: _isLoading
                                  ? null
                                  : () => unawaited(_login()),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.blue,
                                foregroundColor: Colors.white,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                              ),
                              child: _isLoading
                                  ? const SizedBox(
                                      width: 24,
                                      height: 24,
                                      child: CircularProgressIndicator(
                                        color: Colors.white,
                                        strokeWidth: 2.5,
                                      ),
                                    )
                                  : const Text(
                                      'LOGIN',
                                      style: TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                            ),
                          ),
                          const SizedBox(height: 16),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Text('Don\'t have an account?'),
                              TextButton(
                                onPressed: () {},
                                child: const Text('Sign Up'),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
