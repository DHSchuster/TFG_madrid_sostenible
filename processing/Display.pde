/*
 * CLASE: Display
 *
 * Dibuja la silueta real de Madrid, las partículas y la
 * cuadrícula lógica de nueve zonas.
 *
 * Las líneas de las zonas se recortan para que solo aparezcan
 * dentro del contorno del municipio. La selección se marca con
 * un contorno más visible.
 */

class Display {

  PApplet app;
  String archivoGeoJSON;

  ArrayList<PVector> contornoGeo = new ArrayList<PVector>();
  ArrayList<PVector> contornoPantalla = new ArrayList<PVector>();
  ArrayList<PVector> contornoPrueba = new ArrayList<PVector>();

  float minLon, maxLon, minLat, maxLat;
  float mapaX, mapaY, mapaAncho, mapaAlto, escalaMapa;

  boolean mapaValido = false;

  Zona[] zonas = new Zona[9];
  int zonaSeleccionada = 4;

  Indicador indicadorAire;
  Indicador indicadorVerde;
  Indicador indicadorTrafico;
  Indicador indicadorActivo = null;

  int tipoIndicador = -1;

  ArrayList<PVector> particulas = new ArrayList<PVector>();
  ArrayList<PVector> particulasTransicion = new ArrayList<PVector>();
  ArrayList<Integer> zonaParticulasTransicion = new ArrayList<Integer>();
  ArrayList<Integer> zonaParticulas = new ArrayList<Integer>();
  ArrayList<Float> valorParticulas = new ArrayList<Float>();
  ArrayList<Float> tamanoParticulas = new ArrayList<Float>();
  ArrayList<Float> faseParticulas = new ArrayList<Float>();
  ArrayList<Float> valorTransicion = new ArrayList<Float>();
  ArrayList<Float> tamanoTransicion = new ArrayList<Float>();
  ArrayList<Float> faseTransicion = new ArrayList<Float>();

  // Valor base de gravedad utilizado al generar cada zona.
  // Permite cambiar de indicador sin mover ni regenerar partículas.
  float[] gravedadBasePorZona = new float[9];

  // La PEC-2 utilizaba 180 puntos principales y 550 secundarios
  // POR CADA ZONA. Se recupera esa densidad para las nueve zonas.
  final int PRINCIPALES_POR_ZONA = 180;
  final int TRANSICION_POR_ZONA = 550;

  Leyenda leyenda;
  PFont fuente;

  // Segmentos de las líneas de cuadrícula ya recortados al mapa.
  ArrayList<PVector[]> segmentosCuadricula = new ArrayList<PVector[]>();
  ArrayList<PVector[]>[] segmentosPorZona = new ArrayList[9];

  int ultimoMovimientoJoystick = 0;
  boolean joystickEnMovimiento = false;
  int ultimoValorPot = -1;


  Display(PApplet app, String archivoGeoJSON) {
    this.app = app;
    this.archivoGeoJSON = archivoGeoJSON;

    fuente = app.createFont("Arial", 14);

    indicadorAire = new Indicador(app, "Calidad del aire", Indicador.AIRE);
    indicadorVerde = new Indicador(app, "Zonas verdes", Indicador.VERDE);
    indicadorTrafico = new Indicador(app, "Tráfico", Indicador.TRAFICO);

    leyenda = new Leyenda(app);

    cargarGeoJSON();

    if (mapaValido) {
      crearZonas();
      generarParticulas();
      crearLineasDeZonas();
    }

    generarDatosPrueba();
    seleccionarIndicador(-1);
    actualizarDatosZonas();
  }


  // ==========================================================
  // CARGA Y TRANSFORMACIÓN DEL GEOJSON
  // ==========================================================

  void cargarGeoJSON() {
    JSONObject geojson = app.loadJSONObject(archivoGeoJSON);

    if (geojson == null) {
      PApplet.println("ERROR: No se pudo cargar data/" + archivoGeoJSON);
      return;
    }

    JSONArray features = geojson.getJSONArray("features");
    if (features == null || features.size() == 0) {
      PApplet.println("ERROR: El GeoJSON no contiene features.");
      return;
    }

    JSONObject geometry = features.getJSONObject(0).getJSONObject("geometry");
    String tipo = geometry.getString("type");
    JSONArray coordenadas = geometry.getJSONArray("coordinates");

    // El archivo aportado es MultiPolygon con un contorno municipal.
    // Se leen los anillos exteriores. En este proyecto el GeoJSON
    // contiene un polígono principal.
    if (tipo.equals("MultiPolygon")) {
      for (int p = 0; p < coordenadas.size(); p++) {
        JSONArray poligono = coordenadas.getJSONArray(p);
        if (poligono.size() > 0) {
          leerAnilloExterior(poligono.getJSONArray(0));
        }
      }
    } else if (tipo.equals("Polygon")) {
      if (coordenadas.size() > 0) {
        leerAnilloExterior(coordenadas.getJSONArray(0));
      }
    } else {
      PApplet.println("Geometría no compatible: " + tipo);
      return;
    }

    if (contornoGeo.size() < 3) {
      PApplet.println("ERROR: Contorno geográfico vacío o incompleto.");
      return;
    }

    calcularLimitesGeograficos();
    calcularDimensionesMapa();
    transformarContorno();
    simplificarContorno();

    mapaValido = contornoPantalla.size() >= 3;

    PApplet.println("GeoJSON cargado. Coordenadas: " + contornoGeo.size());
  }


