// Whack-a-Snowman (Retro Pixel Edition - Processing / Java Mode)
// Features:
// - Pixelized art style (snowmen, plain bombs, red-eyed angry snowmen, red bouncy hammer)
// - Dynamic pop-up AND pop-down lifecycle for every hole
// - Plain bomb with popping pixel explosion (3 bomb hits = Game Over)
// - Angry red-eyed snowman: 1 hit triggers screen flash + eats the holes (Game Over)
// - Snowman quota per level: must meet quota before time runs out to advance

final int ROWS = 3;
final int COLS = 3;
final int TOTAL_HOLES = ROWS * COLS;
final int HOLE_RADIUS = 56;
final int LEVEL_DURATION = 30; // seconds per level
final int PX = 4;              // Pixel block size for retro look

// Entity types
final int NONE = 0;
final int SNOWMAN = 1;
final int BOMB = 2;
final int ANGRY_SNOWMAN = 3;

// Game states
final int STATE_MENU = 0;
final int STATE_PLAYING = 1;
final int STATE_LEVEL_COMPLETE = 2;
final int STATE_GAME_OVER = 3;
final int STATE_VICTORY = 4;

int gameState = STATE_MENU;
int level = 1;
int score = 0;
int snowmenSmashed = 0;
int levelQuota = 12;
int bombsHit = 0;
int timeLeft = LEVEL_DURATION;
String endReason = "";

// Per-hole dynamic state
int[] holes = new int[TOTAL_HOLES];
PVector[] holeCenters = new PVector[TOTAL_HOLES];
float[] popAnim = new float[TOTAL_HOLES];      // 0 = hidden, 1 = fully up
int[] holeState = new int[TOTAL_HOLES];        // 0 = empty, 1 = rising, 2 = staying, 3 = sinking
int[] stayTimer = new int[TOTAL_HOLES];        // millis when entity started staying up
int[] stayDuration = new int[TOTAL_HOLES];     // how long it stays before going back down

// Timers
int lastSpawnTime = 0;
int spawnDelay = 1000;
int lastSecondTime = 0;

// Red Bouncy Hammer physics
float hammerAngle = 0;
float hammerVel = 0;
boolean hammerPressed = false;

// Floating feedback text
String floatingText = "";
float floatingX, floatingY;
int floatingTimer = 0;
color floatingColor;

// Bomb explosion particles
ArrayList<Particle> particles = new ArrayList<Particle>();

// Angry snowman flash & "eating the holes" effect
boolean angryAttacking = false;
int angryAttackTimer = 0;
float flashAlpha = 0;
float eatRadius = 0;
PVector angryOrigin = new PVector(0, 0);

void setup() {
  size(680, 640);
  noSmooth(); // Crisp pixel look
  noCursor();

  int startX = 160;
  int startY = 210;
  int gapX = 180;
  int gapY = 155;

  for (int r = 0; r < ROWS; r++) {
    for (int c = 0; c < COLS; c++) {
      int idx = r * COLS + c;
      holeCenters[idx] = new PVector(startX + c * gapX, startY + r * gapY);
      resetHole(idx);
    }
  }
}

void resetHole(int i) {
  holes[i] = NONE;
  holeState[i] = 0;
  popAnim[i] = 0;
}

void draw() {
  // Winter sky background
  background(195, 226, 248);
  noStroke();
  fill(228, 242, 255);
  rect(0, 120, width, height - 120);

  if (gameState == STATE_PLAYING) {
    if (angryAttacking) {
      updateAngryAttack();
    } else {
      updateGameLogic();
    }
  }

  updatePhysics();
  updateParticles();
  drawHUD();
  drawBoard();
  drawParticles();

  // Floating feedback text
  if (floatingTimer > 0) {
    fill(floatingColor);
    textAlign(CENTER, CENTER);
    textSize(20);
    text(floatingText, floatingX, floatingY);
  }

  // Angry snowman eats the holes!
  if (angryAttacking) {
    drawAngryHoleEater();
  }

  // Screen flash effect
  if (flashAlpha > 0) {
    noStroke();
    fill(255, 40, 40, flashAlpha);
    rect(0, 0, width, height);
    flashAlpha -= 12;
  }

  // Overlays (Menu / Level Complete / Game Over / Victory)
  if (gameState != STATE_PLAYING) {
    drawOverlay();
  }

  // Red bouncy pixel hammer always on top
  drawPixelHammer(mouseX, mouseY, hammerAngle);
}

