/*
 * CLASE: ConexionArduino
 *
 * Lee el puerto serie directamente desde actualizar().
 * No depende de serialEvent(), que era una posible fuente
 * de problemas en la recepción de los eventos.
 *
 * Protocolo esperado:
 * aire,verde,trafico,pot,reset,x,y,sw
 *
 * Cada línea debe terminar en salto de línea (\n).
 *
 * Para los botones con INPUT_PULLUP:
 * 1 = pulsado
 * 0 = liberado
 */

class ConexionArduino {

  PApplet app;
  Serial puerto;
  String puertoCOM;
  int velocidad;

  boolean conectado = false;
  String bufferEntrada = "";

  int estadoAire = 0;
  int estadoVerde = 0;
  int estadoTrafico = 0;
  int estadoReset = 0;
  int estadoJoystickSW = 0;

  int valorPotenciometro = 512;
  int valorJoystickX = 512;
  int valorJoystickY = 512;

  boolean eventoAire = false;
  boolean eventoVerde = false;
  boolean eventoTrafico = false;
  boolean eventoReset = false;
  boolean eventoJoystick = false;

  int lineasRecibidas = 0;


  ConexionArduino(PApplet app, int velocidad, String puertoCOM) {
    this.app = app;
    this.velocidad = velocidad;
    this.puertoCOM = puertoCOM;
    conectar();
  }


  void conectar() {
    PApplet.println("--------------------------------");
    PApplet.println("CONEXIÓN ARDUINO");
    PApplet.println("Puerto solicitado: " + puertoCOM);
    PApplet.println("Velocidad: " + velocidad);

    try {
      String[] disponibles = Serial.list();

      PApplet.println("Puertos disponibles:");
      for (int i = 0; i < disponibles.length; i++) {
        PApplet.println("  " + disponibles[i]);
      }

      puerto = new Serial(app, puertoCOM, velocidad);
      puerto.clear();
      conectado = true;

      PApplet.println("Puerto serie abierto correctamente.");
      PApplet.println("--------------------------------");
    }
    catch (Exception e) {
      puerto = null;
      conectado = false;
      PApplet.println("ERROR al abrir Arduino: " + e.getMessage());
      PApplet.println("--------------------------------");
    }
  }


  /*
   * Lee todos los caracteres disponibles.
   * Cada vez que encuentra '\n', procesa una trama completa.
   */
  void actualizar() {
    if (!conectado || puerto == null) return;

    while (puerto.available() > 0) {
      char caracter = (char)puerto.read();

      if (caracter == '\n') {
        String linea = bufferEntrada.trim();
        bufferEntrada = "";

        if (linea.length() > 0) {
          procesarLinea(linea);
        }
      } else if (caracter != '\r') {
        bufferEntrada += caracter;

        // Evita que una trama corrupta haga crecer el buffer
        // indefinidamente.
        if (bufferEntrada.length() > 200) {
          bufferEntrada = "";
          PApplet.println("Trama serie demasiado larga; se descarta.");
        }
      }
    }
  }


  void procesarLinea(String linea) {
    try {
      String[] datos = PApplet.split(linea, ',');

      if (datos.length != 8) {
        PApplet.println("Trama incorrecta: " + linea);
        return;
      }

      int nuevoAire = Integer.parseInt(datos[0].trim());
      int nuevoVerde = Integer.parseInt(datos[1].trim());
      int nuevoTrafico = Integer.parseInt(datos[2].trim());
      int nuevoPot = Integer.parseInt(datos[3].trim());
      int nuevoReset = Integer.parseInt(datos[4].trim());
      int nuevoX = Integer.parseInt(datos[5].trim());
      int nuevoY = Integer.parseInt(datos[6].trim());
      int nuevoSW = Integer.parseInt(datos[7].trim());

      // Flanco de liberado a pulsado.
      if (estadoAire == 0 && nuevoAire == 1) eventoAire = true;
      if (estadoVerde == 0 && nuevoVerde == 1) eventoVerde = true;
      if (estadoTrafico == 0 && nuevoTrafico == 1) eventoTrafico = true;
      if (estadoReset == 0 && nuevoReset == 1) eventoReset = true;
      if (estadoJoystickSW == 0 && nuevoSW == 1) eventoJoystick = true;

      estadoAire = nuevoAire;
      estadoVerde = nuevoVerde;
      estadoTrafico = nuevoTrafico;
      estadoReset = nuevoReset;
      estadoJoystickSW = nuevoSW;

      valorPotenciometro = PApplet.constrain(nuevoPot, 0, 1023);
      valorJoystickX = PApplet.constrain(nuevoX, 0, 1023);
      valorJoystickY = PApplet.constrain(nuevoY, 0, 1023);

      lineasRecibidas++;

      // Mensaje de diagnóstico limitado para no saturar consola.
      if (lineasRecibidas == 1 || lineasRecibidas % 100 == 0) {
        PApplet.println("Arduino: " + linea);
      }
    }
    catch (Exception e) {
      PApplet.println("No se pudo interpretar: " + linea);
      PApplet.println(e.getMessage());
    }
  }


  boolean pulsarAire() {
    if (!eventoAire) return false;
    eventoAire = false;
    return true;
  }


  boolean pulsarVerde() {
    if (!eventoVerde) return false;
    eventoVerde = false;
    return true;
  }


  boolean pulsarTrafico() {
    if (!eventoTrafico) return false;
    eventoTrafico = false;
    return true;
  }


  boolean pulsarReset() {
    if (!eventoReset) return false;
    eventoReset = false;
    return true;
  }


  boolean pulsarJoystick() {
    if (!eventoJoystick) return false;
    eventoJoystick = false;
    return true;
  }


  int obtenerPotenciometro() {
    return valorPotenciometro;
  }


  int obtenerJoystickX() {
    return valorJoystickX;
  }


  int obtenerJoystickY() {
    return valorJoystickY;
  }


  boolean estaConectado() {
    return conectado && puerto != null;
  }


  void cerrarConexion() {
    if (puerto != null) {
      puerto.stop();
      puerto = null;
    }
    conectado = false;
  }
}
