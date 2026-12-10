class Jugador extends Entidad {
  float bateria;
  float consumoBateria = 3.0;
  float gravedad = 1500.0;
  float fuerzaSalto = -650.0;
  float velMovimiento = 250.0;

  boolean enSuelo = false;
  boolean movIzquierda = false;
  boolean movDerecha = false;
  
  int direccionMirando = 1;
  float tiempoEntreDisparos = 0.3;
  float temporizadorDisparo = 0.0;
  
  Item armaEquipada = null;

  // --- VARIABLES DE ANIMACIÓN ---
  int frameActual = 0;
  float tiempoAnimacion = 0.0;
  float velocidadAnimacion = 0.08; // Cambia de cuadro cada 0.08 segundos (~12 FPS)
  String estadoAnimacion = "QUIETO";
  boolean atacando = false;
  
  Jugador(float x, float y) {
    super(x, y, 24, 40); // Hitbox intacto de 40x40
    this.bateria = 100.0;
  }

  void actualizar(float dt, NivelTilemap mapa, float camX) {
    temporizadorDisparo += dt;
    
    if (movIzquierda) {
      velX = -200.0;
      direccionMirando = -1;
    } else if (movDerecha) {
      velX = 200.0;
      direccionMirando = 1;
    } else {
      velX = 0;
    }

    x += velX * dt;

    if (x < camX) {
      x = camX;
      velX = 0;
    }

    if (velX > 0 && mapa.chequearPuntoSolido(x + ancho, y + alto/2)) {
      x = (int)((x + ancho) / mapa.tamTile) * mapa.tamTile - ancho;
      velX = 0;
    } else if (velX < 0 && mapa.chequearPuntoSolido(x, y + alto/2)) {
      x = (int)(x / mapa.tamTile) * mapa.tamTile + mapa.tamTile;
      velX = 0;
    }

    velY += gravedad * dt;
    y += velY * dt;

    enSuelo = false;
    
    if (mapa.tocandoLava(x + ancho/2, y + alto)) {
      bateria = 0;
    }
    
    if (velY > 0) { 
      if (mapa.chequearPuntoSolido(x, y + alto) || mapa.chequearPuntoSolido(x + ancho - 1, y + alto)) {
        y = (int)((y + alto) / mapa.tamTile) * mapa.tamTile - alto;
        velY = 0;
        enSuelo = true;
      }
    } else if (velY < 0) { 
      if (mapa.chequearPuntoSolido(x, y) || mapa.chequearPuntoSolido(x + ancho - 1, y)) {
        y = (int)(y / mapa.tamTile) * mapa.tamTile + mapa.tamTile;
        velY = 0;
      }
    }

    bateria -= consumoBateria * dt;
    actualizarAnimacion(dt);
  }

  void actualizarAnimacion(float dt) {
    // 1. Determinar qué animación corresponde según prioridad
    String nuevoEstado;
    if (atacando) {
      nuevoEstado = "ATACAR";
    } else if (!enSuelo) {
      nuevoEstado = "SALTAR";
    } else if (velX != 0) {
      nuevoEstado = "CORRER";
    } else {
      nuevoEstado = "QUIETO";
    }

    // Si cambió de acción, reiniciar al cuadro 0
    if (!nuevoEstado.equals(estadoAnimacion)) {
      estadoAnimacion = nuevoEstado;
      frameActual = 0;
      tiempoAnimacion = 0.0;
    }

    // 2. Avanzar el reloj de animación usando dt
    PImage[] secuenciaActual = obtenerSecuenciaActual();
    if (secuenciaActual != null && secuenciaActual.length > 0) {
      tiempoAnimacion += dt;
      if (tiempoAnimacion >= velocidadAnimacion) {
        tiempoAnimacion = 0.0;
        frameActual++;
        
        if (frameActual >= secuenciaActual.length) {
          if (atacando) {
            atacando = false; // Terminó el ciclo de disparo
            frameActual = 0;
          } else if (estadoAnimacion.equals("SALTAR")) {
            frameActual = secuenciaActual.length - 1; // Mantiene el último frame en el aire
          } else {
            frameActual = 0; // Bucle continuo para QUIETO y CORRER
          }
        }
      }
    }
  }

  PImage[] obtenerSecuenciaActual() {
    if (estadoAnimacion.equals("ATACAR") && framesRobotAtacar != null) return framesRobotAtacar;
    if (estadoAnimacion.equals("SALTAR") && framesRobotSaltar != null) return framesRobotSaltar;
    if (estadoAnimacion.equals("CORRER") && framesRobotCorrer != null) return framesRobotCorrer;
    return framesRobotQuieto;
  }

  void saltar() {
    if (enSuelo) {
      velY = fuerzaSalto;
      enSuelo = false;
    }
  }

  void dibujar(float camX) {
    PImage[] secuencia = obtenerSecuenciaActual();
    
    if (secuencia != null && secuencia.length > 0 && secuencia[frameActual] != null) {
      PImage sprite = secuencia[frameActual];
      
      pushMatrix();
      
      float centroX = (x - camX) + (ancho / 2.0);
      float centroY = (y + alto) - (sprite.height / 2.0) + 13;
      
      translate(centroX, centroY);
      scale(direccionMirando, 1); // 1 = derecha, -1 = espejado a la izquierda
      imageMode(CENTER);
      image(sprite, 0, 0);
      imageMode(CORNER); // Restaurar modo por defecto para el tilemap e ítems
      popMatrix();
    } else {
      // Respaldo: si falta alguna imagen, dibuja el rectángulo original
      fill(0, 255, 0);
      rect(x - camX, y, ancho, alto);
    }
    
    // Barra de batería flotante sobre el jugador
    fill(255, 0, 0);
    rect(x - camX, y - 15, ancho, 5);
    fill(0, 255, 255);
    rect(x - camX, y - 15, map(bateria, 0, 100, 0, ancho), 5);
  }
  
  void disparar() {
    if (armaEquipada != null && temporizadorDisparo >= tiempoEntreDisparos) {
      float origenX = x + (ancho / 2);
      float origenY = y + (alto / 2);
      
      listaProyectiles.add(new Proyectil(origenX, origenY, direccionMirando));
      temporizadorDisparo = 0.0;
      atacando = true;
      frameActual = 0;
    }
  }
  
  void recibirDanio(float cantidad) {
    this.bateria -= cantidad;
  }
}