void startLevel(int lvl) {
  level = lvl;
  bombsHit = 0;
  snowmenSmashed = 0;
  timeLeft = LEVEL_DURATION;
  endReason = "";
  gameState = STATE_PLAYING;
  angryAttacking = false;
  angryAttackTimer = 0;
  flashAlpha = 0;
  eatRadius = 0;
  particles.clear();

  // Snowman quota per level
  if (lvl == 1) {
    levelQuota = 12;
    spawnDelay = 1050;
  } else if (lvl == 2) {
    levelQuota = 15;
    spawnDelay = 920;
  } else {
    levelQuota = 18;
    spawnDelay = 820;
  }

  for (int i = 0; i < TOTAL_HOLES; i++) {
    resetHole(i);
  }

  lastSpawnTime = millis();
  lastSecondTime = millis();
  spawnEntity();
}

void updateGameLogic() {
  int now = millis();

  // 1-second timer & speed increase
  if (now - lastSecondTime >= 1000) {
    lastSecondTime = now;
    timeLeft--;

    int minDelay = (level == 1) ? 450 : (level == 2) ? 400 : 350;
    if (spawnDelay > minDelay) {
      spawnDelay -= 22;
    }

    if (timeLeft <= 0) {
      if (snowmenSmashed >= levelQuota) {
        if (level < 3) {
          gameState = STATE_LEVEL_COMPLETE;
        } else {
          gameState = STATE_VICTORY;
        }
      } else {
        triggerGameOver("Quota not met! Needed " + levelQuota + " snowmen (got " + snowmenSmashed + ").");
      }
    }
  }

  // Spawn new entities dynamically into empty holes
  if (now - lastSpawnTime >= spawnDelay) {
    lastSpawnTime = now;
    spawnEntity();
  }
}

void spawnEntity() {
  // Collect empty holes
  ArrayList<Integer> empty = new ArrayList<Integer>();
  for (int i = 0; i < TOTAL_HOLES; i++) {
    if (holes[i] == NONE) empty.add(i);
  }
  if (empty.size() == 0) return;

  int idx = empty.get(int(random(empty.size())));
  float roll = random(1);

  if (level == 1) {
    holes[idx] = SNOWMAN;
  } else if (level == 2) {
    holes[idx] = (roll < 0.72) ? SNOWMAN : BOMB;
  } else {
    // Level 3: Normal, Bomb, and Angry Red-Eyed Snowman
    if (roll < 0.56) holes[idx] = SNOWMAN;
    else if (roll < 0.80) holes[idx] = BOMB;
    else holes[idx] = ANGRY_SNOWMAN;
  }

  holeState[idx] = 1; // rising
  stayDuration[idx] = int(random(900, 1750)) - (level * 120);
  if (stayDuration[idx] < 550) stayDuration[idx] = 550;
}

void updatePhysics() {
  // Spring-bounce physics for the red pixel hammer
  float targetAngle = hammerPressed ? -1.05 : 0.0;
  float force = (targetAngle - hammerAngle) * 0.22;
  hammerVel = (hammerVel + force) * 0.72;
  hammerAngle += hammerVel;

  int now = millis();

  // Dynamic pop-up, stay, and pop-down lifecycle for each hole
  for (int i = 0; i < TOTAL_HOLES; i++) {
    if (holeState[i] == 1) { // Rising
      popAnim[i] += 0.16;
      if (popAnim[i] >= 1.0) {
        popAnim[i] = 1.0;
        holeState[i] = 2; // Staying up
        stayTimer[i] = now;
      }
    } else if (holeState[i] == 2) { // Staying up
      if (now - stayTimer[i] >= stayDuration[i]) {
        holeState[i] = 3; // Sinking back down
      }
    } else if (holeState[i] == 3) { // Sinking down
      popAnim[i] -= 0.14;
      if (popAnim[i] <= 0.0) {
        resetHole(i);
      }
    }
  }

  if (floatingTimer > 0) {
    floatingTimer--;
    floatingY -= 1.2;
  }
}

void triggerAngryAttack(PVector pos) {
  angryAttacking = true;
  angryAttackTimer = 0;
  angryOrigin.set(pos.x, pos.y - 40);
  flashAlpha = 240;
  eatRadius = 20;
}

void updateAngryAttack() {
  angryAttackTimer++;
  eatRadius += 16;

  // Periodic red flash while it eats the board
  if (angryAttackTimer % 12 == 0) {
    flashAlpha = 180;
  }

  if (angryAttackTimer > 55) {
    angryAttacking = false;
    triggerGameOver("The Red-Eyed Snowman ate the holes! Try again.");
  }
}