  void leerAnilloExterior(JSONArray anillo) {
    for (int i = 0; i < anillo.size(); i++) {
      JSONArray punto = anillo.getJSONArray(i);
      contornoGeo.add(new PVector(
        punto.getFloat(0),
        punto.getFloat(1)
      ));
    }
  }


  void calcularLimitesGeograficos() {
    minLon = Float.MAX_VALUE;
    maxLon = -Float.MAX_VALUE;
    minLat = Float.MAX_VALUE;
    maxLat = -Float.MAX_VALUE;

    for (PVector p : contornoGeo) {
      minLon = PApplet.min(minLon, p.x);
      maxLon = PApplet.max(maxLon, p.x);
      minLat = PApplet.min(minLat, p.y);
      maxLat = PApplet.max(maxLat, p.y);
    }
  }


  void calcularDimensionesMapa() {
    // Reservamos una franja superior para las tres tarjetas de indicadores.
    // El mapa se ajusta y centra únicamente en el espacio que queda debajo,
    // evitando que el contorno o las partículas queden ocultos tras la leyenda.
    float areaAncho = app.width * 0.72;
    float margenSuperiorMapa = 135;
    float margenInferiorMapa = 20;
    float areaAlto = (app.height - margenSuperiorMapa - margenInferiorMapa) * 0.96;
    areaAlto = PApplet.max(120, areaAlto);

    float anchoGeo = maxLon - minLon;
    float altoGeo = maxLat - minLat;

    if (anchoGeo <= 0 || altoGeo <= 0) return;

    escalaMapa = PApplet.min(areaAncho / anchoGeo, areaAlto / altoGeo);
    mapaAncho = anchoGeo * escalaMapa;
    mapaAlto = altoGeo * escalaMapa;

    mapaX = (app.width - mapaAncho) / 2.0;
    mapaY = margenSuperiorMapa +
      (app.height - margenSuperiorMapa - margenInferiorMapa - mapaAlto) / 2.0;
  }


  PVector convertirCoordenada(float lon, float lat) {
    float x = mapaX + (lon - minLon) * escalaMapa;
    float y = mapaY + (maxLat - lat) * escalaMapa;
    return new PVector(x, y);
  }


  void transformarContorno() {
    contornoPantalla.clear();

    for (PVector p : contornoGeo) {
      contornoPantalla.add(convertirCoordenada(p.x, p.y));
    }
  }


  void simplificarContorno() {
    contornoPrueba.clear();

    int paso = PApplet.max(1, contornoPantalla.size() / 1200);

    for (int i = 0; i < contornoPantalla.size(); i += paso) {
      contornoPrueba.add(contornoPantalla.get(i));
    }

    if (contornoPrueba.size() < 3) {
      contornoPrueba.addAll(contornoPantalla);
    }
  }


  // ==========================================================
  // ZONAS 3 x 3
  // ==========================================================

  void crearZonas() {
    float anchoZona = mapaAncho / 3.0;
    float altoZona = mapaAlto / 3.0;

    for (int fila = 0; fila < 3; fila++) {
      for (int columna = 0; columna < 3; columna++) {
        int id = fila * 3 + columna;

        zonas[id] = new Zona(
          app,
          id,
          fila,
          columna,
          mapaX + columna * anchoZona,
          mapaY + fila * altoZona,
          anchoZona,
          altoZona
        );
      }
    }

    actualizarSeleccionZonas();
  }


  void actualizarSeleccionZonas() {
    for (int i = 0; i < zonas.length; i++) {
      if (zonas[i] != null) {
        zonas[i].seleccionar(i == zonaSeleccionada);
      }
    }
  }


  int obtenerZonaPunto(float x, float y) {
    int columna = (int)((x - mapaX) / (mapaAncho / 3.0));
    int fila = (int)((y - mapaY) / (mapaAlto / 3.0));

    columna = PApplet.constrain(columna, 0, 2);
    fila = PApplet.constrain(fila, 0, 2);

    return fila * 3 + columna;
  }


