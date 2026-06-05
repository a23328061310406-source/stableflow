import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'home_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({Key? key}) : super(key: key);

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final _formKey = GlobalKey<FormState>();
  
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  
  bool _isRegistering = false;
  bool _isLoading = false;

  void _autenticar() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);
    try {
      if (_isRegistering) {
        // Registro de un nuevo usuario administrador
        await _auth.createUserWithEmailAndPassword(
          email: _emailController.text.trim(),
          password: _passwordController.text.trim(),
        );
      } else {
        // Inicio de sesión tradicional
        await _auth.signInWithEmailAndPassword(
          email: _emailController.text.trim(),
          password: _passwordController.text.trim(),
        );
      }
      
      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (context) => const HomeScreen()),
      );
    } on FirebaseAuthException catch (e) {
      String mensajeError = 'Ocurrió un error inesperado.';
      if (e.code == 'user-not-found') mensajeError = 'No existe ningún usuario con este correo.';
      if (e.code == 'wrong-password') mensajeError = 'Contraseña incorrecta.';
      if (e.code == 'email-already-in-use') mensajeError = 'Este correo electrónico ya está registrado.';
      if (e.code == 'weak-password') mensajeError = 'La contraseña debe tener al menos 6 caracteres.';

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(mensajeError), backgroundColor: Colors.redAccent),
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    const Color azulMarino = Color(0xFF0C2540);
    const Color verdeEsmeralda = Color(0xFF0A897B);

    return Scaffold(
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(28.0),
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Mini Logo para dar identidad corporativa limpia
                Hero(
                  tag: 'logoApp',
                  child: Image.asset('assets/logo.png', height: 90, fit: BoxFit.contain),
                ),
                const SizedBox(height: 20),
                Text(
                  _isRegistering ? 'Crear Cuenta' : 'Bienvenido a StableFlow',
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: azulMarino),
                ),
                Text(
                  _isRegistering ? 'Regístrate para comenzar la gestión inteligente' : 'Ingresa tus credenciales de acceso',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 14, color: Colors.grey.shade600),
                ),
                const SizedBox(height: 35),

                // Campo Correo Electrónico
                TextFormField(
                  controller: _emailController,
                  keyboardType: TextInputType.emailAddress,
                  decoration: InputDecoration(
                    labelText: 'Correo Electrónico',
                    prefixIcon: const Icon(Icons.email_outlined, color: azulMarino),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  validator: (value) => (value == null || !value.contains('@')) ? 'Introduce un correo válido' : null,
                ),
                const SizedBox(height: 16),

                // Campo Contraseña
                TextFormField(
                  controller: _passwordController,
                  obscureText: true,
                  decoration: InputDecoration(
                    labelText: 'Contraseña',
                    prefixIcon: const Icon(Icons.lock_outline, color: azulMarino),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  validator: (value) => (value == null || value.length < 6) ? 'La contraseña requiere mínimo 6 caracteres' : null,
                ),
                const SizedBox(height: 24),

                // Botón de Acción Principal
                ElevatedButton(
                  onPressed: _isLoading ? null : _autenticar,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: azulMarino,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: _isLoading
                      ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                      : Text(_isRegistering ? 'Registrarse' : 'Iniciar Sesión', style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
                ),
                const SizedBox(height: 16),

                // Cambio de Modo (Login / Registro)
                TextButton(
                  onPressed: () => setState(() => _isRegistering = !_isRegistering),
                  child: Text(
                    _isRegistering ? '¿Ya tienes una cuenta? Inicia Sesión' : '¿No tienes cuenta? Regístrate aquí',
                    style: const TextStyle(color: verdeEsmeralda, fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}