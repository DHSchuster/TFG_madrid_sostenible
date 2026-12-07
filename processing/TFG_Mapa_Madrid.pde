/*
 * TFG - MAPA MADRID
 * Archivo principal del sketch.
 *
 * Controles:
 * 1 = Calidad del aire
 * 2 = Zonas verdes
 * 3 = Tráfico
 * 0 = Vista general
 * Flechas = Mover la selección por las nueve zonas
 * R = Reiniciar datos de prueba
 *
 * Arduino queda DESACTIVADO inicialmente para probar primero
 * el mapa y el teclado sin ocupar el puerto COM.
 * Cuando todo funcione, cambiar CONECTAR_ARDUINO a true.
 */

import processing.data.*;
import processing.serial.*;
import java.util.*;

final boolean CONECTAR_ARDUINO = true;
final String PUERTO_ARDUINO = "COM11";
final int VELOCIDAD_ARDUINO = 9600;

Display display;
ConexionArduino arduino;


void setup() {
  fullScreen();
  smooth(4);
  frameRate(30);

  display = new Display(this, "madrid.geojson");

  // De momento no abrimos el puerto serie.
  // Primero verificamos mapa, zonas, colores y teclado.
  if (CONECTAR_ARDUINO) {
    arduino = new ConexionArduino(
      this,
      VELOCIDAD_ARDUINO,
      PUERTO_ARDUINO
    );
  } else {
    arduino = null;
    println("Arduino desactivado temporalmente. Prueba con teclado.");
  }

  println("----------------------------------------");
  println("TFG - MAPA MADRID");
  println("1 Aire | 2 Zonas verdes | 3 Tráfico | 0 General");
  println("Flechas: mover zona | R: reiniciar");
  println("----------------------------------------");
}


void draw() {
  background(5, 9, 20);

  if (arduino != null) {
    arduino.actualizar();
    display.procesarControles(arduino);
  }

  if (display != null) {
    display.draw();
  }
}


void keyPressed() {
  if (display == null) return;

  if (key == '1') {
    display.seleccionarIndicador(Indicador.AIRE);
  } else if (key == '2') {
    display.seleccionarIndicador(Indicador.VERDE);
  } else if (key == '3') {
    display.seleccionarIndicador(Indicador.TRAFICO);
  } else if (key == '0') {
    display.seleccionarIndicador(-1);
  } else if (key == 'r' || key == 'R') {
    display.reiniciarDatos();
  }

  if (key == CODED) {
    if (keyCode == LEFT) {
      display.moverZona(-1, 0);
    } else if (keyCode == RIGHT) {
      display.moverZona(1, 0);
    } else if (keyCode == UP) {
      display.moverZona(0, -1);
    } else if (keyCode == DOWN) {
      display.moverZona(0, 1);
    }
  }
}


void dispose() {
  if (arduino != null) {
    arduino.cerrarConexion();
  }
  super.dispose();
}
