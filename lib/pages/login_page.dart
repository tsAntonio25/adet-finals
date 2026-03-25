import 'package:flutter/material.dart';
import 'package:adet_finals/services/api_service.dart';
import 'package:adet_finals/pages/dashboard_page.dart';
// Add this to store the ID permanently on the device
import 'package:shared_preferences/shared_preferences.dart'; 
import 'register_page.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final TextEditingController _usernameController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  bool _isLoading = false;
  bool _obscurePassword = true;

  @override
  void dispose() {
    _usernameController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _handleLogin() async {
    final name = _usernameController.text.trim();
    final pass = _passwordController.text.trim();

    if (name.isEmpty || pass.isEmpty) {
      _showError("Please fill in all fields");
      return;
    }

    setState(() => _isLoading = true);

    try {
      var res = await ApiService.login(name, pass);
      debugPrint("Login Response: $res");

      if (!mounted) return;

      bool isSuccess = res["status"] == "success" || res["success"] == true;

      // inside _handleLogin in login_page.dart
      if (isSuccess) {
        // Use '??' to check multiple possible locations for the ID
        final dynamic userData = res["data"];
        
        // This logic checks res['data']['player_id'], then res['player_id'], 
        // then res['id'], and finally defaults to "0" if nothing is found.
        String playerId = (userData != null && userData["player_id"] != null)
            ? userData["player_id"].toString()
            : (res["player_id"]?.toString() ?? res["id"]?.toString() ?? "0");

        debugPrint("EXTRACTED PLAYER ID: $playerId");

        if (playerId == "0") {
          _showError("Login successful, but Player ID was not found in response.");
          return;
        }

        // Save to SharedPreferences so other pages (Leaderboard/Map) can use it
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('logged_in_id', playerId);
        await prefs.setString('logged_in_name', name);

        if (!mounted) return;

        // --- UPDATED NAVIGATION ---
        // Pass the playerId to the Dashboard
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(
            builder: (_) => DashboardPage(
              username: name,
              playerId: playerId, // Pass the ID here!
            ),
          ),
          (route) => false,
        );
      } else {
        _showError(res["message"] ?? "Invalid credentials");
      }
    } catch (e) {
      debugPrint("Login Error: $e");
      _showError("Connection error. Check your server.");
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.redAccent,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // UI remains the same as your clean design
    return Scaffold(
      backgroundColor: const Color(0xFFF5F5F5), // Light grey for better contrast
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(30),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.blue.withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.catching_pokemon, 
                  size: 80, color: Colors.blueAccent),
              ),
              const SizedBox(height: 20),
              const Text(
                "MONSTER HUB",
                style: TextStyle(
                  fontSize: 28, 
                  fontWeight: FontWeight.bold, 
                  letterSpacing: 2
                ),
              ),
              const Text("Enter your Trainer credentials"),
              const SizedBox(height: 40),

              TextField(
                controller: _usernameController,
                textInputAction: TextInputAction.next,
                decoration: InputDecoration(
                  labelText: "Trainer Name",
                  prefixIcon: const Icon(Icons.person),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(15)),
                  filled: true,
                  fillColor: Colors.white,
                ),
              ),
              const SizedBox(height: 15),

              TextField(
                controller: _passwordController,
                obscureText: _obscurePassword,
                textInputAction: TextInputAction.done,
                onSubmitted: (_) => _handleLogin(),
                decoration: InputDecoration(
                  labelText: "Password",
                  prefixIcon: const Icon(Icons.lock),
                  suffixIcon: IconButton(
                    icon: Icon(_obscurePassword ? Icons.visibility_off : Icons.visibility),
                    onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
                  ),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(15)),
                  filled: true,
                  fillColor: Colors.white,
                ),
              ),
              const SizedBox(height: 30),

              SizedBox(
                width: double.infinity,
                height: 55,
                child: ElevatedButton(
                  onPressed: _isLoading ? null : _handleLogin,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.blueAccent,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                    elevation: 5,
                  ),
                  child: _isLoading
                      ? const CircularProgressIndicator(color: Colors.white)
                      : const Text(
                          "LOG IN",
                          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                        ),
                ),
              ),
              
              const SizedBox(height: 20),
              TextButton(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const RegisterPage()),
                  );
                },
                child: const Text("New Trainer? Create an Account"),
              ),
            ],
          ),
        ),
      ),
    );
  }
}