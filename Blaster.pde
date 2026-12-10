class Blaster extends Item{

  Blaster(float x, float y){
    super(x, y, ""); 
  }
  
  void dibujar(float camX) {
      fill(255, 255, 0);
      rect(x - camX, y, ancho, alto);
      fill(0);
      textSize(16);
      text("A", x - camX + ancho/2, y + alto/2 - 2);
}

}
