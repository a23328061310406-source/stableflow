import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class RegistrarActividadScreen extends StatefulWidget {
  const RegistrarActividadScreen({super.key});

  @override
  State<RegistrarActividadScreen> createState() => _RegistrarActividadScreenState();
}

class _RegistrarActividadScreenState extends State<RegistrarActividadScreen> {
  final _formKey = GlobalKey<FormState>();
  final _actividadController = TextEditingController();
  
  String? _caballoSeleccionado;
  String _tipoActividad = 'Alimentación';
  TimeOfDay? _horaSeleccionada; // Guardará la hora real

  final List<String> _tipos = ['Alimentación', 'Entrenamiento', 'Veterinario', 'Pastoreo', 'Limpieza'];
  bool _guardando = false;

  // Abre el reloj nativo de Flutter
  Future<void> _seleccionarHora(BuildContext context) async {
    final TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.now(),
    );
    if (picked != null && picked != _horaSeleccionada) {
      setState(() {
        _horaSeleccionada = picked;
      });
    }
  }

  Future<void> _guardarActividad() async {
    if (_formKey.currentState!.validate() && _caballoSeleccionado != null) {
      if (_horaSeleccionada == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Por favor, selecciona una hora para la alarma.')),
        );
        return;
      }

      setState(() { _guardando = true; });

      try {
        // Guardamos las horas y minutos por separado para hacer operaciones matemáticas fácilmente
        await FirebaseFirestore.instance.collection('itinerarios').add({
          'caballoId': _caballoSeleccionado,
          'tipo': _tipoActividad,
          'descripcion': _actividadController.text.trim(),
          'horaInt': _horaSeleccionada!.hour,
          'minutoInt': _horaSeleccionada!.minute,
          'horaFormateada': _horaSeleccionada!.format(context),
          'fechaRegistro': Timestamp.now(),
          'completado': false,
        });

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('¡Actividad programada con éxito!')),
        );
        Navigator.pop(context);
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error al agendar: $e')),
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
        title: const Text('Programar Actividad'),
        backgroundColor: const Color(0xFF0C2540),
        foregroundColor: Colors.white,
      ),
      body: _guardando
          ? const Center(child: CircularProgressIndicator())
          : Padding(
              padding: const EdgeInsets.all(16.0),
              child: Form(
                key: _formKey,
                child: ListView(
                  children: [
                    StreamBuilder<QuerySnapshot>(
                      stream: FirebaseFirestore.instance.collection('caballos').snapshots(),
                      builder: (context, snapshot) {
                        if (!snapshot.hasData) return const LinearProgressIndicator();
                        return DropdownButtonFormField<String>(
                          decoration: const InputDecoration(labelText: 'Seleccionar Caballo'),
                          value: _caballoSeleccionado,
                          items: snapshot.data!.docs.map((doc) {
                            return DropdownMenuItem<String>(
                              value: doc.id,
                              child: Text(doc['nombre']),
                            );
                          }).toList(),
                          onChanged: (value) => setState(() => _caballoSeleccionado = value),
                        );
                      },
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      decoration: const InputDecoration(labelText: 'Tipo de Actividad'),
                      value: _tipoActividad,
                      items: _tipos.map((tipo) {
                        return DropdownMenuItem<String>(value: tipo, child: Text(tipo));
                      }).toList(),
                      onChanged: (value) => setState(() => _tipoActividad = value!),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _actividadController,
                      decoration: const InputDecoration(labelText: 'Detalles / Descripción'),
                      validator: (v) => v!.isEmpty ? 'Campo requerido' : null,
                    ),
                    const SizedBox(height: 20),
                    
                    // BOTÓN INGENIOSO PARA SELECCIONAR LA HORA
                    ListTile(
                      tileColor: Colors.grey.shade100,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      title: Text(
                        _horaSeleccionada == null 
                            ? 'Presiona para elegir la hora' 
                            : 'Hora establecida: ${_horaSeleccionada!.format(context)}',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: _horaSeleccionada == null ? Colors.redAccent : const Color(0xFF0C2540)
                        ),
                      ),
                      trailing: const Icon(Icons.access_time_filled, color: Color(0xFF0A897B)),
                      onTap: () => _seleccionarHora(context),
                    ),
                    
                    const SizedBox(height: 30),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF0A897B),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 15),
                      ),
                      onPressed: _guardarActividad,
                      child: const Text('Agendar Tarea', style: TextStyle(fontSize: 16)),
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}