  /*
   * Construye segmentos de cuadrícula que quedan dentro de Madrid.
   * Se calculan una sola vez, no en cada frame.
   */
  void crearLineasDeZonas() {
    segmentosCuadricula.clear();

    // Dos líneas verticales y dos horizontales.
    for (int i = 1; i <= 2; i++) {
      float x = mapaX + mapaAncho * i / 3.0;
      agregarSegmentosRecortados(
        segmentosCuadricula,
        x, mapaY,
        x, mapaY + mapaAlto
      );

      float y = mapaY + mapaAlto * i / 3.0;
      agregarSegmentosRecortados(
        segmentosCuadricula,
        mapaX, y,
        mapaX + mapaAncho, y
      );
    }

    // Bordes de cada una de las nueve zonas para destacar selección.
    for (int id = 0; id < 9; id++) {
      segmentosPorZona[id] = new ArrayList<PVector[]>();

      int fila = id / 3;
      int columna = id % 3;

      float x1 = mapaX + columna * mapaAncho / 3.0;
      float x2 = x1 + mapaAncho / 3.0;
      float y1 = mapaY + fila * mapaAlto / 3.0;
      float y2 = y1 + mapaAlto / 3.0;

      agregarSegmentosRecortados(segmentosPorZona[id], x1, y1, x2, y1);
      agregarSegmentosRecortados(segmentosPorZona[id], x2, y1, x2, y2);
      agregarSegmentosRecortados(segmentosPorZona[id], x2, y2, x1, y2);
      agregarSegmentosRecortados(segmentosPorZona[id], x1, y2, x1, y1);
    }
  }


  void agregarSegmentosRecortados(
    ArrayList<PVector[]> destino,
    float x1,
    float y1,
    float x2,
    float y2
  ) {
    float distancia = PApplet.dist(x1, y1, x2, y2);
    int pasos = PApplet.max(2, (int)(distancia / 2.5));

    boolean dentroAnterior = false;
    PVector inicio = null;
    PVector anterior = null;

    for (int i = 0; i <= pasos; i++) {
      float t = i / (float)pasos;
      PVector actual = new PVector(
        PApplet.lerp(x1, x2, t),
        PApplet.lerp(y1, y2, t)
      );

      boolean dentro = puntoDentroMadrid(actual.x, actual.y);

      if (dentro && !dentroAnterior) {
        inicio = actual.copy();
      }

      if (!dentro && dentroAnterior && inicio != null && anterior != null) {
        destino.add(new PVector[] { inicio, anterior.copy() });
        inicio = null;
      }

      dentroAnterior = dentro;
      anterior = actual;
    }

    if (dentroAnterior && inicio != null && anterior != null) {
      destino.add(new PVector[] { inicio, anterior.copy() });
    }
  }


  // ==========================================================
  // PARTÍCULAS Y PUNTO DENTRO DEL MUNICIPIO
  // ==========================================================

  void generarParticulas() {
    particulas.clear();
    particulasTransicion.clear();
    zonaParticulas.clear();
    zonaParticulasTransicion.clear();
    valorParticulas.clear();
    tamanoParticulas.clear();
    faseParticulas.clear();
    valorTransicion.clear();
    tamanoTransicion.clear();
    faseTransicion.clear();

    if (!mapaValido) return;

    // Generación inicial completa: cada zona se construye de forma independiente.
    for (int idZona = 0; idZona < 9; idZona++) {
      generarParticulasZona(idZona);
    }

    PApplet.println("Partículas principales: " + particulas.size());
    PApplet.println("Partículas de transición: " + particulasTransicion.size());
  }


  /*
   * Regenera exclusivamente las partículas de una zona.
   * Las partículas de las otras ocho zonas conservan sus posiciones,
   * tamaños, fases de animación y valores.
   */
  void generarParticulasZona(int idZona) {
    if (!mapaValido || idZona < 0 || idZona >= 9) return;

    // Eliminar las partículas principales de esta zona, de atrás hacia delante.
    for (int i = zonaParticulas.size() - 1; i >= 0; i--) {
      if (zonaParticulas.get(i) == idZona) {
        particulas.remove(i);
        zonaParticulas.remove(i);
        valorParticulas.remove(i);
        tamanoParticulas.remove(i);
        faseParticulas.remove(i);
      }
    }

    // Eliminar también sus partículas secundarias.
    for (int i = zonaParticulasTransicion.size() - 1; i >= 0; i--) {
      if (zonaParticulasTransicion.get(i) == idZona) {
        particulasTransicion.remove(i);
        zonaParticulasTransicion.remove(i);
        valorTransicion.remove(i);
        tamanoTransicion.remove(i);
        faseTransicion.remove(i);
      }
    }

    ArrayList<PVector> puntosZona = new ArrayList<PVector>();
    ArrayList<Float> valoresZona = new ArrayList<Float>();
    float gravedadBase = obtenerGravedadParticulaZona(idZona);
    gravedadBasePorZona[idZona] = gravedadBase;

    // Puntos principales con variación equilibrada alrededor del valor de zona.
    for (int i = 0; i < PRINCIPALES_POR_ZONA / 2; i++) {
      float variacion = app.random(2, 8);
      agregarParticulaPrincipal(idZona, gravedadBase + variacion, puntosZona, valoresZona);
      agregarParticulaPrincipal(idZona, gravedadBase - variacion, puntosZona, valoresZona);
    }

    // Puntos secundarios interpolados usando los principales de esta zona.
    int creados = 0;
    int intentos = 0;
    while (creados < TRANSICION_POR_ZONA && intentos < TRANSICION_POR_ZONA * 100) {
      intentos++;
      PVector posicion = crearPosicionEnZona(idZona);
      if (posicion == null) continue;

      float valor = calcularValorInterpolado(posicion, puntosZona, valoresZona);
      particulasTransicion.add(posicion);
      zonaParticulasTransicion.add(idZona);
      valorTransicion.add(valor);
      tamanoTransicion.add(app.random(1.0, 2.4));
      faseTransicion.add(app.random(PConstants.TWO_PI));
      creados++;
    }
  }

