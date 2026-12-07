/*
 * CLASE: Indicador
 *
 * Guarda los nueve valores de un indicador ambiental.
 * Las zonas se numeran del 1 al 9 en esta clase.
 *
 * Escala de color:
 *   Verde       = Bueno
 *   Verde lima  = Medio bueno
 *   Amarillo    = Medio
 *   Naranja     = Malo
 *   Rojo        = Muy malo
 *
 * El color se interpola continuamente entre esos cinco colores.
 * En aire y tráfico, valor alto significa peor situación.
 * En zonas verdes, valor alto significa mejor situación.
 */

class Indicador {

  static final int AIRE = 0;
  static final int VERDE = 1;
  static final int TRAFICO = 2;

  PApplet app;
  String nombre;
  int tipo;

  float[] valores = new float[9];

  // Colores ordenados de mejor a peor.
  int[] colores = new int[5];

  String[] nombresNiveles = {
    "Bueno",
    "Medio bueno",
    "Medio",
    "Malo",
    "Muy malo"
  };


  Indicador(PApplet app, String nombre, int tipo) {
    this.app = app;
    this.nombre = nombre;
    this.tipo = tipo;

    for (int i = 0; i < valores.length; i++) {
      valores[i] = -1;
    }

    colores[0] = app.color(38, 155, 80);    // Verde
    colores[1] = app.color(164, 198, 57);   // Verde lima
    colores[2] = app.color(244, 216, 61);   // Amarillo
    colores[3] = app.color(242, 140, 40);  // Naranja
    colores[4] = app.color(217, 54, 54);   // Rojo
  }


  void establecerValor(int idZona, float valor) {
    if (idZona < 1 || idZona > 9) return;
    if (Float.isNaN(valor) || Float.isInfinite(valor)) return;
    if (valor < 0 || valor > 100) return;

    valores[idZona - 1] = valor;
  }


  float obtenerValor(int idZona) {
    if (idZona < 1 || idZona > 9) return -1;
    return valores[idZona - 1];
  }


  /*
   * Convierte el valor del indicador en una escala de gravedad.
   * 0 = mejor y 100 = peor.
   */
  float obtenerGravedad(int idZona) {
    float valor = obtenerValor(idZona);
    if (valor < 0) return -1;

    if (tipo == VERDE) {
      return 100 - valor;
    }

    return valor;
  }


  int obtenerNivel(int idZona) {
    float gravedad = obtenerGravedad(idZona);
    if (gravedad < 0) return -1;

    if (gravedad < 20) return 1;
    if (gravedad < 40) return 2;
    if (gravedad < 60) return 3;
    if (gravedad < 80) return 4;
    return 5;
  }


  /*
   * Interpolación continua entre los cinco colores.
   * Así no hay saltos bruscos al pasar de un nivel a otro.
   */
  int obtenerColor(int idZona) {
    float gravedad = obtenerGravedad(idZona);
    if (gravedad < 0) return app.color(115, 130, 145);
    return obtenerColorGravedad(gravedad);
  }


  // Devuelve el color interpolado para una gravedad de 0 a 100.
  // 0 = verde/bueno; 100 = rojo/muy malo.
  int obtenerColorGravedad(float gravedad) {
    gravedad = PApplet.constrain(gravedad, 0, 100);

    float posicion = gravedad / 100.0 * 4.0;
    int indice = PApplet.constrain((int)floor(posicion), 0, 3);
    float mezcla = posicion - indice;

    return app.lerpColor(colores[indice], colores[indice + 1], mezcla);
  }


  String obtenerNombreNivelGravedad(float gravedad) {
    gravedad = PApplet.constrain(gravedad, 0, 100);
    if (gravedad < 20) return nombresNiveles[0];
    if (gravedad < 40) return nombresNiveles[1];
    if (gravedad < 60) return nombresNiveles[2];
    if (gravedad < 80) return nombresNiveles[3];
    return nombresNiveles[4];
  }


  int obtenerColorNivel(int nivel) {
    if (nivel < 1 || nivel > 5) {
      return app.color(115, 130, 145);
    }
    return colores[nivel - 1];
  }


  String obtenerNombreNivel(int idZona) {
    int nivel = obtenerNivel(idZona);
    if (nivel < 1) return "Sin datos";
    return nombresNiveles[nivel - 1];
  }


  float obtenerMediaGlobal() {
    float suma = 0;
    int contador = 0;

    for (int i = 0; i < valores.length; i++) {
      if (valores[i] >= 0) {
        suma += valores[i];
        contador++;
      }
    }

    return contador == 0 ? -1 : suma / contador;
  }


  String obtenerNombre() {
    return nombre;
  }


  int obtenerTipo() {
    return tipo;
  }


  void reiniciar() {
    for (int i = 0; i < valores.length; i++) {
      valores[i] = -1;
    }
  }
}
