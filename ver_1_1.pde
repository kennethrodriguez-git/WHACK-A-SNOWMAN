// Whack-a-Snowman (Retro Pixel Edition - Full Screen + Audio + Animations)
// - Quotas: Level 1 = 27, Level 2 = 23, Level 3 = 17
// - Same starting speed across all 3 levels, gently accelerating over time
// - Full screen with scaled 5-hole staggered layout
// - Screen shake + snow puff on snowman hit
// - Bomb hit: explosion + screen shake + minus 1 snowman from quota
// - Sound effects & looping background music (processing.sound)

import processing.sound.*;

final int TOTAL_HOLES = 5;
final int LEVEL_DURATION = 30; // seconds per level
final int PX = 4;              // Pixel block size

// Pacing (starts the same for all 3 levels, speeds up gently over time)
final int START_SPAWN_DELAY = 1250;
final int MIN_SPAWN_DELAY = 720;
final int MAX_ACTIVE_HOLES = 2;

// Entity types
final int NONE = 0;
final int SNOWMAN = 1;
final int BOMB = 2;
final int ANGRY_SNOWMAN = 3;

// Game states
final int STATE_MENU = 0;
final int STATE_COUNTDOWN = 1;
final int STATE_PLAYING = 2;
final int STATE_LEVEL_COMPLETE = 3;
final int STATE_GAME_OVER = 4;
final int STATE_VICTORY = 5;

int gameState = STATE_MENU;
int level = 1;
int score = 0;
int snowmenSmashed = 0;
int levelQuota = 27;
int bombsHit = 0;
int timeLeft = LEVEL_DURATION;
String endReason = "";

// Responsive layout values
float holeRadius = 56;

// Pre-start countdown
int countdownValue = 3;
int countdownStartTime = 0;

// Per-hole dynamic state
int[] holes = new int[TOTAL_HOLES];
PVector[] holeCenters = new PVector[TOTAL_HOLES];
float[] popAnim = new float[TOTAL_HOLES];      // 0 = hidden, 1 = fully up
int[] holeState = new int[TOTAL_HOLES];        // 0 = empty, 1 = rising, 2 = staying, 3 = sinking
int[] stayTimer = new int[TOTAL_HOLES];        // millis when entity started staying up
int[] stayDuration = new int[TOTAL_HOLES];     // how long it stays before going back down

// Timers
int lastSpawnTime = 0;
int spawnDelay = START_SPAWN_DELAY;
int lastSecondTime = 0;

// Red Bouncy Hammer physics
float hammerAngle = 0;
float hammerVel = 0;
boolean hammerPressed = false;

// Screen shake
float shakeIntensity = 0;

// Floating feedback text
String floatingText = "";
float floatingX, floatingY;
int floatingTimer = 0;
color floatingColor;

// Particles (snow puffs + bomb explosions)
ArrayList<Particle> particles = new ArrayList<Particle>();

// Angry snowman flash & "eating the holes" effect
boolean angryAttacking = false;
int angryAttackTimer = 0;
float flashAlpha = 0;
float eatRadius = 0;
PVector angryOrigin = new PVector(0, 0);

// Audio files (place these in your sketch's "data" folder)
SoundFile bgmSound;
SoundFile hitSound;
SoundFile bombSound;
SoundFile angrySound;
SoundFile victorySound;

void setup() {
  fullScreen();
  noSmooth(); // Crisp pixel look
  noCursor();

  // Position 5 holes proportionally for full screen
  holeRadius = min(width, height) * 0.085;
  float topY = height * 0.44;
  float botY = height * 0.76;
  float spreadX = width * 0.24;

  holeCenters[0] = new PVector(width * 0.5 - spreadX, topY); // Top left
  holeCenters[1] = new PVector(width * 0.5, topY);           // Top center
  holeCenters[2] = new PVector(width * 0.5 + spreadX, topY); // Top right
  holeCenters[3] = new PVector(width * 0.5 - spreadX * 0.5, botY); // Bottom left
  holeCenters[4] = new PVector(width * 0.5 + spreadX * 0.5, botY); // Bottom right

  for (int i = 0; i < TOTAL_HOLES; i++) {
    resetHole(i);
  }

  // Load sound files safely
  bgmSound = loadSoundSafe("bgm.mp3");
  hitSound = loadSoundSafe("hit.mp3");
  bombSound = loadSoundSafe("bomb.mp3");
  angrySound = loadSoundSafe("angry.mp3");
  victorySound = loadSoundSafe("victory.mp3");

  if (bgmSound != null) {
    bgmSound.amp(0.35);
    bgmSound.loop();
  }
}

SoundFile loadSoundSafe(String filename) {
  try {
    return new SoundFile(this, filename);
  } catch (Exception e) {
    println("Could not load sound: " + filename + " (make sure it is in the data folder)");
    return null;
  }
}