  void agregarParticulaPrincipal(int idZona, float gravedad, ArrayList<PVector> puntosZona, ArrayList<Float> valoresZona) {
    PVector posicion = crearPosicionEnZona(idZona);
    if (posicion == null) return;
    gravedad = PApplet.constrain(gravedad, 0, 100);
    particulas.add(posicion);
    zonaParticulas.add(idZona);
    valorParticulas.add(gravedad);
    tamanoParticulas.add(app.random(2.4, 5.2));
    faseParticulas.add(app.random(PConstants.TWO_PI));
    puntosZona.add(posicion);
    valoresZona.add(gravedad);
  }


  PVector crearPosicionEnZona(int idZona) {
    int fila = idZona / 3;
    int columna = idZona % 3;
    float x1 = mapaX + columna * mapaAncho / 3.0;
    float y1 = mapaY + fila * mapaAlto / 3.0;
    float x2 = x1 + mapaAncho / 3.0;
    float y2 = y1 + mapaAlto / 3.0;
    for (int intento = 0; intento < 500; intento++) {
      float x = app.random(x1, x2);
      float y = app.random(y1, y2);
      if (puntoDentroMadrid(x, y)) return new PVector(x, y);
    }
    return null;
  }


  float obtenerGravedadParticulaZona(int idZona) {
    if (indicadorActivo == null) {
      float calidad = obtenerMediaAmbientalZona(idZona);
      return calidad < 0 ? 50 : 100 - calidad;
    }
    return indicadorActivo.obtenerGravedad(idZona + 1);
  }


  float calcularValorInterpolado(PVector posicion, ArrayList<PVector> puntos, ArrayList<Float> valores) {
    float d1 = Float.MAX_VALUE, d2 = Float.MAX_VALUE, d3 = Float.MAX_VALUE;
    float v1 = 50, v2 = 50, v3 = 50;
    for (int i = 0; i < puntos.size(); i++) {
      PVector p = puntos.get(i);
      float d = PVector.dist(posicion, p);
      if (d < d1) { d3=d2; v3=v2; d2=d1; v2=v1; d1=d; v1=valores.get(i); }
      else if (d < d2) { d3=d2; v3=v2; d2=d; v2=valores.get(i); }
      else if (d < d3) { d3=d; v3=valores.get(i); }
    }
    float w1 = 1.0 / PApplet.max(1, d1);
    float w2 = 1.0 / PApplet.max(1, d2);
    float w3 = 1.0 / PApplet.max(1, d3);
    return (v1*w1 + v2*w2 + v3*w3) / (w1+w2+w3);
  }


  /*
   * Actualiza los valores cromáticos de las partículas al cambiar
   * de indicador, manteniendo sus posiciones, tamaños y fases.
   * No genera ni elimina partículas.
   */
  void actualizarValoresParticulasSinMover() {
    for (int idZona = 0; idZona < 9; idZona++) {
      float gravedadAnterior = gravedadBasePorZona[idZona];
      float gravedadNueva = obtenerGravedadParticulaZona(idZona);
      float diferencia = gravedadNueva - gravedadAnterior;

      ArrayList<PVector> puntosZona = new ArrayList<PVector>();
      ArrayList<Float> valoresZona = new ArrayList<Float>();

      // Mantener la variación individual de cada punto principal.
      for (int i = 0; i < particulas.size(); i++) {
        if (zonaParticulas.get(i) != idZona) continue;

        float nuevoValor = PApplet.constrain(
          valorParticulas.get(i) + diferencia, 0, 100
        );
        valorParticulas.set(i, nuevoValor);
        puntosZona.add(particulas.get(i));
        valoresZona.add(nuevoValor);
      }

      // Recalcular solo el valor interpolado de los puntos secundarios.
      // Sus coordenadas, tamaños y fases permanecen intactos.
      for (int i = 0; i < particulasTransicion.size(); i++) {
        if (zonaParticulasTransicion.get(i) != idZona) continue;

        float nuevoValor = calcularValorInterpolado(
          particulasTransicion.get(i), puntosZona, valoresZona
        );
        valorTransicion.set(i, nuevoValor);
      }

      gravedadBasePorZona[idZona] = gravedadNueva;
    }
  }


  boolean puntoDentroMadrid(float x, float y) {
    return puntoDentroPoligono(x, y, contornoPrueba);
  }


  boolean puntoDentroPoligono(
    float x,
    float y,
    ArrayList<PVector> poligono
  ) {
    boolean dentro = false;
    int j = poligono.size() - 1;

    for (int i = 0; i < poligono.size(); i++) {
      PVector a = poligono.get(i);
      PVector b = poligono.get(j);

      boolean cruza = ((a.y > y) != (b.y > y)) &&
        (x < (b.x - a.x) * (y - a.y) / (b.y - a.y) + a.x);

      if (cruza) dentro = !dentro;
      j = i;
    }

    return dentro;
  }


