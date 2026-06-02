# FileVault 🗂️🔒

**FileVault** es un gestor de archivos moderno para dispositivos móviles, diseñado con una interfaz premium (glassmorphism, animaciones suaves, Material Design 3) con un enfoque total en la privacidad y la velocidad.

Permite organizar, buscar y reproducir archivos locales (imágenes, videos, audios, documentos) sin necesidad de conexión a internet, y protege el acceso mediante un sistema de inicio de sesión con cuenta local.

---

## ✨ Características Principales

- 🔐 **Seguridad Integrada**: Pantalla de login obligatoria con validación de credenciales guardadas localmente de manera segura.
- 🎨 **Diseño Premium**: Interfaz moderna usando _Glassmorphism_, sombras dinámicas y micro-animaciones en todas las transiciones (creado con Flutter).
- 📂 **Organización Inteligente**: Clasificación automática en: **Imágenes, Videos, Audios y Documentos**.
- 🔍 **Búsqueda Ultrarrápida**: Indexación de archivos locales en segundo plano para obtener resultados instantáneos.
- 📺 **Visores Nativos**:
  - Visor interactivo de Imágenes (Zoom, Swipe).
  - Reproductor integrado de Video y Audio.
- ⭐ **Favoritos y Recientes**: Acceso rápido a los archivos que más importan.
- 🛠️ **Operaciones de Archivo**: Copiar, Mover, Eliminar y Crear carpetas de forma masiva (selección múltiple).

---

## 🚀 Requisitos e Instalación

- **Requisitos:** Android 8.0+ / iOS 14.0+
- **Permisos:** Acceso al almacenamiento de archivos.

### Ejecución en desarrollo

1. Clona este repositorio.
2. Descarga las dependencias: `flutter pub get`
3. Ejecuta la aplicación: `flutter run`

*(Nota: Asegúrate de probar en un dispositivo físico para que el gestor de archivos pueda escanear archivos reales, los emuladores suelen estar vacíos).*

---


## 🛠️ Tecnologías Usadas

- [**Flutter**](https://flutter.dev/) - Framework UI multiplataforma.
- [**Dart**](https://dart.dev/) - Lenguaje de programación.
- **GoRouter** - Gestión avanzada de rutas.
- **Bloc / Cubit** - Gestión de estado.
- **Sqflite** - Base de datos local para indexación.
- **SharedPreferences** - Guardado seguro de credenciales de usuario.

---

*Construido con pasión para organizar tu vida digital.*
