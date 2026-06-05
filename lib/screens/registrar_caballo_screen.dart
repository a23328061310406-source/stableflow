import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class RegistrarCaballoScreen extends StatefulWidget {
  const RegistrarCaballoScreen({super.key});

  @override
  State<RegistrarCaballoScreen> createState() => _RegistrarCaballoScreenState();
}

class _RegistrarCaballoScreenState extends State<RegistrarCaballoScreen> {
  final _formKey = GlobalKey<FormState>();
  
  final _nombreController = TextEditingController();
  final _razaController = TextEditingController();
  final _edadController = TextEditingController();
  final _saludController = TextEditingController();

  // Aquí guardaremos el establo seleccionado del Dropdown
  int? _establoSeleccionado;
  
  // Lista de establos que se mostrarán como disponibles en la interfaz
  List<int> _establosDisponibles = [];
  bool _cargandoEstables = true;
  bool _guardando = false;

  @override
  void initState() {
    super.initState();
    _calcularEstablosDisponibles();
  }

  // Lógica para calcular qué números de establos están libres
  Future<void> _calcularEstablosDisponibles() async {
    try {
      final String uid = FirebaseAuth.instance.currentUser!.uid;

      // 1. Obtener el límite total configurado por el usuario (ej. 3)
      DocumentSnapshot usuarioDoc = await FirebaseFirestore.instance
          .collection('usuarios')
          .doc(uid)
          .get();

      int totalEstablos = 0;
      if (usuarioDoc.exists && usuarioDoc.data() != null) {
        totalEstablos = (usuarioDoc.data() as Map<String, dynamic>)['total_establos'] ?? 0;
      }

      // 2. Obtener los establos que ya están ocupados por otros caballos
      QuerySnapshot caballosSnapshot = await FirebaseFirestore.instance
          .collection('caballos')
          .get();

      // Mapeamos los números de establo guardados (los convertimos a enteros para comparar)
      List<int> establosOcupados = caballosSnapshot.docs
          .map((doc) => int.tryParse(doc['establoAsignado'].toString()) ?? 0)
          .toList();

      // 3. Generar la lista final restando los ocupados del total disponible
      List<int> disponibles = [];
      for (int i = 1; i <= totalEstablos; i++) {
        if (!establosOcupados.contains(i)) {
          disponibles.add(i);
        }
      }

      setState(() {
        _establosDisponibles = disponibles;
        _cargandoEstables = false;
      });
    } catch (e) {
      debugPrint("Error al calcular establos: $e");
      setState(() => _cargandoEstables = false);
    }
  }

  Future<void> _guardarCaballo() async {
    if (_formKey.currentState!.validate()) {
      if (_establoSeleccionado == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Por favor, selecciona un establo disponible.')),
        );
        return;
      }

      setState(() { _guardando = true; });

      try {
        // Guardamos el expediente digital con el número de establo del Dropdown
        await FirebaseFirestore.instance.collection('caballos').add({
          'nombre': _nombreController.text.trim(),
          'raza': _razaController.text.trim(),
          'edad': int.parse(_edadController.text.trim()),
          'estadoSalud': _saludController.text.trim(),
          'establoAsignado': _establoSeleccionado, // Se guarda el entero elegido
          'fechaRegistro': Timestamp.now(),
        });

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('¡Caballo registrado exitosamente!')),
        );
        
        Navigator.pop(context); // Regresa a la lista
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error al guardar: $e')),
        );
      } finally {
        setState(() { _guardando = false; });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Registrar Nuevo Caballo'),
        backgroundColor: const Color(0xFF0C2540), // Tu Azul Marino de home_screen
        foregroundColor: Colors.white,
      ),
      body: _guardando || _cargandoEstables
          ? const Center(child: CircularProgressIndicator())
          : Padding(
              padding: const EdgeInsets.all(16.0),
              child: Form(
                key: _formKey,
                child: ListView(
                  children: [
                    TextFormField(
                      controller: _nombreController,
                      decoration: const InputDecoration(labelText: 'Nombre del Caballo'),
                      validator: (v) => v!.isEmpty ? 'Campo requerido' : null,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _razaController,
                      decoration: const InputDecoration(labelText: 'Raza'),
                      validator: (v) => v!.isEmpty ? 'Campo requerido' : null,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _edadController,
                      decoration: const InputDecoration(labelText: 'Edad (años)'),
                      keyboardType: TextInputType.number,
                      validator: (v) => v!.isEmpty ? 'Campo requerido' : null,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _saludController,
                      decoration: const InputDecoration(labelText: 'Estado de Salud (ej. Sano)'),
                      validator: (v) => v!.isEmpty ? 'Campo requerido' : null,
                    ),
                    const SizedBox(height: 12),
                    
                    // EL COMPARTIMENTO DESPLEGABLE AUTOMÁTICO:
                    DropdownButtonFormField<int>(
                      decoration: const InputDecoration(
                        labelText: 'Asignar Establo Disponible',
                        hintText: 'Selecciona un pesebre libre',
                      ),
                      value: _establoSeleccionado,
                      // Si la lista está vacía, mostrará un texto de aviso abajo y deshabilitará el campo
                      items: _establosDisponibles.map((int numeroEstablo) {
                        return DropdownMenuItem<int>(
                          value: numeroEstablo,
                          child: Text('Establo N° $numeroEstablo'),
                        );
                      }).toList(),
                      onChanged: _establosDisponibles.isEmpty 
                          ? null // Se congela si no hay espacio
                          : (value) => setState(() => _establoSeleccionado = value),
                      validator: (value) => value == null ? 'Debes seleccionar un establo' : null,
                    ),
                    
                    // Si ya no quedan espacios, avisamos visualmente con un texto rojo
                    if (_establosDisponibles.isEmpty)
                      const Padding(
                        padding: EdgeInsets.only(top: 8.0),
                        child: Text(
                          '¡Sin infraestructura libre! Elimina un caballo para liberar su compartimento.',
                          style: TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold, fontSize: 13),
                        ),
                      ),
                      
                    const SizedBox(height: 30),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF0A897B), // Tu Verde Esmeralda de home_screen
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 15),
                      ),
                      // Si no hay establos libres, el botón también se deshabilita automáticamente
                      onPressed: _establosDisponibles.isEmpty ? null : _guardarCaballo,
                      child: const Text('Guardar Expediente', style: TextStyle(fontSize: 16)),
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}