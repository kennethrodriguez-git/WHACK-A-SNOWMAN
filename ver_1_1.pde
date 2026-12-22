// Whack-a-Snowman (Processing / Java Mode)
// 3 Levels:
// Level 1: Normal snowmen, getting faster over time
// Level 2: Normal snowmen + Bombs (3 bomb hits = Game Over)
// Level 3: Normal snowmen + Bombs + Angry Red-Eyed Snowmen (1 hit = Game Over)

final int ROWS = 3;
final int COLS = 3;
final int TOTAL_HOLES = ROWS * COLS;
final int HOLE_RADIUS = 58;
final int LEVEL_DURATION = 30; // seconds per level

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
int bombsHit = 0;
int timeLeft = LEVEL_DURATION;
String endReason = "";

// Grid data
int[] holes = new int[TOTAL_HOLES];
PVector[] holeCenters = new PVector[TOTAL_HOLES];
float[] popAnim = new float[TOTAL_HOLES];

// Timers (using millis())
int lastSpawnTime = 0;
int spawnDelay = 1100;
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

void setup() {
  size(680, 640);
  noCursor(); // Hide system cursor so the red bouncy hammer is your pointer

  int startX = 160;
  int startY = 210;
  int gapX = 180;
  int gapY = 155;

  for (int r = 0; r < ROWS; r++) {
    for (int c = 0; c < COLS; c++) {
      int idx = r * COLS + c;
      holeCenters[idx] = new PVector(startX + c * gapX, startY + r * gapY);
      holes[idx] = NONE;
      popAnim[idx] = 0;
    }
  }
}

void draw() {
  // Winter background
  background(210, 235, 250);
  noStroke();
  fill(235, 246, 255);
  ellipse(width / 2, height / 2 + 120, width + 220, height);

  if (gameState == STATE_PLAYING) {
    updateGameLogic();
  }

  updatePhysics();
  drawHUD();
  drawBoard();

  // Floating text popup
  if (floatingTimer > 0) {
    fill(floatingColor);
    textAlign(CENTER, CENTER);
    textSize(22);
    text(floatingText, floatingX, floatingY);
  }

  // Menu / End overlays
  if (gameState != STATE_PLAYING) {
    drawOverlay();
  }

  // Draw the red bouncy hammer on top of everything
  drawBouncyHammer(mouseX, mouseY, hammerAngle);
}

void startLevel(int lvl) {
  level = lvl;
  bombsHit = 0;
  timeLeft = LEVEL_DURATION;
  endReason = "";
  gameState = STATE_PLAYING;

  for (int i = 0; i < TOTAL_HOLES; i++) {
    holes[i] = NONE;
    popAnim[i] = 0;
  }

  if (lvl == 1) spawnDelay = 1100;
  else if (lvl == 2) spawnDelay = 950;
  else spawnDelay = 850;

  lastSpawnTime = millis();
  lastSecondTime = millis();
  spawnEntity();
}

void updateGameLogic() {
  int now = millis();

  // Countdown every 1 second & speed up
  if (now - lastSecondTime >= 1000) {
    lastSecondTime = now;
    timeLeft--;

    int minDelay = (level == 1) ? 450 : (level == 2) ? 400 : 360;
    if (spawnDelay > minDelay) {
      spawnDelay -= 25;
    }

    if (timeLeft <= 0) {
      if (level < 3) {
        gameState = STATE_LEVEL_COMPLETE;
      } else {
        gameState = STATE_VICTORY;
      }
    }
  }

  // Spawn new snowman/bomb
  if (now - lastSpawnTime >= spawnDelay) {
    lastSpawnTime = now;
    spawnEntity();
  }
}

void spawnEntity() {
  // Randomly clear some holes so the board stays dynamic
  for (int i = 0; i < TOTAL_HOLES; i++) {
    if (random(1) < 0.35) {
      holes[i] = NONE;
    }
  }

  int idx = int(random(TOTAL_HOLES));
  float roll = random(1);

  if (level == 1) {
    holes[idx] = SNOWMAN;
  } else if (level == 2) {
    holes[idx] = (roll < 0.70) ? SNOWMAN : BOMB;
  } else {
    // Level 3: Normal, Bomb, and Angry Red-Eyed Snowman
    if (roll < 0.55) {
      holes[idx] = SNOWMAN;
    } else if (roll < 0.80) {
      holes[idx] = BOMB;
    } else {
      holes[idx] = ANGRY_SNOWMAN;
    }
  }
}

void updatePhysics() {
  // Spring-bounce physics for the red hammer
  float targetAngle = hammerPressed ? -1.05 : 0.0;
  float stiffness = 0.22;
  float damping = 0.72;

  float force = (targetAngle - hammerAngle) * stiffness;
  hammerVel = (hammerVel + force) * damping;
  hammerAngle += hammerVel;

  // Smooth pop-up animation
  for (int i = 0; i < TOTAL_HOLES; i++) {
    float target = (holes[i] == NONE) ? 0.0 : 1.0;
    popAnim[i] += (target - popAnim[i]) * 0.25;
  }

  if (floatingTimer > 0) {
    floatingTimer--;
    floatingY -= 1;
  }
}

