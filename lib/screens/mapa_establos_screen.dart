import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class MapaEstablosScreen extends StatefulWidget {
  const MapaEstablosScreen({super.key});

  @override
  State<MapaEstablosScreen> createState() => _MapaEstablosScreenState();
}

class _MapaEstablosScreenState extends State<MapaEstablosScreen> {
  
  // Función para desplegar la información del caballo
  void _mostrarDetallesCaballo(BuildContext context, String caballoId, String nombreCaballo, Map<String, dynamic> caballoData) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (context) {
        return DraggableScrollableSheet(
          initialChildSize: 0.4, // Ajustado a un tamaño más pequeño ya que no hay itinerario
          maxChildSize: 0.6,
          expand: false,
          builder: (context, scrollController) {
            return Padding(
              padding: const EdgeInsets.all(16.0),
              child: ListView(
                controller: scrollController,
                children: [
                  Center(
                    child: Container(width: 50, height: 5, decoration: BoxDecoration(color: Colors.grey[300], borderRadius: BorderRadius.circular(10))),
                  ),
                  const SizedBox(height: 15),
                  Text(
                    'Expediente Integral: $nombreCaballo',
                    style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Color(0xFF0C2540)),
                  ),
                  const Divider(),
                  
                  // Información Completa sacada del Perfil/Registro
                  ListTile(
                    leading: const Icon(Icons.info, color: Color(0xFF0A897B)),
                    title: const Text('Datos Registrados'),
                    subtitle: Text(
                      'Raza: ${caballoData['raza'] ?? 'No especificada'}\n'
                      'Edad: ${caballoData['edad'] ?? 'No especificada'} años\n'
                      'Estado de Salud: ${caballoData['estadoSalud'] ?? 'Sano'}\n'
                      'Ubicación: Establo N° ${caballoData['establoAsignado']}'
                    ),
                  ),
                  
                  const SizedBox(height: 20),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF0C2540), foregroundColor: Colors.white),
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Regresar al Mapa'),
                  )
                ],
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final String uid = FirebaseAuth.instance.currentUser!.uid;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Plano de Establos'),
        backgroundColor: const Color(0xFF0C2540),
        foregroundColor: Colors.white,
      ),
      // Combinamos las lecturas: Primero traemos el límite de establos del usuario en tiempo real
      body: StreamBuilder<DocumentSnapshot>(
        stream: FirebaseFirestore.instance.collection('usuarios').doc(uid).snapshots(),
        builder: (context, usuarioSnapshot) {
          if (!usuarioSnapshot.hasData) return const Center(child: CircularProgressIndicator());
          
          // Solución Error 1: Obtener la cantidad exacta definida en la cuenta (Ej. 3)
          int totalEstablosConfigurados = 0;
          if (usuarioSnapshot.data!.exists && usuarioSnapshot.data!.data() != null) {
            totalEstablosConfigurados = (usuarioSnapshot.data!.data() as Map<String, dynamic>)['total_establos'] ?? 0;
          }

          // Segundo StreamBuilder interno: Escucha la ocupación real de los caballos
          return StreamBuilder<QuerySnapshot>(
            stream: FirebaseFirestore.instance.collection('caballos').snapshots(),
            builder: (context, caballosSnapshot) {
              if (!caballosSnapshot.hasData) return const Center(child: CircularProgressIndicator());

              // Mapeamos qué caballo tiene asignado cada número (Usando la clave correcta: 'establoAsignado')
              Map<int, DocumentSnapshot> mapaOcupacion = {};
              for (var doc in caballosSnapshot.data!.docs) {
                var data = doc.data() as Map<String, dynamic>;
                if (data.containsKey('establoAsignado') && data['establoAsignado'] != null) {
                  int numEstablo = int.tryParse(data['establoAsignado'].toString()) ?? 0;
                  if (numEstablo > 0) {
                    mapaOcupacion[numEstablo] = doc;
                  }
                }
              }

              return Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  children: [
                    // Indicadores visuales estilo layout de Cine
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        Row(children: [Container(width: 18, height: 18, color: Colors.green[400]), const SizedBox(width: 6), const Text('Disponible')]),
                        Row(children: [Container(width: 18, height: 18, color: Colors.grey[400]), const SizedBox(width: 6), const Text('Ocupado')]),
                      ],
                    ),
                    const SizedBox(height: 20),
                    Text(
                      'TOTAL DE INFRAESTRUCTURA: $totalEstablosConfigurados ESTABLOS', 
                      style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Colors.grey, letterSpacing: 1.5)
                    ),
                    const SizedBox(height: 15),
                    
                    // Renderizado dinámico adaptado al total de la cuenta
                    Expanded(
                      child: GridView.builder(
                        itemCount: totalEstablosConfigurados,
                        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 3, // Columnas en horizontal
                          crossAxisSpacing: 12,
                          mainAxisSpacing: 12,
                        ),
                        itemBuilder: (context, index) {
                          int numeroEstabloActual = index + 1;
                          
                          // Solución Error 2: Comprobamos si el número de establo real está ocupado
                          bool estaOcupado = mapaOcupacion.containsKey(numeroEstabloActual);

                          return InkWell(
                            onTap: () {
                              if (estaOcupado) {
                                // Solución Error 3: Al dar clic, extrae toda la info y la manda al BottomSheet
                                var docCaballo = mapaOcupacion[numeroEstabloActual]!;
                                var dataCaballo = docCaballo.data() as Map<String, dynamic>;
                                _mostrarDetallesCaballo(context, docCaballo.id, dataCaballo['nombre'], dataCaballo);
                              } else {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(content: Text('Establo N° $numeroEstabloActual se encuentra totalmente vacío y disponible.')),
                                );
                              }
                            },
                            child: Container(
                              decoration: BoxDecoration(
                                color: estaOcupado ? Colors.grey[400] : Colors.green[400],
                                borderRadius: BorderRadius.circular(12),
                                boxShadow: [const BoxShadow(color: Colors.black12, blurRadius: 4, offset: Offset(2, 2))],
                              ),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  const Icon(Icons.door_sliding_outlined, color: Colors.white, size: 28),
                                  const SizedBox(height: 4),
                                  Text(
                                    'Establo $numeroEstabloActual',
                                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13),
                                  ),
                                  // Solución Error 3: Pintamos el nombre del caballo si está ocupado
                                  if (estaOcupado)
                                    Padding(
                                      padding: const EdgeInsets.symmetric(horizontal: 4.0),
                                      child: Text(
                                        (mapaOcupacion[numeroEstabloActual]!.data() as Map<String, dynamic>)['nombre'],
                                        style: const TextStyle(color: Color(0xFF0C2540), fontSize: 11, fontWeight: FontWeight.bold),
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }
}