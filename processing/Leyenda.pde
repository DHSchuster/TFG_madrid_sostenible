/*
 * CLASE: Leyenda
 *
 * Representa la escala ambiental de cinco colores.
 * La barra muestra una transición continua entre los colores.
 */

class Leyenda {

  PApplet app;
  String titulo;

  int[] colores = new int[5];

  String[] nombres = {
    "Muy bueno",
    "Bueno",
    "Medio",
    "Malo",
    "Muy malo"
  };


  Leyenda(PApplet app) {
    this.app = app;
    titulo = "ESCALA AMBIENTAL";

    colores[0] = app.color(38, 155, 80);
    colores[1] = app.color(164, 198, 57);
    colores[2] = app.color(244, 216, 61);
    colores[3] = app.color(242, 140, 40);
    colores[4] = app.color(217, 54, 54);
  }


  void establecerTitulo(String nuevoTitulo) {
    titulo = nuevoTitulo;
  }


  void draw(float x, float y) {
    app.pushStyle();

    float ancho = 250;
    float alto = 132;

    app.noStroke();
    app.fill(10, 15, 25, 225);
    app.rect(x, y, ancho, alto, 9);

    app.fill(245);
    app.textAlign(PApplet.LEFT, PApplet.CENTER);
    app.textSize(12);
    app.text(titulo, x + 13, y + 18);

    // Barra con interpolación de color continua.
    float barraX = x + 13;
    float barraY = y + 38;
    float barraAncho = ancho - 26;
    float barraAlto = 13;

    for (int i = 0; i < 100; i++) {
      float posicion = i / 99.0;
      float escala = posicion * 4.0;
      int indice = PApplet.constrain((int)floor(escala), 0, 3);
      float mezcla = escala - indice;
      int c = app.lerpColor(colores[indice], colores[indice + 1], mezcla);

      app.stroke(c);
      float px = barraX + posicion * barraAncho;
      app.line(px, barraY, px, barraY + barraAlto);
    }

    app.noStroke();
    app.fill(225);
    app.textSize(12);
    app.textAlign(PApplet.LEFT, PApplet.TOP);
    app.text("Muy bueno", barraX, barraY + 19);
    app.textAlign(PApplet.CENTER, PApplet.TOP);
    app.text("Medio", barraX + barraAncho / 2, barraY + 19);
    app.textAlign(PApplet.RIGHT, PApplet.TOP);
    app.text("Muy malo", barraX + barraAncho, barraY + 19);

    // Nombres de los cinco niveles.
    app.textAlign(PApplet.LEFT, PApplet.TOP);
    app.textSize(12);
    for (int i = 0; i < 5; i++) {
      float py = y + 83 + (i % 2) * 15;
      float px = x + 13 + (i * 47);

      app.fill(colores[i]);
      app.circle(px + 3, py + 4, 6);

      app.fill(225);
      app.text(nombres[i], px + 9, py);
    }

    app.popStyle();
  }
}
