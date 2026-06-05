import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'registrar_caballo_screen.dart'; // Importamos la pantalla de registro

class PerfilCaballoScreen extends StatelessWidget {
  const PerfilCaballoScreen({super.key});

  // Función de Eliminación Inteligente en Cascada (Evitar perfiles fantasma)
  Future<void> _eliminarCaballoCompleto(BuildContext context, String caballoId) async {
    try {
      // 1. NUEVO: Borrar todo el historial médico de la subcolección del caballo
      var medicosSnapshot = await FirebaseFirestore.instance
          .collection('caballos')
          .doc(caballoId)
          .collection('historial_medico')
          .get();
          
      for (var doc in medicosSnapshot.docs) {
        await doc.reference.delete();
      }

      // 2. Borrar todas las dietas de la subcolección en Firestore (Gratis)
      var dietasSnapshot = await FirebaseFirestore.instance
          .collection('caballos')
          .doc(caballoId)
          .collection('dietas')
          .get();
          
      for (var doc in dietasSnapshot.docs) {
        await doc.reference.delete();
      }

      // 3. Borrar todas las tareas de este caballo en el itinerario (Gratis)
      var itinerariosSnapshot = await FirebaseFirestore.instance
          .collection('itinerarios')
          .where('caballoId', isEqualTo: caballoId)
          .get();
          
      for (var doc in itinerariosSnapshot.docs) {
        await doc.reference.delete();
      }

      // 4. Finalmente, borrar el expediente principal del caballo (Gratis)
      await FirebaseFirestore.instance.collection('caballos').doc(caballoId).delete();

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('¡Expediente, historial médico, dietas e itinerarios eliminados por completo!')),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error en el borrado en cascada: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Expediente Digital'),
        backgroundColor: const Color(0xFF0D1B2A), // Azul Marino
        foregroundColor: Colors.white,
      ),
      // StreamBuilder escucha a Firestore en tiempo real
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance.collection('caballos').orderBy('fechaRegistro', descending: true).snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(child: Text('Ocurrió un error al cargar los datos.'));
          }
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.data!.docs.isEmpty) {
            return const Center(child: Text('No hay caballos registrados aún.'));
          }

          return ListView.builder(
            itemCount: snapshot.data!.docs.length,
            itemBuilder: (context, index) {
              var caballo = snapshot.data!.docs[index];
              return Card(
                margin: const EdgeInsets.symmetric(horizontal: 15, vertical: 8),
                child: ListTile(
                  leading: const CircleAvatar(
                    backgroundColor: Color(0xFFE0E0E0),
                    child: Icon(Icons.pets, color: Color(0xFF0B6623)), // Icono de patita/caballo
                  ),
                  title: Text(caballo['nombre'], style: const TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: Text('Raza: ${caballo['raza']} • Establo: ${caballo['establoAsignado']}'),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: const Color(0xFFE8F5E9),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          caballo['estadoSalud'],
                          style: const TextStyle(color: Color(0xFF0B6623), fontWeight: FontWeight.bold, fontSize: 12),
                        ),
                      ),
                      const SizedBox(width: 8),
                      IconButton(
                        icon: const Icon(Icons.delete_outline, color: Colors.redAccent),
                        onPressed: () async {
                          // Llamamos al método que borra el caballo junto a sus subcolecciones e itinerarios
                          await _eliminarCaballoCompleto(context, caballo.id);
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
      // Botón flotante para ir a registrar un caballo
      floatingActionButton: FloatingActionButton(
        backgroundColor: const Color(0xFF0B6623), // Verde Esmeralda
        foregroundColor: Colors.white,
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const RegistrarCaballoScreen()),
          );
        },
        child: const Icon(Icons.add),
      ),
    );
  }
}