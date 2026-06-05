# StableFlow 🐴

## Descripción del Proyecto
**StableFlow** es una aplicación móvil diseñada para optimizar la gestión operativa, el control de infraestructura y el monitoreo de salud en complejos ecuestres y ranchos. 

La plataforma permite a los administradores visualizar en tiempo real la ocupación de sus instalaciones mediante un plano interactivo y dinámico, registrar expedientes integrales de los equinos (raza, edad, estado de salud) y consultar la asignación de infraestructura de manera centralizada, eliminando los procesos manuales en papel.

## Características Principales
* **Autenticación Segura:** Acceso controlado mediante Firebase Authentication.
* **Plano de Establos Interactivo:** Cuadrícula (*GridView*) en tiempo real que muestra la disponibilidad (Verde = Disponible, Gris = Ocupado) basada en la configuración de la cuenta del usuario (`total_establos`).
* **Expediente Integral:** Hoja desplegable (*BottomSheet*) que muestra la ficha técnica e identificativa de cada caballo directamente desde Cloud Firestore.
* **Avisos en Tiempo Real:** Notificaciones instantáneas (*SnackBars*) sobre el estado de los establos desocupados.

## Requisitos del Sistema
* Flutter SDK (Versión estable)
* Dart SDK
* Dispositivo móvil o emulador con Android 8.0 (API 26) o superior.
* Conexión activa a Internet.

## Instrucciones de Instalación y Uso

1.  **Clonar el repositorio:**
    ```bash
    git clone [https://github.com/TU_USUARIO/stableflow.git](https://github.com/TU_USUARIO/stableflow.git)
    cd stableflow
    ```

2.  **Instalar las dependencias de Flutter:**
    ```bash
    flutter pub get
    ```

3.  **Configurar Firebase (Opcional para desarrollo local):**
    * Asegúrate de contar con el archivo `google-services.json` en la ruta `android/app/` vinculado a tu consola de Firebase.

4.  **Ejecutar la aplicación:**
    Conecta tu dispositivo físico o inicia un emulador y ejecuta:
    ```bash
    flutter run
    ```

## Tecnologías Utilizadas
* **Framework:** Flutter & Dart
* **Base de Datos y Autenticación:** Firebase (Cloud Firestore & Firebase Auth)
*