  // ==========================================================
  // DATOS DE PRUEBA
  // ==========================================================

  void generarDatosPrueba() {
    for (int i = 1; i <= 9; i++) {
      indicadorAire.establecerValor(i, app.random(10, 90));
      indicadorVerde.establecerValor(i, app.random(10, 90));
      indicadorTrafico.establecerValor(i, app.random(10, 90));
    }

    actualizarDatosZonas();
  }


  /*
   * En vista general se calcula la media ambiental de los tres
   * indicadores por zona. Los tres se convierten primero a una
   * escala común de CALIDAD (100 = mejor, 0 = peor):
   *
   * Aire:         calidad = 100 - contaminación
   * Zonas verdes: calidad = valor de zonas verdes
   * Tráfico:      calidad = 100 - tráfico
   *
   * Así el tráfico se invierte porque más tráfico implica peor
   * calidad ambiental. La media se convierte después a gravedad
   * para aplicar la escala verde -> amarillo -> naranja -> rojo.
   */
  float obtenerMediaAmbientalZona(int idZonaInterno) {
    int id = idZonaInterno + 1;

    float aire = indicadorAire.obtenerValor(id);
    float verde = indicadorVerde.obtenerValor(id);
    float trafico = indicadorTrafico.obtenerValor(id);

    if (aire < 0 || verde < 0 || trafico < 0) return -1;

    float calidadAire = 100 - aire;
    float calidadVerde = verde;
    float calidadTrafico = 100 - trafico;

    return (calidadAire + calidadVerde + calidadTrafico) / 3.0;
  }


  float obtenerMediaAmbientalGlobal() {
    float suma = 0;
    int contador = 0;

    for (int i = 0; i < 9; i++) {
      float media = obtenerMediaAmbientalZona(i);
      if (media >= 0) {
        suma += media;
        contador++;
      }
    }

    return contador == 0 ? -1 : suma / contador;
  }


  int obtenerColorMedioZona(int idZonaInterno) {
    float calidad = obtenerMediaAmbientalZona(idZonaInterno);
    if (calidad < 0) return app.color(115, 130, 145);

    float gravedad = 100 - calidad;
    return indicadorAire.obtenerColorGravedad(gravedad);
  }


  void actualizarDatosZonas() {
    for (int i = 0; i < 9; i++) {
      if (indicadorActivo == null) {
        float media = obtenerMediaAmbientalZona(i);
        zonas[i].establecerValor(media);
        zonas[i].establecerColor(obtenerColorMedioZona(i));
      } else {
        zonas[i].establecerValor(indicadorActivo.obtenerValor(i + 1));
        zonas[i].establecerColor(indicadorActivo.obtenerColor(i + 1));
      }
    }
  }


  // ==========================================================
  // INDICADORES Y COLORES
  // ==========================================================

  void seleccionarIndicador(int tipo) {
    tipoIndicador = tipo;

    if (tipo == Indicador.AIRE) {
      indicadorActivo = indicadorAire;
      leyenda.establecerTitulo("CALIDAD DEL AIRE");
    } else if (tipo == Indicador.VERDE) {
      indicadorActivo = indicadorVerde;
      leyenda.establecerTitulo("ZONAS VERDES");
    } else if (tipo == Indicador.TRAFICO) {
      indicadorActivo = indicadorTrafico;
      leyenda.establecerTitulo("TRÁFICO");
    } else {
      indicadorActivo = null;
      leyenda.establecerTitulo("ESCALA AMBIENTAL");
    }

    actualizarDatosZonas();
    actualizarValoresParticulasSinMover();
  }


  int obtenerColorParticula(int idZona) {
    // Vista general: color de la media ambiental de aire,
    // zonas verdes y tráfico de esa zona.
    if (indicadorActivo == null) {
      return obtenerColorMedioZona(idZona);
    }

    return indicadorActivo.obtenerColor(idZona + 1);
  }


  // ==========================================================
  // TECLADO Y NAVEGACIÓN
  // ==========================================================

  void moverZona(int dx, int dy) {
    int fila = zonaSeleccionada / 3;
    int columna = zonaSeleccionada % 3;

    fila = PApplet.constrain(fila + dy, 0, 2);
    columna = PApplet.constrain(columna + dx, 0, 2);

    zonaSeleccionada = fila * 3 + columna;
    actualizarSeleccionZonas();

    PApplet.println("Zona seleccionada: " + (zonaSeleccionada + 1));
  }


  void seleccionarZonaSiguiente(int direccion) {
    moverZona(direccion, 0);
  }


  void reiniciarDatos() {
    indicadorAire.reiniciar();
    indicadorVerde.reiniciar();
    indicadorTrafico.reiniciar();

    zonaSeleccionada = 4;
    ultimoValorPot = -1;
    joystickEnMovimiento = false;

    generarDatosPrueba();
    seleccionarIndicador(-1);
    actualizarSeleccionZonas();

    PApplet.println("Datos de prueba reiniciados.");
  }


