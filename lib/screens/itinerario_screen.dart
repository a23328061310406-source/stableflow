import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'registrar_actividad_screen.dart';

class ItinerarioScreen extends StatefulWidget {
  const ItinerarioScreen({super.key});

  @override
  State<ItinerarioScreen> createState() => _ItinerarioScreenState();
}

class _ItinerarioScreenState extends State<ItinerarioScreen> {
  
  // Función matemática que calcula cuántos minutos quedan para la tarea hoy
  int _calcularMinutosRestantes(int horaTarea, int minutoTarea) {
    final ahora = DateTime.now();
    final horaDestino = DateTime(ahora.year, ahora.month, ahora.day, horaTarea, minutoTarea);
    
    // Retorna la diferencia en minutos
    return horaDestino.difference(ahora).inMinutes;
  }

  // Genera el texto dinámico del cronómetro en cuenta regresiva
  String _obtenerTextoCuentaRegresiva(int minutosRestantes) {
    if (minutosRestantes < 0) {
      int retraso = minutosRestantes.abs();
      if (retraso < 60) return 'Hace $retraso min (¡RETRASADO!)';
      return 'Hace ${retraso ~/ 60}h ${retraso % 60}m (¡RETRASADO!)';
    }
    if (minutosRestantes == 0) return '¡Toca hacerlo AHORA!';
    if (minutosRestantes < 60) return 'Quedan $minutosRestantes min';
    
    int horas = minutosRestantes ~/ 60;
    int mins = minutosRestantes % 60;
    return 'Quedan ${horas}h ${mins}m';
  }

  // Determina el color de la tarjeta según la proximidad
  Color _obtenerColorPrioridad(int minutosRestantes, bool completado) {
    if (completado) return Colors.grey.shade400; // Si ya se hizo, color neutro
    if (minutosRestantes <= 30) return Colors.red.shade100; // Urgente o retrasado (Rojo sutil)
    if (minutosRestantes <= 120) return Colors.amber.shade100; // Próximo (Amarillo sutil)
    return Colors.green.shade50; // Con tiempo de sobra (Verde sutil)
  }

  Color _obtenerColorBordePrioridad(int minutosRestantes, bool completado) {
    if (completado) return Colors.grey;
    if (minutosRestantes <= 30) return Colors.red;
    if (minutosRestantes <= 120) return Colors.amber.shade800;
    return Colors.green;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Itinerario de Urgencias'),
        backgroundColor: const Color(0xFF0C2540),
        foregroundColor: Colors.white,
      ),
      // El StreamBuilder lee Firestore en tiempo real
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance.collection('itinerarios').snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) return const Center(child: Text('Error al cargar la agenda.'));
          if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
          if (snapshot.data!.docs.isEmpty) return const Center(child: Text('No hay actividades programadas.'));

          // Transformamos y ORDENAMOS la lista dinámicamente en memoria de la app
          List<DocumentSnapshot> listaTareas = snapshot.data!.docs;

          // Stream periódico ingenioso para forzar a la pantalla a recalcular los cronómetros cada 60 segundos
          return StreamBuilder<int>(
            stream: Stream.periodic(const Duration(minutes: 1), (count) => count),
            builder: (context, _) {
              
              // Algoritmo de Ordenamiento: Las tareas ya completadas van al final, 
              // y las pendientes se ordenan de la más pronta (menor tiempo restante) a la más lejana.
              listaTareas.sort((a, b) {
                bool compA = a['completado'] ?? false;
                bool compB = b['completado'] ?? false;
                
                if (compA != compB) return compA ? 1 : -1; // Mandar completados abajo

                int minA = _calcularMinutosRestantes(a['horaInt'], a['minutoInt']);
                int minB = _calcularMinutosRestantes(b['horaInt'], b['minutoInt']);
                return minA.compareTo(minB); // El menor tiempo restante va primero
              });

              return ListView.builder(
                itemCount: listaTareas.length,
                itemBuilder: (context, index) {
                  var tarea = listaTareas[index];
                  bool completado = tarea['completado'] ?? false;
                  
                  int minutosRestantes = _calcularMinutosRestantes(tarea['horaInt'], tarea['minutoInt']);

                  return Card(
                    margin: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                    elevation: 0,
                    // Aplicamos el color de alerta dinámico
                    color: _obtenerColorPrioridad(minutosRestantes, completado),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                      side: BorderSide(
                        color: _obtenerColorBordePrioridad(minutosRestantes, completado), 
                        width: 1.5
                      ),
                    ),
                    child: ListTile(
                      leading: Icon(
                        tarea['tipo'] == 'Alimentación' ? Icons.restaurant : Icons.calendar_today,
                        color: completado ? Colors.grey : const Color(0xFF0C2540),
                      ),
                      title: Text(
                        tarea['descripcion'], 
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          decoration: completado ? TextDecoration.lineThrough : null,
                          color: completado ? Colors.grey.shade700 : const Color(0xFF0C2540)
                        )
                      ),
                      // Mostramos la hora original elegida y la cuenta regresiva matemática
                      subtitle: Text(
                        'Hora: ${tarea['horaFormateada']}\n${_obtenerTextoCuentaRegresiva(minutosRestantes)}',
                        style: TextStyle(
                          color: completado ? Colors.grey.shade600 : Colors.black87,
                          fontWeight: minutosRestantes <= 30 && !completado ? FontWeight.bold : FontWeight.normal
                        ),
                      ),
                      isThreeLine: true,
                      trailing: IconButton(
                        icon: Icon(
                          completado ? Icons.check_circle : Icons.radio_button_unchecked,
                          color: completado ? Colors.grey.shade700 : const Color(0xFF0A897B),
                          size: 28,
                        ),
                        onPressed: () {
                          FirebaseFirestore.instance.collection('itinerarios').doc(tarea.id).update({
                            'completado': !completado,
                          });
                        },
                      ),
                    ),
                  );
                },
              );
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: const Color(0xFF0A897B),
        foregroundColor: Colors.white,
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const RegistrarActividadScreen()),
          );
        },
        child: const Icon(Icons.add_task),
      ),
    );
  }
}