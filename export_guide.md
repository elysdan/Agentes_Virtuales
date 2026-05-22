# Guía de Exportación: Virtual Dev Studio

Para convertir tu proyecto de Godot en un ejecutable final (.exe para Windows, binario para Linux, .app para Mac, o .apk para Android), debes seguir dos fases importantes. 

> [!WARNING]
> **El problema del Servidor (Backend)**
> Actualmente tu aplicación está dividida en dos: el Frontend (Godot) y el Backend (FastAPI Python). Si exportas el juego, el juego **aún intentará conectarse a `http://127.0.0.1:8000/api/chat`**.
>
> Para que los ejecutables (especialmente Android) funcionen en otras computadoras o celulares sin tener que instalar Python, **necesitas subir tu backend a la nube** (por ejemplo, a Render, Heroku, Railway o AWS) y cambiar la URL en `MainManager.gd` para que apunte a tu servidor en la nube.

---

## 🛠️ Fase 1: Preparar Godot para Exportar

1. **Descargar Plantillas de Exportación:**
   - Abre tu proyecto en el editor de Godot.
   - Ve al menú superior y selecciona **Editor** -> **Administrar plantillas de exportación...** (Manage Export Templates).
   - Haz clic en **Descargar e Instalar** (Download and Install) para obtener las plantillas de tu versión actual.

2. **Configurar los Ajustes de Exportación:**
   - Ve al menú **Proyecto** -> **Exportar...** (Export).
   - Se abrirá una ventana. Haz clic en **Añadir...** (Add...) en la parte superior.

---

## 💻 Fase 2: Exportar a PC (Windows, Linux, Mac)

### Para Windows (Desktop)
1. En la ventana de Exportar, haz clic en **Añadir...** y elige **Windows Desktop**.
2. A la derecha, verás muchas opciones. Lo más importante es dejar todo por defecto o elegir un icono si tienes uno (en formato `.ico`).
3. Haz clic en el botón inferior **Exportar Proyecto** (Export Project).
4. Elige una carpeta de destino (ej. `exportaciones/windows/`) y guarda el archivo `.exe`.

### Para Linux/X11
1. Haz clic en **Añadir...** y elige **Linux/X11**.
2. Haz clic en **Exportar Proyecto**.
3. Elige una carpeta (ej. `exportaciones/linux/`) y guárdalo. Godot generará un archivo binario ejecutable (ej. `VirtualDevStudio.x86_64`).

### Para macOS
1. Haz clic en **Añadir...** y elige **macOS**.
2. Haz clic en **Exportar Proyecto**.
3. *Nota:* Apple tiene políticas estrictas. Si compilas para Mac desde Linux/Windows, el archivo `.zip` generado contendrá el `.app`, pero los usuarios de Mac tendrán que darle permisos especiales para abrirlo al no estar firmado por un desarrollador de Apple.

---

## 📱 Fase 3: Exportar a Android

Exportar a Android es un poco más complejo porque requiere dependencias externas de Google.

1. **Instalar Dependencias Previas:**
   - Necesitas instalar el **Java Development Kit (JDK 17)**.
   - Necesitas instalar el **Android SDK** (lo más fácil es instalar Android Studio y descargar el SDK desde ahí).

2. **Configurar las Rutas en Godot:**
   - Ve al menú **Editor** -> **Configuración del Editor...** (Editor Settings).
   - En el panel izquierdo, baja hasta **Export** -> **Android**.
   - Llena las rutas de:
     - *Java SDK Path* (La ruta donde se instaló tu JDK).
     - *Android SDK Path* (La ruta donde instalaste el SDK de Android).
     - *Debug Keystore* (Una llave de firmas obligatoria. Godot te proporciona comandos en su documentación oficial para generarla automáticamente usando `keytool`).

3. **Crear el APK:**
   - Ve a **Proyecto** -> **Exportar...**.
   - Haz clic en **Añadir...** y elige **Android**.
   - En las opciones de la derecha, asegúrate de marcar los permisos necesarios (para esta app, requieres el permiso **Internet** ya que se conecta al backend).
   - Haz clic en **Exportar Proyecto** y guarda tu archivo `.apk`.

---

> [!TIP]
> Si solo quieres probarlo en tu propio celular Android rápidamente y estás en la misma red WiFi, puedes cambiar temporalmente la IP en `MainManager.gd` de `127.0.0.1` a la IP local de tu computadora (ej. `192.168.1.50`), exportar el APK y usarlo mientras mantienes el servidor FastAPI encendido en tu PC.