void drawAngryHoleEater() {
  // Expanding dark/red jaws eating the holes
  noStroke();
  fill(20, 0, 0, 220);
  ellipse(angryOrigin.x, angryOrigin.y, eatRadius * 2.2, eatRadius * 2.2);

  // Giant angry red eyes staring at the player
  float eyeSize = min(eatRadius * 0.35, 90);
  fill(255, 15, 15);
  rect(angryOrigin.x - eyeSize * 1.4, angryOrigin.y - eyeSize * 0.6, eyeSize, eyeSize);
  rect(angryOrigin.x + eyeSize * 0.4, angryOrigin.y - eyeSize * 0.6, eyeSize, eyeSize);

  fill(255, 220, 180);
  float glint = eyeSize * 0.28;
  rect(angryOrigin.x - eyeSize * 1.2, angryOrigin.y - eyeSize * 0.45, glint, glint);
  rect(angryOrigin.x + eyeSize * 0.6, angryOrigin.y - eyeSize * 0.45, glint, glint);
}

void spawnExplosion(float x, float y) {
  for (int i = 0; i < 24; i++) {
    float angle = random(TWO_PI);
    float speed = random(2.5, 8.5);
    color c;
    int r = int(random(3));
    if (r == 0) c = color(255, 220, 40);
    else if (r == 1) c = color(255, 120, 20);
    else c = color(220, 40, 20);
    particles.add(new Particle(x, y, cos(angle) * speed, sin(angle) * speed, c));
  }
}

void updateParticles() {
  for (int i = particles.size() - 1; i >= 0; i--) {
    Particle p = particles.get(i);
    p.update();
    if (p.life <= 0) particles.remove(i);
  }
}

void drawParticles() {
  for (Particle p : particles) {
    p.display();
  }
}

void mousePressed() {
  hammerPressed = true;
  hammerAngle = -1.15;
  hammerVel = 0.25;

  if (gameState == STATE_PLAYING && !angryAttacking) {
    checkHit(mouseX, mouseY);
  } else if (gameState != STATE_PLAYING) {
    handleMenuClick(mouseX, mouseY);
  }
}

void mouseReleased() {
  hammerPressed = false;
}

void checkHit(float x, float y) {
  for (int i = 0; i < TOTAL_HOLES; i++) {
    if (holes[i] == NONE || popAnim[i] < 0.25) continue;

    PVector p = holeCenters[i];
    if (dist(x, y, p.x, p.y - 25) <= HOLE_RADIUS + 10) {
      int hitType = holes[i];
      resetHole(i);

      if (hitType == SNOWMAN) {
        score += 10;
        snowmenSmashed++;
        showFloating("+10", p.x, p.y - 60, color(0, 150, 50));
      } else if (hitType == BOMB) {
        bombsHit++;
        spawnExplosion(p.x, p.y - 28);
        flashAlpha = 110;
        showFloating("BOOM! (" + bombsHit + "/3)", p.x, p.y - 60, color(220, 40, 0));
        if (bombsHit >= 3) {
          triggerGameOver("You hammered 3 bombs!");
        }
      } else if (hitType == ANGRY_SNOWMAN) {
        showFloating("OH NO!", p.x, p.y - 60, color(255, 0, 0));
        triggerAngryAttack(p);
      }
      break;
    }
  }
}

void triggerGameOver(String reason) {
  endReason = reason;
  gameState = STATE_GAME_OVER;
}

void showFloating(String txt, float x, float y, color c) {
  floatingText = txt;
  floatingX = x;
  floatingY = y;
  floatingColor = c;
  floatingTimer = 35;
}

void handleMenuClick(float x, float y) {
  float bx = width / 2 - 120;
  float by = 390;
  float bw = 240;
  float bh = 52;

  if (x >= bx && x <= bx + bw && y >= by && y <= by + bh) {
    if (gameState == STATE_MENU || gameState == STATE_VICTORY) {
      score = 0;
      startLevel(1);
    } else if (gameState == STATE_LEVEL_COMPLETE) {
      startLevel(level + 1);
    } else if (gameState == STATE_GAME_OVER) {
      // Retry the current level
      startLevel(level);
    }
  }
}

// ==================== PIXEL DRAWING ====================