  // ==========================================================
  // CONTROLES ARDUINO (SE REACTIVARÁN DESPUÉS)
  // ==========================================================

  void procesarControles(ConexionArduino arduino) {
    if (arduino == null || !arduino.estaConectado()) return;

    if (arduino.pulsarAire()) seleccionarIndicador(Indicador.AIRE);
    if (arduino.pulsarVerde()) seleccionarIndicador(Indicador.VERDE);
    if (arduino.pulsarTrafico()) seleccionarIndicador(Indicador.TRAFICO);
    if (arduino.pulsarReset()) reiniciarDatos();

    if (indicadorActivo != null) {
      int pot = arduino.obtenerPotenciometro();

      if (pot != ultimoValorPot) {
        float valor = PApplet.map(pot, 0, 1023, 0, 100);
        indicadorActivo.establecerValor(zonaSeleccionada + 1, valor);
        ultimoValorPot = pot;
        actualizarDatosZonas();
        generarParticulasZona(zonaSeleccionada);
      }
    }

    int x = arduino.obtenerJoystickX();
    int y = arduino.obtenerJoystickY();

    int dx = 0;
    int dy = 0;

    // Joystick corregido: ejes intercambiados y eje horizontal invertido.
    // Arriba/abajo se leen desde X; izquierda/derecha desde Y.
    if (y < 350) dx = 1;
    else if (y > 673) dx = -1;

    if (x < 350) dy = -1;
    else if (x > 673) dy = 1;

    if (dx == 0 && dy == 0) {
      joystickEnMovimiento = false;
    } else if (!joystickEnMovimiento &&
               app.millis() - ultimoMovimientoJoystick > 220) {
      moverZona(dx, dy);
      joystickEnMovimiento = true;
      ultimoMovimientoJoystick = app.millis();
    }
  }


  // ==========================================================
  // DIBUJO DEL MAPA, ZONAS Y PARTÍCULAS
  // ==========================================================

  void dibujarContorno() {
    if (!mapaValido) return;

    app.pushStyle();
    app.noFill();
    app.stroke(120, 190, 225, 220);
    app.strokeWeight(1.5);
    app.beginShape();

    for (PVector p : contornoPantalla) {
      app.vertex(p.x, p.y);
    }

    app.endShape(PApplet.CLOSE);
    app.popStyle();
  }


  void dibujarCuadriculaZonas() {
    // Líneas divisorias finas, visibles solo dentro del municipio.
    app.pushStyle();
    app.stroke(195, 220, 235, 125);
    app.strokeWeight(1.2);
    app.noFill();

    for (PVector[] segmento : segmentosCuadricula) {
      app.line(
        segmento[0].x, segmento[0].y,
        segmento[1].x, segmento[1].y
      );
    }

    app.popStyle();
  }


  void dibujarZonaSeleccionada() {
    if (zonaSeleccionada < 0 || zonaSeleccionada >= 9) return;

    // Marco completo de la celda lógica. Se dibuja DESPUÉS del mapa,
    // sin recortarlo a la silueta, para que se vea el rectángulo entero.
    int fila = zonaSeleccionada / 3;
    int columna = zonaSeleccionada % 3;
    float x = mapaX + columna * mapaAncho / 3.0;
    float y = mapaY + fila * mapaAlto / 3.0;
    float w = mapaAncho / 3.0;
    float h = mapaAlto / 3.0;

    app.pushStyle();
    app.noFill();
    app.stroke(255, 255, 255, 235);
    app.strokeWeight(2.5);
    app.rect(x, y, w, h);
/*
    float cx = x + w / 2.0;
    float cy = y + h / 2.0;
    if (puntoDentroMadrid(cx, cy)) {
      app.noStroke();
      app.fill(5, 12, 22, 210);
      app.ellipse(cx, cy, 38, 30);
      app.fill(255);
      app.textAlign(PApplet.CENTER, PApplet.CENTER);
      app.textSize(15);
      app.text("" + (zonaSeleccionada + 1), cx, cy);
    }
    app.popStyle();*/
  }


  void dibujarEtiquetasZonas() {
    // Coloca el número de cada zona en el centro aproximado de sus
    // partículas, de modo que la etiqueta quede dentro de la silueta.
    float[] sumaX = new float[9];
    float[] sumaY = new float[9];
    int[] cantidad = new int[9];

    for (int i = 0; i < particulas.size(); i++) {
      int id = zonaParticulas.get(i);
      PVector p = particulas.get(i);
      sumaX[id] += p.x;
      sumaY[id] += p.y;
      cantidad[id]++;
    }

    app.pushStyle();
    app.textAlign(PApplet.CENTER, PApplet.CENTER);

    for (int id = 0; id < 9; id++) {
      if (cantidad[id] == 0) continue;

      float cx = sumaX[id] / cantidad[id];
      float cy = sumaY[id] / cantidad[id];
      boolean seleccionada = (id == zonaSeleccionada);

      app.noStroke();
      if (seleccionada) {
        app.fill(12, 24, 38, 225);
        app.ellipse(cx, cy, 34, 27);
        app.fill(255);
        app.textSize(15);
      } else {
        app.fill(230, 240, 248, 175);
        app.textSize(19);
      }

      app.text("" + (id + 1), cx, cy);
    }

    app.popStyle();
  }