void mousePressed() {
  hammerPressed = true;
  hammerAngle = -1.15;
  hammerVel = 0.25; // Bouncy swing!

  if (gameState == STATE_PLAYING) {
    checkHit(mouseX, mouseY);
  } else {
    handleMenuClick(mouseX, mouseY);
  }
}

void mouseReleased() {
  hammerPressed = false;
}

void checkHit(float x, float y) {
  for (int i = 0; i < TOTAL_HOLES; i++) {
    if (holes[i] == NONE || popAnim[i] < 0.2) continue;

    PVector p = holeCenters[i];
    if (dist(x, y, p.x, p.y - 25) <= HOLE_RADIUS + 10) {
      int hitType = holes[i];
      holes[i] = NONE;
      popAnim[i] = 0;

      if (hitType == SNOWMAN) {
        score += 10;
        showFloating("+10", p.x, p.y - 60, color(0, 140, 60));
      } else if (hitType == BOMB) {
        bombsHit++;
        showFloating("BOOM! (" + bombsHit + "/3)", p.x, p.y - 60, color(220, 60, 0));
        if (bombsHit >= 3) {
          triggerGameOver("You hammered 3 bombs!");
        }
      } else if (hitType == ANGRY_SNOWMAN) {
        showFloating("INSTANT KO!", p.x, p.y - 60, color(255, 0, 0));
        triggerGameOver("You whacked the Angry Red-Eyed Snowman!");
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
  float bx = width / 2 - 110;
  float by = 390;
  float bw = 220;
  float bh = 52;

  if (x >= bx && x <= bx + bw && y >= by && y <= by + bh) {
    if (gameState == STATE_MENU || gameState == STATE_GAME_OVER || gameState == STATE_VICTORY) {
      score = 0;
      startLevel(1);
    } else if (gameState == STATE_LEVEL_COMPLETE) {
      startLevel(level + 1);
    }
  }
}

// ==================== DRAWING ====================

void drawHUD() {
  noStroke();
  fill(30, 55, 90);
  rect(16, 14, width - 32, 68, 18);

  textAlign(LEFT, BASELINE);
  textSize(20);
  fill(255);
  text("LEVEL: " + level + "/3", 36, 44);
  text("SCORE: " + score, 200, 44);
  text("TIME: " + timeLeft + "s", 375, 44);

  if (level >= 2) {
    fill(bombsHit >= 2 ? color(255, 90, 90) : color(255, 200, 80));
    text("BOMBS: " + bombsHit + "/3", 515, 44);
  } else {
    fill(170, 215, 255);
    text("NO BOMBS", 515, 44);
  }

  textSize(13);
  fill(200, 220, 245);
  String hint = "";
  if (level == 1) hint = "Level 1: Whack the snowmen! Speed increases over time.";
  else if (level == 2) hint = "Level 2: Avoid BOMBS (3 hits = Game Over).";
  else hint = "Level 3: Avoid BOMBS (3 hits) & ANGRY RED-EYED SNOWMEN (1 hit = Game Over)!";
  text(hint, 36, 69);
}

void drawBoard() {
  for (int i = 0; i < TOTAL_HOLES; i++) {
    PVector p = holeCenters[i];

    // Snow mound base
    noStroke();
    fill(180, 205, 225);
    ellipse(p.x, p.y + 32, (HOLE_RADIUS + 10) * 2, 48);

    // Dark hole interior
    fill(35, 48, 65);
    ellipse(p.x, p.y + 28, HOLE_RADIUS * 2, 36);

    // Clip area so snowmen/bombs pop out of the hole cleanly
    clip(p.x - HOLE_RADIUS - 12, p.y - 120, (HOLE_RADIUS + 12) * 2, 150);

    if (popAnim[i] > 0.02) {
      float yOffset = (1.0 - popAnim[i]) * 95;
      if (holes[i] == SNOWMAN) {
        drawSnowman(p.x, p.y + yOffset, false);
      } else if (holes[i] == ANGRY_SNOWMAN) {
        drawSnowman(p.x, p.y + yOffset, true);
      } else if (holes[i] == BOMB) {
        drawBomb(p.x, p.y + yOffset);
      }
    }

    noClip();

    // Front rim of hole
    noFill();
    stroke(240, 248, 255);
    strokeWeight(6);
    arc(p.x, p.y + 28, HOLE_RADIUS * 2, 36, 0, PI);
  }
}

void drawSnowman(float cx, float cy, boolean angry) {
  // Lower body
  fill(255);
  stroke(170, 190, 210);
  strokeWeight(2);
  ellipse(cx, cy - 1, 68, 58);

  // Scarf
  noStroke();
  fill(angry ? color(180, 0, 0) : color(30, 130, 220));
  rect(cx - 24, cy - 32, 48, 12, 8);

  // Head
  fill(255);
  stroke(170, 190, 210);
  strokeWeight(2);
  ellipse(cx, cy - 48, 52, 48);

  // Carrot nose
  noStroke();
  fill(255, 130, 20);
  triangle(cx, cy - 52, cx + 22, cy - 47, cx, cy - 43);

  if (angry) {
    // Glowing red eyes
    fill(255, 20, 20);
    ellipse(cx - 9, cy - 55, 10, 10);
    ellipse(cx + 9, cy - 55, 10, 10);
    fill(255, 220, 180);
    ellipse(cx - 9, cy - 56, 3, 3);
    ellipse(cx + 9, cy - 56, 3, 3);

    // Angry eyebrows
    stroke(0);
    strokeWeight(3.5);
    line(cx - 18, cy - 66, cx - 3, cy - 58);
    line(cx + 18, cy - 66, cx + 3, cy - 58);
  } else {
    // Friendly coal eyes
    fill(0);
    ellipse(cx - 8, cy - 55, 7, 7);
    ellipse(cx + 8, cy - 55, 7, 7);
    // Smile
    ellipse(cx - 8, cy - 37, 4, 4);
    ellipse(cx, cy - 35, 4, 4);
    ellipse(cx + 8, cy - 37, 4, 4);
  }

  // Top hat
  noStroke();
  fill(angry ? color(60, 0, 0) : color(40, 40, 45));
  rect(cx - 24, cy - 76, 48, 8);
  rect(cx - 15, cy - 100, 30, 26);
  fill(angry ? color(255, 0, 0) : color(220, 50, 50));
  rect(cx - 15, cy - 82, 30, 6);
}

void drawBomb(float cx, float cy) {
  // Fuse
  noFill();
  stroke(210, 165, 110);
  strokeWeight(4);
  arc(cx + 10, cy - 65, 26, 26, -HALF_PI, 0);

  // Spark
  noStroke();
  fill(255, 180, 0);
  ellipse(cx + 22, cy - 78, 14, 14);
  fill(255, 255, 0);
  ellipse(cx + 22, cy - 78, 6, 6);

  // Bomb body
  fill(28, 30, 36);
  ellipse(cx, cy - 28, 64, 64);

  // Glossy highlight
  fill(110, 115, 130);
  ellipse(cx - 11, cy - 40, 16, 16);

  // TNT label
  fill(255, 0, 0);
  textAlign(CENTER, CENTER);
  textSize(16);
  text("TNT", cx, cy - 26);
}

void drawBouncyHammer(float x, float y, float angle) {
  pushMatrix();
  translate(x, y);
  rotate(angle);

  // Handle
  fill(195, 130, 60);
  stroke(130, 80, 30);
  strokeWeight(2);
  rect(-7, -5, 14, 68, 8);

  // Red bouncy head
  noStroke();
  fill(225, 35, 35);
  rect(-36, -38, 72, 42, 16);

  // Rubber bumper ends
  fill(255, 85, 85);
  rect(-42, -40, 14, 46, 10);
  rect(28, -40, 14, 46, 10);

  // Highlight shine
  fill(255, 175, 175, 190);
  rect(-22, -31, 44, 9, 6);

  popMatrix();
}

void drawOverlay() {
  noStroke();
  fill(15, 30, 50, 190);
  rect(0, 0, width, height);

  String title = "";
  String sub = "";
  String btnText = "";

  if (gameState == STATE_MENU) {
    title = "WHACK-A-SNOWMAN";
    sub = "3 Levels • Red Bouncy Hammer • Bombs • Angry Snowmen";
    btnText = "START LEVEL 1";
  } else if (gameState == STATE_LEVEL_COMPLETE) {
    title = "LEVEL " + level + " COMPLETE!";
    sub = "Score: " + score + "  —  Ready for Level " + (level + 1) + "?";
    btnText = "NEXT LEVEL";
  } else if (gameState == STATE_GAME_OVER) {
    title = "GAME OVER";
    sub = endReason + "  (Final Score: " + score + ")";
    btnText = "PLAY AGAIN";
  } else if (gameState == STATE_VICTORY) {
    title = "YOU BEAT ALL 3 LEVELS!";
    sub = "Final Score: " + score;
    btnText = "PLAY AGAIN";
  }

  textAlign(CENTER, CENTER);
  fill(255);
  textSize(40);
  text(title, width / 2, 260);

  textSize(18);
  fill(220, 235, 255);
  text(sub, width / 2, 320);

  // Button
  fill(225, 45, 45);
  rect(width / 2 - 110, 390, 220, 52, 16);
  fill(255);
  textSize(20);
  text(btnText, width / 2, 416);
}
