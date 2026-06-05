import 'dart:io';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:image_picker/image_picker.dart';

class DietaCaballoScreen extends StatefulWidget {
  final String caballoId;
  final String nombreCaballo;

  const DietaCaballoScreen({super.key, required final this.caballoId, required final this.nombreCaballo});

  @override
  State<DietaCaballoScreen> createState() => _DietaCaballoScreenState();
}

class _DietaCaballoScreenState extends State<DietaCaballoScreen> {
  final _formKey = GlobalKey<FormState>();
  final _alimentoController = TextEditingController();
  final _porcionController = TextEditingController();
  
  String _diaSeleccionado = 'Lunes';
  TimeOfDay? _horaSugerida;
  File? _imagenSeleccionada;
  bool _subiendo = false;

  final List<String> _dias = ['Lunes', 'Martes', 'Miércoles', 'Jueves', 'Viernes', 'Sábado', 'Domingo'];

  Future<void> _seleccionarHora(BuildContext context) async {
    final TimeOfDay? picked = await showTimePicker(context: context, initialTime: TimeOfDay.now());
    if (picked != null) setState(() => _horaSugerida = picked);
  }

  Future<void> _tomarFoto() async {
    final picker = ImagePicker();
    final pickedFile = await picker.pickImage(source: ImageSource.camera, imageQuality: 50);
    if (pickedFile != null) {
      setState(() => _imagenSeleccionada = File(pickedFile.path));
    }
  }

  Future<void> _guardarDieta() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _subiendo = true);

    try {
      // Guardar directamente en la subcolección del caballo sin procesar fotos
      await FirebaseFirestore.instance
          .collection('caballos')
          .doc(widget.caballoId)
          .collection('dietas')
          .add({
        'dia': _diaSeleccionado,
        'alimento': _alimentoController.text.trim(),
        'porcion': _porcionController.text.trim(),
        'horaInt': _horaSugerida?.hour ?? 8,
        'minutoInt': _horaSugerida?.minute ?? 0,
        'horaFormateada': _horaSugerida != null ? _horaSugerida!.format(context) : '08:00 AM',
        'fotoUrl': null, // Lo dejamos en null para no romper la estructura
      });

      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Dieta añadida al calendario')));
      _alimentoController.clear();
      _porcionController.clear();
      setState(() {
        _imagenSeleccionada = null;
        _horaSugerida = null;
      });
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
    } finally {
      setState(() => _subiendo = false);
    }
  }

  // FUNCIÓN MÁGICA: Conecta la dieta directamente con el itinerario de alarmas
  Future<void> _enviarAlItinerario(Map<String, dynamic> dietaData) async {
    try {
      await FirebaseFirestore.instance.collection('itinerarios').add({
        'caballoId': widget.caballoId,
        'tipo': 'Alimentación',
        'descripcion': 'Dar ${dietaData['porcion']} de ${dietaData['alimento']} (${widget.nombreCaballo})',
        'horaInt': dietaData['horaInt'],
        'minutoInt': dietaData['minutoInt'],
        'horaFormateada': dietaData['horaFormateada'],
        'fechaRegistro': Timestamp.now(),
        'completado': false,
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('¡Alarma de comida enviada al itinerario de ${widget.nombreCaballo}!')),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error al sincronizar: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Dieta de ${widget.nombreCaballo}'),
        backgroundColor: const Color(0xFF0C2540),
        foregroundColor: Colors.white,
      ),
      body: Column(
        children: [
          // Formulario para agregar alimento
          Padding(
            padding: const EdgeInsets.all(12.0),
            child: Card(
              elevation: 2,
              child: Padding(
                padding: const EdgeInsets.all(12.0),
                child: Form(
                  key: _formKey,
                  child: Column(
                    children: [
                      DropdownButtonFormField<String>(
                        value: _diaSeleccionado,
                        items: _dias.map((d) => DropdownMenuItem(value: d, child: Text(d))).toList(),
                        onChanged: (v) => setState(() => _diaSeleccionado = v!),
                        decoration: const InputDecoration(labelText: 'Día'),
                      ),
                      TextFormField(
                        controller: _alimentoController,
                        decoration: const InputDecoration(labelText: 'Alimento (Ej. Alfalfa, Alimento balanceado)'),
                        validator: (v) => v!.isEmpty ? 'Requerido' : null,
                      ),
                      TextFormField(
                        controller: _porcionController,
                        decoration: const InputDecoration(labelText: 'Porción (Ej. 2 flecos, 1.5 kg)'),
                        validator: (v) => v!.isEmpty ? 'Requerido' : null,
                      ),
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(_horaSugerida == null ? 'Seleccionar Hora de comida' : 'Hora: ${_horaSugerida!.format(context)}'),
                        trailing: const Icon(Icons.access_time),
                        onTap: () => _seleccionarHora(context),
                      ),
                      const SizedBox(height: 10),
                      _subiendo
                          ? const CircularProgressIndicator()
                          : ElevatedButton(
                              style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF0A897B), foregroundColor: Colors.white),
                              onPressed: _guardarDieta,
                              child: const Text('Agregar al Calendario Semanal'),
                            ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          const Divider(),
          // Listado del calendario de dietas en tiempo real
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('caballos')
                  .doc(widget.caballoId)
                  .collection('dietas')
                  .snapshots(),
              builder: (context, snapshot) {
                if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
                if (snapshot.data!.docs.isEmpty) return const Center(child: Text('Sin raciones asignadas esta semana.'));

                return ListView.builder(
                  itemCount: snapshot.data!.docs.length,
                  itemBuilder: (context, index) {
                    var dieta = snapshot.data!.docs[index];
                    Map<String, dynamic> data = dieta.data() as Map<String, dynamic>;

                    return Card(
                      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                      child: ListTile(
                        leading: const Icon(Icons.restaurant, color: Colors.orange),
                        title: Text('${data['dia']}: ${data['alimento']}'),
                        subtitle: Text('Porción: ${data['porcion']}\nHora recomendada: ${data['horaFormateada'] ?? '08:00 AM'}'),
                        isThreeLine: true,
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              icon: const Icon(Icons.notification_add, color: Color(0xFF0C2540)),
                              tooltip: 'Enviar al Itinerario',
                              onPressed: () => _enviarAlItinerario(data),
                            ),
                            IconButton(
                              icon: const Icon(Icons.delete, color: Colors.redAccent),
                              onPressed: () async {
                                await FirebaseFirestore.instance
                                    .collection('caballos')
                                    .doc(widget.caballoId)
                                    .collection('dietas')
                                    .doc(dieta.id)
                                    .delete();
                              },
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          )
        ],
      ),
    );
  }
}