  void dibujarParticulas() {
    app.pushStyle();
    app.noStroke();

    // Primero la nube secundaria, más densa, con tamaños y pulsos variados.
    for (int i = 0; i < particulasTransicion.size(); i++) {
      PVector p = particulasTransicion.get(i);
      float fase = faseTransicion.get(i);
      float tam = tamanoTransicion.get(i);
      float pulso = 0.55 + 0.45 * PApplet.sin(app.frameCount * 0.025 + fase);
      int c = indicadorAire.obtenerColorGravedad(valorTransicion.get(i));
      app.fill(c, 55 + 65 * pulso);
      app.circle(p.x, p.y, tam * (0.85 + pulso * 0.35));
    }

    // Puntos principales con halo luminoso y variación de tamaño.
    for (int i = 0; i < particulas.size(); i++) {
      PVector p = particulas.get(i);
      int idZona = zonaParticulas.get(i);
      float gravedad = valorParticulas.get(i);
      float base = tamanoParticulas.get(i);
      float fase = faseParticulas.get(i);
      float pulso = 0.82 + 0.18 * PApplet.sin(app.frameCount * 0.035 + fase);
      float diametro = base * pulso;
      int c = indicadorAire.obtenerColorGravedad(gravedad);

      // Halo exterior e interior, al estilo de la visualización PEC-2.
      app.fill(c, idZona == zonaSeleccionada ? 45 : 28);
      app.circle(p.x, p.y, diametro * 4.2);
      app.fill(c, idZona == zonaSeleccionada ? 100 : 75);
      app.circle(p.x, p.y, diametro * 2.1);
      app.fill(c, idZona == zonaSeleccionada ? 255 : 220);
      app.circle(p.x, p.y, diametro);
    }

    app.popStyle();
  }


  void dibujarResumenIndicadores() {
    float margen = 24;
    float panelAnchoDerecho = app.width * 0.215;
    panelAnchoDerecho = PApplet.constrain(panelAnchoDerecho, 235, 330);
    float limiteDerecho = app.width - panelAnchoDerecho - margen - 18;

    float x = 265;
    float anchoDisponible = limiteDerecho - x;
    if (anchoDisponible < 300) {
      x = 235;
      anchoDisponible = limiteDerecho - x;
    }

    if (anchoDisponible < 270) return;

    float y = 24;
    float alto = 82;
    float separacion = 8;
    float anchoTarjeta = (anchoDisponible - separacion * 2) / 3.0;

    dibujarTarjetaIndicador(
      x, y, anchoTarjeta, alto,
      "AIRE", indicadorAire, Indicador.AIRE
    );

    dibujarTarjetaIndicador(
      x + anchoTarjeta + separacion, y, anchoTarjeta, alto,
      "ZONAS VERDES", indicadorVerde, Indicador.VERDE
    );

    dibujarTarjetaIndicador(
      x + (anchoTarjeta + separacion) * 2, y, anchoTarjeta, alto,
      "TRÁFICO", indicadorTrafico, Indicador.TRAFICO
    );
  }


  void dibujarTarjetaIndicador(
    float x, float y, float ancho, float alto,
    String titulo, Indicador indicador, int tipo
  ) {
    float valor = indicador.obtenerMediaGlobal();
    boolean activo = tipoIndicador == tipo;

    float gravedad = valor < 0 ? -1 :
      (tipo == Indicador.VERDE ? 100 - valor : valor);

    int tono = gravedad < 0
      ? app.color(115, 130, 145)
      : indicador.obtenerColorGravedad(gravedad);

    app.pushStyle();

    app.fill(10, 17, 29, 232);
    if (activo) {
      app.stroke(tono);
      app.strokeWeight(2);
    } else {
      app.stroke(75, 100, 125, 150);
      app.strokeWeight(1);
    }
    app.rect(x, y, ancho, alto, 9);

    app.noStroke();
    app.fill(tono);
    app.circle(x + 15, y + 18, 7);

    app.fill(190, 210, 228);
    app.textAlign(PApplet.LEFT, PApplet.CENTER);
    app.textSize(15);
    app.text(titulo, x + 27, y + 18);

    app.fill(255);
    app.textSize(20);
    String textoValor = valor < 0 ? "--" : PApplet.nf(valor, 0, 1);
    app.text(textoValor, x + 13, y + 52);

    app.fill(tono);
    app.textAlign(PApplet.RIGHT, PApplet.CENTER);
    app.textSize(12);
    String nivel = "SIN DATOS";
    if (gravedad >= 0) {
      nivel = indicador.obtenerNombreNivelGravedad(gravedad).toUpperCase();
    }
    app.text(nivel, x + ancho - 11, y + 55);

    app.fill(125, 155, 180);
    app.textAlign(PApplet.LEFT, PApplet.CENTER);
    app.textSize(12);
    app.text("MEDIA · ÍNDICE 0–100", x + 13, y + 70);

    app.popStyle();
  }


