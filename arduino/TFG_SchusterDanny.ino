// ==========================================
// TFG - Comunicacion con Processing
// Arduino UNO R3
// ==========================================

// BOTONES
const int botonAire = 2;
const int botonVerde = 3;
const int botonTrafico = 4;
const int botonReset = 5;

// JOYSTICK HW-504
const int joystickSW = 9;
const int joystickX = A0;
const int joystickY = A1;

// POTENCIOMETRO
const int potenciometro = A2;

void setup() {

  Serial.begin(9600);

  pinMode(botonAire, INPUT_PULLUP);
  pinMode(botonVerde, INPUT_PULLUP);
  pinMode(botonTrafico, INPUT_PULLUP);
  pinMode(botonReset, INPUT_PULLUP);

  pinMode(joystickSW, INPUT_PULLUP);
}

void loop() {

  // Lectura de botones
  int aire = digitalRead(botonAire);
  int verde = digitalRead(botonVerde);
  int trafico = digitalRead(botonTrafico);
  int reset = digitalRead(botonReset);

  // Lectura del potenciometro
  int pot = analogRead(potenciometro);

  // Lectura del joystick
  int x = analogRead(joystickX);
  int y = analogRead(joystickY);
  int sw = digitalRead(joystickSW);

  // Enviar los 8 valores a Processing
  // Botones: 1 = pulsado / 0 = liberado

  Serial.print(aire == LOW ? 1 : 0);
  Serial.print(",");

  Serial.print(verde == LOW ? 1 : 0);
  Serial.print(",");

  Serial.print(trafico == LOW ? 1 : 0);
  Serial.print(",");

  Serial.print(pot);
  Serial.print(",");

  Serial.print(reset == LOW ? 1 : 0);
  Serial.print(",");

  Serial.print(x);
  Serial.print(",");

  Serial.print(y);
  Serial.print(",");

  Serial.println(sw == LOW ? 1 : 0);

  delay(300);
}
