/*
 * CLASE: Zona
 *
 * Representa una celda lógica de la cuadrícula 3 x 3.
 * La clase almacena posición, fila, columna y selección.
 * El dibujo de las divisiones recortadas a la silueta se realiza
 * desde Display para no pintar rectángulos fuera de Madrid.
 */

class Zona {

  PApplet app;

  int id;          // Identificador interno: 0 a 8.
  int fila;        // 0 a 2.
  int columna;     // 0 a 2.
  String nombre;

  float x;
  float y;
  float ancho;
  float alto;

  boolean seleccionada = false;
  float valor = -1;
  int colorZona;


  Zona(
    PApplet app,
    int id,
    int fila,
    int columna,
    float x,
    float y,
    float ancho,
    float alto
  ) {
    this.app = app;
    this.id = id;
    this.fila = fila;
    this.columna = columna;
    this.x = x;
    this.y = y;
    this.ancho = ancho;
    this.alto = alto;

    nombre = "Zona " + (id + 1);
    colorZona = app.color(38, 155, 80);
  }


  void establecerValor(float nuevoValor) {
    if (nuevoValor < 0 || nuevoValor > 100) return;
    valor = nuevoValor;
  }


  float obtenerValor() {
    return valor;
  }


  void establecerColor(int nuevoColor) {
    colorZona = nuevoColor;
  }


  int obtenerColor() {
    return colorZona;
  }


  void seleccionar(boolean estado) {
    seleccionada = estado;
  }


  boolean estaSeleccionada() {
    return seleccionada;
  }


  boolean contiene(float px, float py) {
    return px >= x && px <= x + ancho &&
           py >= y && py <= y + alto;
  }


  void actualizarDimensiones(
    float nuevaX,
    float nuevaY,
    float nuevoAncho,
    float nuevoAlto
  ) {
    x = nuevaX;
    y = nuevaY;
    ancho = nuevoAncho;
    alto = nuevoAlto;
  }


  int obtenerId() {
    return id;
  }


  int obtenerFila() {
    return fila;
  }


  int obtenerColumna() {
    return columna;
  }


  String obtenerNombre() {
    return nombre;
  }


  void draw() {
    // Display dibuja la cuadrícula recortada a Madrid.
  }
}