  void dibujarInterfaz() {
    app.pushStyle();

    // Título discreto en la parte superior izquierda.
    app.fill(245);
    app.textAlign(PApplet.LEFT, PApplet.TOP);
    app.textSize(23);
    app.text("MADRID", 30, 24);

    app.fill(150, 185, 210);
    app.textSize(15);
    app.text("VISUALIZACIÓN AMBIENTAL INTERACTIVA", 32, 52);

    // Resumen permanente de los tres indicadores, centrado arriba.
    // Muestra la media de las nueve zonas para poder comparar
    // Aire, Zonas verdes y Tráfico sin cambiar de vista.
    dibujarResumenIndicadores();

    // Panel de información: esquina superior derecha.
    float margen = 24;
    float panelAncho = app.width * 0.215;
    panelAncho = PApplet.constrain(panelAncho, 235, 330);
    float panelX = app.width - panelAncho - margen;
    float panelY = 24;
    float panelAlto = 205;

    app.noStroke();
    app.fill(10, 17, 29, 232);
    app.rect(panelX, panelY, panelAncho, panelAlto, 10);

    app.fill(245);
    app.textSize(13);
    app.text("INFORMACIÓN AMBIENTAL", panelX + 16, panelY + 15);

    app.stroke(255, 55);
    app.line(panelX + 16, panelY + 39,
      panelX + panelAncho - 16, panelY + 39);

    app.noStroke();
    app.fill(145, 185, 210);
    app.textSize(15);
    app.text("VISTA ACTUAL", panelX + 16, panelY + 54);

    app.fill(255);
    app.textSize(16);
    String nombre = "MEDIA AMBIENTAL";
    if (indicadorActivo != null) nombre = indicadorActivo.obtenerNombre();
    app.text(nombre, panelX + 16, panelY + 72);

    app.fill(145, 185, 210);
    app.textSize(15);
    app.text("ZONA SELECCIONADA", panelX + 16, panelY + 108);

    app.fill(255);
    app.textSize(16);
    app.text("Zona " + (zonaSeleccionada + 1), panelX + 16, panelY + 125);

    app.fill(145, 185, 210);
    app.textSize(15);
    app.text(indicadorActivo == null ? "CALIDAD MEDIA (0-100)" : "VALOR (0-100)",
      panelX + 16, panelY + 158);

    float valorMostrado;
    String nivelMostrado;

    if (indicadorActivo == null) {
      valorMostrado = obtenerMediaAmbientalZona(zonaSeleccionada);
      nivelMostrado = valorMostrado < 0 ? "Sin datos" :
        indicadorAire.obtenerNombreNivelGravedad(100 - valorMostrado);
    } else {
      valorMostrado = indicadorActivo.obtenerValor(zonaSeleccionada + 1);
      nivelMostrado = indicadorActivo.obtenerNombreNivel(zonaSeleccionada + 1);
    }

    app.fill(255);
    app.textSize(20);
    if (valorMostrado >= 0) {
      app.text(PApplet.nf(valorMostrado, 0, 1), panelX + 16, panelY + 174);
    } else {
      app.text("Sin datos", panelX + 16, panelY + 174);
    }

    app.fill(205);
    app.textSize(15);
    app.text(nivelMostrado, panelX + 100, panelY + 182);

    // Escala ambiental: esquina inferior derecha.
    float leyendaY = app.height - 166;
    leyenda.draw(panelX, leyendaY);

    // Controles: esquina inferior izquierda.
    float controlesX = 25;
    float controlesY = app.height - 88;
    float controlesAncho = 370;
    float controlesAlto = 64;

    app.noStroke();
    app.fill(10, 17, 29, 220);
    app.rect(controlesX, controlesY, controlesAncho, controlesAlto, 8);

    app.fill(220, 232, 242);
    app.textAlign(PApplet.LEFT, PApplet.TOP);
    app.textSize(19);
    app.text("1 Aire   2 Zonas verdes   3 Tráfico   0 Media", controlesX + 13, controlesY + 12);
    app.fill(155, 180, 200);
    app.textSize(15);
    app.text("Flechas: mover zona   |   R: reiniciar", controlesX + 13, controlesY + 35);

    app.popStyle();
  }


  // ==========================================================
  // DRAW PRINCIPAL
  // ==========================================================

  void draw() {
    app.background(5, 10, 20);

    if (mapaValido) {
      dibujarParticulas();
      dibujarCuadriculaZonas();
      dibujarContorno();
//      dibujarEtiquetasZonas();
      dibujarZonaSeleccionada();
    } else {
      app.fill(255, 100, 100);
      app.textAlign(PApplet.CENTER, PApplet.CENTER);
      app.textSize(18);
      app.text("No se pudo cargar madrid.geojson", app.width / 2, app.height / 2);
    }

    dibujarInterfaz();
  }
}
