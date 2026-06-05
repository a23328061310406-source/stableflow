import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'login_screen.dart';
import 'perfil_caballo_screen.dart';
import 'itinerario_screen.dart';
import 'dieta_caballo_screen.dart';
import 'medico_caballo_screen.dart';
import 'package:stableflow/screens/mapa_establos_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({Key? key}) : super(key: key);

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  bool _cargandoConfiguracion = true;
  bool _necesitaConfigurarCapacidad = true;
  int _cantidadEstablos = 0;

  final TextEditingController _establosController = TextEditingController();

  // Paleta de colores oficial, limpia y de alto contraste bajo el sol
  final Color azulMarino = const Color(0xFF0C2540);
  final Color verdeEsmeralda = const Color(0xFF0A897B);
  final Color fondoGrisClaro = const Color(0xFFF8FAFC);

  @override
  void initState() {
    super.initState();
    _verificarConfiguracionEstablos();
  }

  // Consulta en Firestore si este usuario ya definió su capacidad de establos
  void _verificarConfiguracionEstablos() async {
    User? user = _auth.currentUser;
    if (user != null) {
      try {
        DocumentSnapshot doc = await _firestore.collection('usuarios').doc(user.uid).get();
        if (doc.exists && doc.data() != null) {
          Map<String, dynamic> datos = doc.data() as Map<String, dynamic>;
          if (datos.containsKey('total_establos')) {
            setState(() {
              _cantidadEstablos = datos['total_establos'];
              _necesitaConfigurarCapacidad = false;
            });
          }
        }
      } catch (e) {
        debugPrint("Error al verificar configuración: $e");
      }
    }
    setState(() => _cargandoConfiguracion = false);
  }

  // Guarda la capacidad inicial en la base de datos de Firebase
  void _guardarConfiguracionInicial() async {
    int? cantidad = int.tryParse(_establosController.text.trim());
    if (cantidad == null || cantidad <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Por favor, ingresa un número de establos válido mayor a 0.')),
      );
      return;
    }

    setState(() => _cargandoConfiguracion = true);
    User? user = _auth.currentUser;
    if (user != null) {
      try {
        await _firestore.collection('usuarios').doc(user.uid).set({
          'email': user.email,
          'total_establos': cantidad,
          'fecha_registro': FieldValue.serverTimestamp(),
        });
        setState(() {
          _cantidadEstablos = cantidad;
          _necesitaConfigurarCapacidad = false;
        });
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error al guardar: $e'), backgroundColor: Colors.redAccent),
        );
      }
    }
    setState(() => _cargandoConfiguracion = false);
  }

  void _cerrarSesion() async {
    await _auth.signOut();
    if (!mounted) return;
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (context) => const LoginScreen()),
    );
  }

  // Muestra una lista rápida de caballos en la parte inferior para seleccionar uno (Dieta)
  void _mostrarSelectorCaballosParaDieta() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return Container(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Selecciona un Caballo',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: azulMarino),
              ),
              const SizedBox(height: 10),
              Flexible(
                child: StreamBuilder<QuerySnapshot>(
                  stream: _firestore.collection('caballos').orderBy('fechaRegistro', descending: true).snapshots(),
                  builder: (context, snapshot) {
                    if (snapshot.hasError) {
                      return const Center(child: Text('Error al cargar caballos.'));
                    }
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Center(child: CircularProgressIndicator());
                    }
                    if (snapshot.data!.docs.isEmpty) {
                      return const Center(child: Text('No hay caballos registrados aún.'));
                    }

                    return ListView.builder(
                      shrinkWrap: true,
                      itemCount: snapshot.data!.docs.length,
                      itemBuilder: (context, index) {
                        var caballo = snapshot.data!.docs[index];
                        return ListTile(
                          leading: CircleAvatar(
                            backgroundColor: verdeEsmeralda.withOpacity(0.1),
                            child: Icon(Icons.pets, color: verdeEsmeralda),
                          ),
                          title: Text(caballo['nombre'], style: const TextStyle(fontWeight: FontWeight.bold)),
                          subtitle: Text('Raza: ${caballo['raza']}'),
                          onTap: () {
                            Navigator.pop(context); // Cierra el modal inferior
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => DietaCaballoScreen(
                                  caballoId: caballo.id, 
                                  nombreCaballo: caballo['nombre'],
                                ),
                              ),
                            );
                          },
                        );
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  // Muestra una lista rápida de caballos en la parte inferior para seleccionar uno (Médico)
  void _mostrarSelectorCaballosParaMedico() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return Container(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Selecciona un Caballo para Control Médico',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: azulMarino),
              ),
              const SizedBox(height: 10),
              Flexible(
                child: StreamBuilder<QuerySnapshot>(
                  stream: _firestore.collection('caballos').orderBy('fechaRegistro', descending: true).snapshots(),
                  builder: (context, snapshot) {
                    if (snapshot.hasError) {
                      return const Center(child: Text('Error al cargar caballos.'));
                    }
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Center(child: CircularProgressIndicator());
                    }
                    if (snapshot.data!.docs.isEmpty) {
                      return const Center(child: Text('No hay caballos registrados aún.'));
                    }

                    return ListView.builder(
                      shrinkWrap: true,
                      itemCount: snapshot.data!.docs.length,
                      itemBuilder: (context, index) {
                        var caballo = snapshot.data!.docs[index];
                        return ListTile(
                          leading: CircleAvatar(
                            backgroundColor: verdeEsmeralda.withOpacity(0.1),
                            child: Icon(Icons.pets, color: verdeEsmeralda),
                          ),
                          title: Text(caballo['nombre'], style: const TextStyle(fontWeight: FontWeight.bold)),
                          subtitle: Text('Raza: ${caballo['raza']}'),
                          onTap: () {
                            Navigator.pop(context); // Cierra el modal inferior
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => MedicoCaballoScreen(
                                  caballoId: caballo.id, 
                                  nombreCaballo: caballo['nombre'],
                                ),
                              ),
                            );
                          },
                        );
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_cargandoConfiguracion) {
      return Scaffold(
        body: Center(child: CircularProgressIndicator(color: verdeEsmeralda)),
      );
    }

    // Si es la primera vez, se le fuerza a ingresar la capacidad de las caballerizas
    if (_necesitaConfigurarCapacidad) {
      return _construirPantallaConfiguracionInicial();
    }

    // Si ya está configurado, entra directo al Dashboard Profesional
    return _construirDashboardPrincipal();
  }

  // INTERFAZ 1: CONFIGURACIÓN DE CAPACIDAD PRIMERA VEZ
  Widget _construirPantallaConfiguracionInicial() {
    return Scaffold(
      backgroundColor: fondoGrisClaro,
      appBar: AppBar(
        title: const Text('Configuración Inicial', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 20)),
        backgroundColor: azulMarino,
        centerTitle: true,
      ),
      body: Padding(
        padding: const EdgeInsets.all(28.0),
        child: Center(
          child: SingleChildScrollView(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Icon(Icons.gite_outlined, size: 80, color: verdeEsmeralda),
                const SizedBox(height: 24),
                Text(
                  'Capacidad del Establo',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: azulMarino),
                ),
                const SizedBox(height: 12),
                Text(
                  'Antes de comenzar, define con cuántos establos o pesebres físicos cuentas en total. Esto nos permitirá calcular la disponibilidad real.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 14, color: Colors.grey.shade600, height: 1.4),
                ),
                const SizedBox(height: 32),
                TextFormField(
                  controller: _establosController,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: 'Número Total de Establos',
                    prefixIcon: Icon(Icons.pin, color: azulMarino),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                    hintText: 'Ejemplo: 15',
                  ),
                ),
                const SizedBox(height: 24),
                ElevatedButton(
                  onPressed: _guardarConfiguracionInicial,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: azulMarino,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: const Text('Confirmar y Entrar', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // INTERFAZ 2: DASHBOARD PROFESIONAL (Basado en el documento de requerimientos)
  Widget _construirDashboardPrincipal() {
    return Scaffold(
      backgroundColor: fondoGrisClaro,
      appBar: AppBar(
        title: const Text('StableFlow Dashboard', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        backgroundColor: azulMarino,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.logout_outlined, color: Colors.white),
            tooltip: 'Cerrar Sesión',
            onPressed: _cerrarSesion,
          )
        ],
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Banner sutil con información de capacidad actual de la cuenta
          Container(
            width: double.infinity,
            color: azulMarino,
            padding: const EdgeInsets.only(left: 20, right: 20, bottom: 20, top: 5),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Infraestructura activa:',
                  style: TextStyle(color: Colors.white.withOpacity(0.8), fontSize: 14),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                  decoration: BoxDecoration(
                    color: verdeEsmeralda.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: verdeEsmeralda, width: 1),
                  ),
                  child: Text(
                    '$_cantidadEstablos Establos Totales',
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13),
                  ),
                ),
              ],
            ),
          ),
          
          // Cuadrícula de funciones según el Diagrama de Flujo del proyecto
          Expanded(
            child: GridView.count(
              crossAxisCount: 2,
              padding: const EdgeInsets.all(20),
              crossAxisSpacing: 16,
              mainAxisSpacing: 16,
              children: [
                _crearTarjetaModulo('Perfil Caballo', Icons.pets_outlined, 'Expediente digital', () {
                  Navigator.push(context, MaterialPageRoute(builder: (context) => const PerfilCaballoScreen()));
                }),
                _crearTarjetaModulo('Itinerario', Icons.calendar_today_outlined, 'Calendario diario', () {
                  Navigator.push(context, MaterialPageRoute(builder: (context) => const ItinerarioScreen()));
                }),
                _crearTarjetaModulo('Control Dietas', Icons.restaurant_outlined, 'Porciones y paja', _mostrarSelectorCaballosParaDieta),
                _crearTarjetaModulo('Historial Médico', Icons.medical_services_outlined, 'Vacunas y alertas', _mostrarSelectorCaballosParaMedico),
                _crearTarjetaModulo('Mapa Establos', Icons.map_outlined, 'Disponibilidad gráfica', () {
                  Navigator.push(context, MaterialPageRoute(builder: (context) => const MapaEstablosScreen()));
                }),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _crearTarjetaModulo(String titulo, IconData icono, String subtitulo, VoidCallback accion) {
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: Colors.grey.shade200, width: 1),
      ),
      color: Colors.white,
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: accion,
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: verdeEsmeralda.withOpacity(0.08),
                  shape: BoxShape.circle,
                ),
                child: Icon(icono, size: 28, color: verdeEsmeralda),
              ),
              const SizedBox(height: 14),
              Text(
                titulo,
                textAlign: TextAlign.center,
                style: TextStyle(fontWeight: FontWeight.bold, color: azulMarino, fontSize: 15),
              ),
              const SizedBox(height: 4),
              Text(
                subtitulo,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 12, color: Colors.grey),
              ),
            ],
          ),
        ),
      ),
    );
  }
}