void playSoundSafe(SoundFile sf) {
  if (sf != null) {
    sf.play();
  }
}

void resetHole(int i) {
  holes[i] = NONE;
  holeState[i] = 0;
  popAnim[i] = 0;
}

void draw() {
  pushMatrix();

  // Apply screen shake if active
  if (shakeIntensity > 0.2) {
    translate(random(-shakeIntensity, shakeIntensity), random(-shakeIntensity, shakeIntensity));
    shakeIntensity *= 0.84;
  } else {
    shakeIntensity = 0;
  }

  // Winter sky background
  background(195, 226, 248);
  noStroke();
  fill(228, 242, 255);
  rect(0, height * 0.21, width, height * 0.79);

  if (gameState == STATE_COUNTDOWN) {
    updateCountdown();
  } else if (gameState == STATE_PLAYING) {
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
    textSize(24);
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

  popMatrix();

  // Countdown & overlays stay crisp (unshaken)
  if (gameState == STATE_COUNTDOWN) {
    drawCountdownOverlay();
  } else if (gameState != STATE_PLAYING) {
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
  spawnDelay = START_SPAWN_DELAY;
  endReason = "";
  angryAttacking = false;
  angryAttackTimer = 0;
  flashAlpha = 0;
  eatRadius = 0;
  shakeIntensity = 0;
  particles.clear();

  // Quotas: Level 1 = 27, Level 2 = 23, Level 3 = 17
  if (lvl == 1) {
    levelQuota = 27;
  } else if (lvl == 2) {
    levelQuota = 23;
  } else {
    levelQuota = 17;
  }

  for (int i = 0; i < TOTAL_HOLES; i++) {
    resetHole(i);
  }

  // Start pre-game countdown
  gameState = STATE_COUNTDOWN;
  countdownValue = 3;
  countdownStartTime = millis();
}

void updateCountdown() {
  int elapsed = millis() - countdownStartTime;
  if (elapsed < 1000) {
    countdownValue = 3;
  } else if (elapsed < 2000) {
    countdownValue = 2;
  } else if (elapsed < 3000) {
    countdownValue = 1;
  } else if (elapsed < 3600) {
    countdownValue = 0; // "GO!"
  } else {
    gameState = STATE_PLAYING;
    lastSpawnTime = millis();
    lastSecondTime = millis();
    spawnEntity();
  }
}

void drawCountdownOverlay() {
  noStroke();
  fill(15, 28, 48, 150);
  rect(0, 0, width, height);

  textAlign(CENTER, CENTER);
  fill(255);
  textSize(28);
  text("LEVEL " + level + "  —  QUOTA: " + levelQuota + " SNOWMEN", width / 2, height / 2 - 80);

  textSize(110);
  if (countdownValue > 0) {
    fill(255, 220, 70);
    text(str(countdownValue), width / 2, height / 2 + 20);
  } else {
    fill(100, 255, 130);
    text("GO!", width / 2, height / 2 + 20);
  }
}

int countActiveHoles() {
  int count = 0;
  for (int i = 0; i < TOTAL_HOLES; i++) {
    if (holes[i] != NONE) count++;
  }
  return count;
}

void updateGameLogic() {
  int now = millis();

  // 1-second timer & gentle acceleration over time
  if (now - lastSecondTime >= 1000) {
    lastSecondTime = now;
    timeLeft--;

    if (spawnDelay > MIN_SPAWN_DELAY) {
      spawnDelay -= 18;
    }

    if (timeLeft <= 0) {
      if (snowmenSmashed >= levelQuota) {
        playSoundSafe(victorySound);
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

  // Gradually accelerating spawn rate with max 2 active holes
  if (now - lastSpawnTime >= spawnDelay) {
    lastSpawnTime = now;
    if (countActiveHoles() < MAX_ACTIVE_HOLES) {
      spawnEntity();
    }
  }
}

void spawnEntity() {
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
    holes[idx] = (roll < 0.78) ? SNOWMAN : BOMB;
  } else {
    // Level 3: Normal, Bomb, and Angry Red-Eyed Snowman
    if (roll < 0.68) holes[idx] = SNOWMAN;
    else if (roll < 0.86) holes[idx] = BOMB;
    else holes[idx] = ANGRY_SNOWMAN;
  }

  holeState[idx] = 1; // rising
  stayDuration[idx] = int(random(1400, 1900));
}

void updatePhysics() {
  // Spring-bounce physics for the red pixel hammer
  float targetAngle = hammerPressed ? -1.05 : 0.0;
  float force = (targetAngle - hammerAngle) * 0.22;
  hammerVel = (hammerVel + force) * 0.72;
  hammerAngle += hammerVel;

  int now = millis();

  // Smooth pop-up, stay, and pop-down lifecycle
  for (int i = 0; i < TOTAL_HOLES; i++) {
    if (holeState[i] == 1) { // Rising smoothly
      popAnim[i] += 0.11;
      if (popAnim[i] >= 1.0) {
        popAnim[i] = 1.0;
        holeState[i] = 2; // Staying up
        stayTimer[i] = now;
      }
    } else if (holeState[i] == 2) { // Staying up clearly
      if (now - stayTimer[i] >= stayDuration[i]) {
        holeState[i] = 3; // Sinking back down
      }
    } else if (holeState[i] == 3) { // Sinking smoothly
      popAnim[i] -= 0.10;
      if (popAnim[i] <= 0.0) {
        resetHole(i);
      }
    }
  }

  if (floatingTimer > 0) {
    floatingTimer--;
    floatingY -= 1.5;
  }
}

void triggerAngryAttack(PVector pos) {
  playSoundSafe(angrySound);
  angryAttacking = true;
  angryAttackTimer = 0;
  angryOrigin.set(pos.x, pos.y - 40);
  flashAlpha = 240;
  eatRadius = 20;
  shakeIntensity = 18;
}

void updateAngryAttack() {
  angryAttackTimer++;
  eatRadius += max(width, height) * 0.032;

  if (angryAttackTimer % 12 == 0) {
    flashAlpha = 180;
    shakeIntensity = 12;
  }

  if (angryAttackTimer > 55) {
    angryAttacking = false;
    triggerGameOver("The Red-Eyed Snowman ate the holes! Try again.");
  }
}

void drawAngryHoleEater() {
  noStroke();
  fill(20, 0, 0, 220);
  ellipse(angryOrigin.x, angryOrigin.y, eatRadius * 2.2, eatRadius * 2.2);

  float eyeSize = min(eatRadius * 0.35, 130);
  fill(255, 15, 15);
  rect(angryOrigin.x - eyeSize * 1.4, angryOrigin.y - eyeSize * 0.6, eyeSize, eyeSize);
  rect(angryOrigin.x + eyeSize * 0.4, angryOrigin.y - eyeSize * 0.6, eyeSize, eyeSize);

  fill(255, 220, 180);
  float glint = eyeSize * 0.28;
  rect(angryOrigin.x - eyeSize * 1.2, angryOrigin.y - eyeSize * 0.45, glint, glint);
  rect(angryOrigin.x + eyeSize * 0.6, angryOrigin.y - eyeSize * 0.45, glint, glint);
}

void spawnSnowPuff(float x, float y) {
  for (int i = 0; i < 12; i++) {
    float angle = random(TWO_PI);
    float speed = random(1.8, 5.5);
    color c = (random(1) < 0.7) ? color(255) : color(200, 230, 255);
    particles.add(new Particle(x, y, cos(angle) * speed, sin(angle) * speed - 1.5, c, 20));
  }
}

void spawnExplosion(float x, float y) {
  for (int i = 0; i < 32; i++) {
    float angle = random(TWO_PI);
    float speed = random(3.0, 10.5);
    color c;
    int r = int(random(3));
    if (r == 0) c = color(255, 220, 40);
    else if (r == 1) c = color(255, 120, 20);
    else c = color(220, 40, 20);
    particles.add(new Particle(x, y, cos(angle) * speed, sin(angle) * speed, c, 32));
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
  } else if (gameState != STATE_PLAYING && gameState != STATE_COUNTDOWN) {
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
    if (dist(x, y, p.x, p.y - 25) <= holeRadius + 18) {
      int hitType = holes[i];
      resetHole(i);

      if (hitType == SNOWMAN) {
        score += 10;
        snowmenSmashed++;
        shakeIntensity = 6; // Little shake on normal snowman hit
        spawnSnowPuff(p.x, p.y - 35);
        playSoundSafe(hitSound);
        showFloating("+10", p.x, p.y - 68, color(0, 150, 50));
      } else if (hitType == BOMB) {
        bombsHit++;
        if (snowmenSmashed > 0) {
          snowmenSmashed--; // Minus 1 snowman if bomb is hit
        }
        shakeIntensity = 15; // Bigger shake on bomb explosion
        spawnExplosion(p.x, p.y - 28);
        playSoundSafe(bombSound);
        flashAlpha = 130;
        showFloating("BOOM! -1 SNOWMAN (" + bombsHit + "/3)", p.x, p.y - 68, color(220, 40, 0));
        if (bombsHit >= 3) {
          triggerGameOver("You hammered 3 bombs!");
        }
      } else if (hitType == ANGRY_SNOWMAN) {
        showFloating("OH NO!", p.x, p.y - 68, color(255, 0, 0));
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
  floatingTimer = 38;
}

void handleMenuClick(float x, float y) {
  float bx = width / 2 - 140;
  float by = height * 0.62;
  float bw = 280;
  float bh = 58;

  if (x >= bx && x <= bx + bw && y >= by && y <= by + bh) {
    if (gameState == STATE_MENU || gameState == STATE_VICTORY) {
      score = 0;
      startLevel(1);
    } else if (gameState == STATE_LEVEL_COMPLETE) {
      startLevel(level + 1);
    } else if (gameState == STATE_GAME_OVER) {
      startLevel(level);
    }
  }
}

// ==================== PIXEL DRAWING ====================

void drawHUD() {
  noStroke();
  float pad = 20;
  float hudH = 82;
  fill(28, 48, 80);
  rect(pad, 14, width - pad * 2, hudH);
  fill(42, 68, 108);
  rect(pad + 4, 18, width - (pad + 4) * 2, hudH - 8);

  textAlign(LEFT, BASELINE);
  textSize(22);
  fill(255);
  text("LVL: " + level + "/3", pad + 26, 48);
  text("QUOTA: " + snowmenSmashed + "/" + levelQuota, width * 0.22, 48);
  text("SCORE: " + score, width * 0.45, 48);
  text("TIME: " + timeLeft + "s", width * 0.65, 48);

  if (level >= 2) {
    fill(bombsHit >= 2 ? color(255, 80, 80) : color(255, 200, 70));
    text("BOMB: " + bombsHit + "/3", width * 0.81, 48);
  } else {
    fill(160, 210, 255);
    text("NO BOMBS", width * 0.81, 48);
  }

  textSize(15);
  fill(205, 225, 248);
  String hint = "";
  if (level == 1) hint = "Smash " + levelQuota + " snowmen before time runs out!";
  else if (level == 2) hint = "Smash " + levelQuota + " snowmen & avoid BOMBS (3 hits = Game Over, -1 snowman per bomb).";
  else hint = "Smash " + levelQuota + " snowmen! Avoid BOMBS & RED-EYED SNOWMEN (1 hit = eats the holes!).";
  text(hint, pad + 26, 76);
}

void drawBoard() {
  for (int i = 0; i < TOTAL_HOLES; i++) {
    PVector p = holeCenters[i];

    // Pixel snow mound base
    noStroke();
    fill(175, 200, 222);
    rect(p.x - holeRadius - 12, p.y + 18, (holeRadius + 12) * 2, 28);
    rect(p.x - holeRadius - 4, p.y + 12, (holeRadius + 4) * 2, 40);

    // Dark pixel hole interior
    fill(28, 38, 52);
    rect(p.x - holeRadius, p.y + 16, holeRadius * 2, 24);
    rect(p.x - holeRadius + 8, p.y + 12, (holeRadius - 😎 * 2, 32);

    // Clip so entity rises cleanly from inside the hole
    clip(p.x - holeRadius - 12, p.y - 135, (holeRadius + 12) * 2, 168);

    if (popAnim[i] > 0.02) {
      float yOffset = (1.0 - popAnim[i]) * 102;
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
    rect(p.x - holeRadius - 4, p.y + 38, (holeRadius + 4) * 2, 8);
    rect(p.x - holeRadius + 4, p.y + 44, (holeRadius - 4) * 2, 6);
  }
}

void drawPixelSnowman(float cx, float cy, boolean angry) {
  noStroke();
  float x = round(cx);
  float y = round(cy);

  // Lower body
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

  // Plain black pixel bomb body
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
    sub = "3 Levels • Quotas: 27 / 23 / 17 • Pixel Art";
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
  textSize(46);
  text(title, width / 2, height * 0.38);

  textSize(20);
  fill(220, 235, 255);
  text(sub, width / 2, height * 0.49);

  // Pixel button
  float bx = width / 2 - 140;
  float by = height * 0.62;
  fill(225, 45, 45);
  rect(bx, by, 280, 58);
  fill(255, 100, 100);
  rect(bx, by, 280, 6);
  fill(255);
  textSize(22);
  text(btnText, width / 2, by + 30);
}

// ==================== PARTICLE CLASS ====================

class Particle {
  float x, y, vx, vy;
  int life, maxLife;
  color c;

  Particle(float x, float y, float vx, float vy, color c, int maxLife) {
    this.x = x;
    this.y = y;
    this.vx = vx;
    this.vy = vy;
    this.c = c;
    this.life = maxLife;
    this.maxLife = maxLife;
  }

  void update() {
    x += vx;
    y += vy;
    vy += 0.25;
    life--;
  }

  void display() {
    noStroke();
    fill(c, map(life, 0, maxLife, 0, 255));
    rect(x, y, PX * 2, PX * 2);
  }
}