void drawHUD() {
  noStroke();
  fill(28, 48, 80);
  rect(16, 14, width - 32, 72);
  fill(42, 68, 108);
  rect(20, 18, width - 40, 64);

  textAlign(LEFT, BASELINE);
  textSize(18);
  fill(255);
  text("LVL: " + level + "/3", 36, 44);
  text("QUOTA: " + snowmenSmashed + "/" + levelQuota, 145, 44);
  text("SCORE: " + score, 305, 44);
  text("TIME: " + timeLeft + "s", 445, 44);

  if (level >= 2) {
    fill(bombsHit >= 2 ? color(255, 80, 80) : color(255, 200, 70));
    text("BOMB: " + bombsHit + "/3", 555, 44);
  } else {
    fill(160, 210, 255);
    text("NO BOMBS", 555, 44);
  }

  textSize(13);
  fill(205, 225, 248);
  String hint = "";
  if (level == 1) hint = "Reach the quota before time runs out! They pop up & duck back down.";
  else if (level == 2) hint = "Avoid plain BOMBS (3 explosions = Game Over) & meet the quota!";
  else hint = "Level 3: Avoid BOMBS & RED-EYED SNOWMEN (1 hit = eats the holes!).";
  text(hint, 36, 69);
}

void drawBoard() {
  for (int i = 0; i < TOTAL_HOLES; i++) {
    PVector p = holeCenters[i];

    // Pixel snow mound base
    noStroke();
    fill(175, 200, 222);
    rect(p.x - HOLE_RADIUS - 12, p.y + 18, (HOLE_RADIUS + 12) * 2, 28);
    rect(p.x - HOLE_RADIUS - 4, p.y + 12, (HOLE_RADIUS + 4) * 2, 40);

    // Dark pixel hole interior
    fill(28, 38, 52);
    rect(p.x - HOLE_RADIUS, p.y + 16, HOLE_RADIUS * 2, 24);
    rect(p.x - HOLE_RADIUS + 8, p.y + 12, (HOLE_RADIUS - 😎 * 2, 32);

    // Clip so entity rises cleanly from inside the hole
    clip(p.x - HOLE_RADIUS - 12, p.y - 120, (HOLE_RADIUS + 12) * 2, 152);

    if (popAnim[i] > 0.02) {
      float yOffset = (1.0 - popAnim[i]) * 96;
      if (holes[i] == SNOWMAN) {
        drawPixelSnowman(p.x, p.y + yOffset, false);
      } else if (holes[i] == ANGRY_SNOWMAN) {
        drawPixelSnowman(p.x, p.y + yOffset, true);
      } else if (holes[i] == BOMB) {
        drawPixelBomb(p.x, p.y + yOffset);
      }
    }

    noClip();

    // Front pixel snow rim
    noStroke();
    fill(242, 249, 255);
    rect(p.x - HOLE_RADIUS - 4, p.y + 38, (HOLE_RADIUS + 4) * 2, 8);
    rect(p.x - HOLE_RADIUS + 4, p.y + 44, (HOLE_RADIUS - 4) * 2, 6);
  }
}

void drawPixelSnowman(float cx, float cy, boolean angry) {
  noStroke();
  // Snap coordinates to pixel grid
  float x = round(cx);
  float y = round(cy);

  // Lower body (pixel oval)
  fill(255);
  rect(x - 7*PX, y - 6*PX, 14*PX, 10*PX);
  rect(x - 5*PX, y - 8*PX, 10*PX, 14*PX);

  // Scarf
  fill(angry ? color(190, 0, 0) : color(35, 130, 225));
  rect(x - 6*PX, y - 8*PX, 12*PX, 3*PX);
  rect(x + 2*PX, y - 5*PX, 3*PX, 4*PX);

  // Head
  fill(255);
  rect(x - 5*PX, y - 16*PX, 10*PX, 8*PX);
  rect(x - 6*PX, y - 15*PX, 12*PX, 6*PX);

  // Carrot nose
  fill(255, 135, 20);
  rect(x + 0*PX, y - 12*PX, 5*PX, 2*PX);
  rect(x + 5*PX, y - 11.5*PX, 2*PX, 1*PX);

  if (angry) {
    // Glowing red pixel eyes
    fill(255, 20, 20);
    rect(x - 4*PX, y - 14*PX, 2*PX, 2*PX);
    rect(x + 2*PX, y - 14*PX, 2*PX, 2*PX);
    // Angry eyebrows
    fill(0);
    rect(x - 5*PX, y - 15.5*PX, 3*PX, 1*PX);
    rect(x + 2*PX, y - 15.5*PX, 3*PX, 1*PX);
  } else {
    // Coal pixel eyes
    fill(20);
    rect(x - 3*PX, y - 14*PX, 2*PX, 2*PX);
    rect(x + 2*PX, y - 14*PX, 2*PX, 2*PX);
    // Smile
    rect(x - 2*PX, y - 9.5*PX, 1*PX, 1*PX);
    rect(x + 0*PX, y - 9*PX, 1*PX, 1*PX);
    rect(x + 2*PX, y - 9.5*PX, 1*PX, 1*PX);
  }

  // Top hat
  fill(angry ? color(55, 0, 0) : color(38, 38, 44));
  rect(x - 6*PX, y - 18*PX, 12*PX, 2*PX);
  rect(x - 4*PX, y - 24*PX, 8*PX, 6*PX);
  fill(angry ? color(255, 0, 0) : color(220, 45, 45));
  rect(x - 4*PX, y - 20*PX, 8*PX, 2*PX);
}

void drawPixelBomb(float cx, float cy) {
  noStroke();
  float x = round(cx);
  float y = round(cy);

  // Fuse
  fill(190, 145, 95);
  rect(x + 0*PX, y - 15*PX, 2*PX, 3*PX);
  rect(x + 2*PX, y - 17*PX, 3*PX, 2*PX);

  // Spark
  fill(255, 190, 0);
  rect(x + 5*PX, y - 18*PX, 3*PX, 3*PX);
  fill(255, 255, 90);
  rect(x + 6*PX, y - 17*PX, 1*PX, 1*PX);

  // Plain black pixel bomb body (no TNT label)
  fill(28, 30, 36);
  rect(x - 7*PX, y - 11*PX, 14*PX, 10*PX);
  rect(x - 5*PX, y - 13*PX, 10*PX, 14*PX);

  // Pixel shine highlight
  fill(120, 128, 145);
  rect(x - 4*PX, y - 10*PX, 3*PX, 2*PX);
  rect(x - 5*PX, y - 8*PX, 2*PX, 2*PX);
}

void drawPixelHammer(float x, float y, float angle) {
  pushMatrix();
  translate(x, y);
  rotate(angle);
  noStroke();

  // Wooden pixel handle
  fill(185, 120, 50);
  rect(-2*PX, -1*PX, 4*PX, 16*PX);
  fill(130, 80, 30);
  rect(1*PX, -1*PX, 1*PX, 16*PX);

  // Red bouncy pixel head
  fill(225, 35, 35);
  rect(-9*PX, -9*PX, 18*PX, 10*PX);

  // Rubber bumper ends
  fill(255, 85, 85);
  rect(-11*PX, -10*PX, 3*PX, 12*PX);
  rect(8*PX, -10*PX, 3*PX, 12*PX);

  // Pixel highlight
  fill(255, 175, 175);
  rect(-6*PX, -8*PX, 10*PX, 2*PX);

  popMatrix();
}

void drawOverlay() {
  noStroke();
  fill(15, 28, 48, 200);
  rect(0, 0, width, height);

  String title = "";
  String sub = "";
  String btnText = "";

  if (gameState == STATE_MENU) {
    title = "WHACK-A-SNOWMAN";
    sub = "Pixel Edition • Dynamic Holes • Quotas • Angry Snowman";
    btnText = "START LEVEL 1";
  } else if (gameState == STATE_LEVEL_COMPLETE) {
    title = "LEVEL " + level + " CLEARED!";
    sub = "Quota met (" + snowmenSmashed + "/" + levelQuota + ")! Score: " + score;
    btnText = "NEXT LEVEL";
  } else if (gameState == STATE_GAME_OVER) {
    title = "GAME OVER";
    sub = endReason;
    btnText = "RETRY LEVEL " + level;
  } else if (gameState == STATE_VICTORY) {
    title = "YOU BEAT ALL 3 LEVELS!";
    sub = "Final Score: " + score;
    btnText = "PLAY AGAIN";
  }

  textAlign(CENTER, CENTER);
  fill(255);
  textSize(38);
  text(title, width / 2, 260);

  textSize(17);
  fill(220, 235, 255);
  text(sub, width / 2, 320);

  // Pixel button
  fill(225, 45, 45);
  rect(width / 2 - 120, 390, 240, 52);
  fill(255, 100, 100);
  rect(width / 2 - 120, 390, 240, 6);
  fill(255);
  textSize(19);
  text(btnText, width / 2, 417);
}

// ==================== PARTICLE CLASS ====================

class Particle {
  float x, y, vx, vy;
  int life = 28;
  color c;

  Particle(float x, float y, float vx, float vy, color c) {
    this.x = x;
    this.y = y;
    this.vx = vx;
    this.vy = vy;
    this.c = c;
  }

  void update() {
    x += vx;
    y += vy;
    vy += 0.25; // slight gravity
    life--;
  }

  void display() {
    noStroke();
    fill(c, map(life, 0, 28, 0, 255));
    rect(x, y, PX * 2, PX * 2);
  }
}
