import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class MedicoCaballoScreen extends StatefulWidget {
  final String caballoId;
  final String nombreCaballo;

  const MedicoCaballoScreen({super.key, required this.caballoId, required this.nombreCaballo});

  @override
  State<MedicoCaballoScreen> createState() => _MedicoCaballoScreenState();
}

class _MedicoCaballoScreenState extends State<MedicoCaballoScreen> {
  final _formKey = GlobalKey<FormState>();
  final _especificacionController = TextEditingController();
  final _medicamentoController = TextEditingController();
  
  String _tipoEvento = 'Vacuna';
  TimeOfDay? _horaCita;
  DateTime _fechaSeleccionada = DateTime.now();
  bool _guardando = false;

  final List<String> _tipos = ['Vacuna', 'Desparasitación', 'Revisión General', 'Tratamiento'];

  Future<void> _seleccionarFecha(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _fechaSeleccionada,
      firstDate: DateTime(2025),
      lastDate: DateTime(2030),
    );
    if (picked != null) setState(() => _fechaSeleccionada = picked);
  }

  Future<void> _seleccionarHora(BuildContext context) async {
    final TimeOfDay? picked = await showTimePicker(context: context, initialTime: TimeOfDay.now());
    if (picked != null) setState(() => _horaCita = picked);
  }

  Future<void> _guardarRegistroMedico() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _guardando = true);

    try {
      // Guardar en la subcolección 'historial_medico' del caballo
      await FirebaseFirestore.instance
          .collection('caballos')
          .doc(widget.caballoId)
          .collection('historial_medico')
          .add({
        'tipo': _tipoEvento,
        'especificacion': _especificacionController.text.trim(),
        'medicamento': _medicamentoController.text.trim(),
        'fecha': Timestamp.fromDate(_fechaSeleccionada),
        'fechaFormateada': "${_fechaSeleccionada.day}/${_fechaSeleccionada.month}/${_fechaSeleccionada.year}",
        'horaInt': _horaCita?.hour ?? 9,
        'minutoInt': _horaCita?.minute ?? 0,
        'horaFormateada': _horaCita != null ? _horaCita!.format(context) : '09:00 AM',
      });

      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Registro médico guardado correctamente.')));
      _especificacionController.clear();
      _medicamentoController.clear();
      setState(() {
        _horaCita = null;
        _fechaSeleccionada = DateTime.now();
      });
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
    } finally {
      setState(() => _guardando = false);
    }
  }

  // Sincroniza el evento médico con el itinerario general
  Future<void> _enviarAlItinerario(Map<String, dynamic> medicoData) async {
    try {
      await FirebaseFirestore.instance.collection('itinerarios').add({
        'caballoId': widget.caballoId,
        'tipo': 'Médico (${medicoData['tipo']})',
        'descripcion': '${medicoData['especificacion']} - Aplicar: ${medicoData['medicamento']} (${widget.nombreCaballo})',
        'horaInt': medicoData['horaInt'],
        'minutoInt': medicoData['minutoInt'],
        'horaFormateada': medicoData['horaFormateada'],
        'fechaRegistro': medicoData['fecha'], // Se agenda para el día específico del tratamiento
        'completado': false,
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('¡Evento médico enviado al itinerario de ${widget.nombreCaballo}!')),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error al sincronizar: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('H. Médico: ${widget.nombreCaballo}'),
        backgroundColor: const Color(0xFF0C2540),
        foregroundColor: Colors.white,
      ),
      body: Column(
        children: [
          // Formulario de Registro Médico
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
                        value: _tipoEvento,
                        items: _tipos.map((t) => DropdownMenuItem(value: t, child: Text(t))).toList(),
                        onChanged: (v) => setState(() => _tipoEvento = v!),
                        decoration: const InputDecoration(labelText: 'Tipo de Evento Médico'),
                      ),
                      TextFormField(
                        controller: _especificacionController,
                        decoration: const InputDecoration(labelText: 'Especificaciones / Diagnóstico (Ej. Influenza, Cólico)'),
                        validator: (v) => v!.isEmpty ? 'Requerido' : null,
                      ),
                      TextFormField(
                        controller: _medicamentoController,
                        decoration: const InputDecoration(labelText: 'Medicamento / Dosis (Ej. Triple Avian, 5ml)'),
                        validator: (v) => v!.isEmpty ? 'Requerido' : null,
                      ),
                      Row(
                        children: [
                          Expanded(
                            child: ListTile(
                              contentPadding: EdgeInsets.zero,
                              title: const Text('Fecha:', style: TextStyle(fontSize: 14)),
                              subtitle: Text("${_fechaSeleccionada.day}/${_fechaSeleccionada.month}/${_fechaSeleccionada.year}"),
                              trailing: const Icon(Icons.calendar_today),
                              onTap: () => _seleccionarFecha(context),
                            ),
                          ),
                          Expanded(
                            child: ListTile(
                              contentPadding: EdgeInsets.zero,
                              title: const Text('Hora:', style: TextStyle(fontSize: 14)),
                              subtitle: Text(_horaCita == null ? 'Por defecto' : _horaCita!.format(context)),
                              trailing: const Icon(Icons.access_time),
                              onTap: () => _seleccionarHora(context),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      _guardando
                          ? const CircularProgressIndicator()
                          : ElevatedButton(
                              style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF0A897B), foregroundColor: Colors.white),
                              onPressed: _guardarRegistroMedico,
                              child: const Text('Guardar en Historial'),
                            ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          const Divider(),
          // Lista del Historial en tiempo real
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('caballos')
                  .doc(widget.caballoId)
                  .collection('historial_medico')
                  .orderBy('fecha', descending: true)
                  .snapshots(),
              builder: (context, snapshot) {
                if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
                if (snapshot.data!.docs.isEmpty) return const Center(child: Text('Sin registros médicos en el expediente.'));

                return ListView.builder(
                  itemCount: snapshot.data!.docs.length,
                  itemBuilder: (context, index) {
                    var registro = snapshot.data!.docs[index];
                    Map<String, dynamic> data = registro.data() as Map<String, dynamic>;

                    return Card(
                      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                      child: ListTile(
                        leading: const Icon(Icons.medication, color: Colors.redAccent),
                        title: Text('${data['tipo']}: ${data['especificacion']}'),
                        subtitle: Text('Tratamiento: ${data['medicamento']}\nFecha: ${data['fechaFormateada']} a las ${data['horaFormateada']}'),
                        isThreeLine: true,
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              icon: const Icon(Icons.notification_add, color: Color(0xFF0C2540)),
                              tooltip: 'Sincronizar con Itinerario',
                              onPressed: () => _enviarAlItinerario(data),
                            ),
                            IconButton(
                              icon: const Icon(Icons.delete, color: Colors.redAccent),
                              onPressed: () async {
                                await FirebaseFirestore.instance
                                    .collection('caballos')
                                    .doc(widget.caballoId)
                                    .collection('historial_medico')
                                    .doc(registro.id)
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