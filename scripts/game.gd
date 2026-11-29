extends Node2D

const VIEW := Vector2(1280, 720)
const FIELD := Rect2(115, 105, 1050, 510)
const BALL_R := 29.0
const POCKET_R := 47.0
const FRICTION := 185.0
const MAX_SPEED := 1250.0
const TEAM_COLORS := [Color("#ffb547"), Color("#60d9c1")]
const TEAM_DARK := [Color("#8d3f25"), Color("#126c73")]
const ANIMALS := ["MONKEY", "HIPPO", "ZEBRA", "RHINO"]
const FACES := ["M", "H", "Z", "R"]

var balls: Array[Dictionary] = []
var pockets := [Vector2(115,105), Vector2(640,105), Vector2(1165,105), Vector2(115,615), Vector2(640,615), Vector2(1165,615)]
var state := "menu"
var mode := 1 # 1 = AI, 2 = local
var turn := 0
var selected := -1
var drag_pos := Vector2.ZERO
var shot_in_progress := false
var ai_wait := 0.0
var winner := -1
var team_animal := [0, 1]
var particles: Array[Dictionary] = []
var message := ""
var message_time := 0.0
var rng := RandomNumberGenerator.new()

func _ready() -> void:
    rng.randomize()
    get_viewport().size_changed.connect(queue_redraw)
    queue_redraw()

func _process(delta: float) -> void:
    if state == "game":
        _simulate(delta)
        if mode == 1 and turn == 1 and not shot_in_progress and winner < 0:
            ai_wait -= delta
            if ai_wait <= 0.0:
                _ai_shot()
    for p in particles:
        p.pos += p.vel * delta
        p.vel.y += 520.0 * delta
        p.life -= delta
    particles = particles.filter(func(p): return p.life > 0.0)
    message_time = maxf(0.0, message_time - delta)
    queue_redraw()

func _draw() -> void:
    var scale := minf(get_viewport_rect().size.x / VIEW.x, get_viewport_rect().size.y / VIEW.y)
    var offset := (get_viewport_rect().size - VIEW * scale) * 0.5
    draw_set_transform(offset, 0.0, Vector2(scale, scale))
    _draw_background()
    if state == "menu": _draw_menu()
    elif state == "select": _draw_select()
    else: _draw_game()
    draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

func _draw_background() -> void:
    draw_rect(Rect2(Vector2.ZERO, VIEW), Color("#061c26"))
    for i in range(14):
        var x := float((i * 113 + 47) % 1280)
        var y := float((i * 71 + 38) % 720)
        draw_circle(Vector2(x,y), 4.0 + (i%3)*2, Color(0.2,0.75,0.68,0.12))

func _title(text: String, y: float, size := 64) -> void:
    draw_string(ThemeDB.fallback_font, Vector2(0,y), text, HORIZONTAL_ALIGNMENT_CENTER, 1280, size, Color("#ecfff9"))

func _button(rect: Rect2, text: String, accent := Color("#39c8aa")) -> void:
    draw_style_box(_box(accent, 18, 3), rect)
    draw_string(ThemeDB.fallback_font, Vector2(rect.position.x, rect.position.y + rect.size.y*0.65), text, HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, 28, Color("#f7fffb"))

func _box(color: Color, radius: int, border := 0) -> StyleBoxFlat:
    var b := StyleBoxFlat.new()
    b.bg_color = color
    b.corner_radius_top_left = radius; b.corner_radius_top_right = radius
    b.corner_radius_bottom_left = radius; b.corner_radius_bottom_right = radius
    if border > 0:
        b.border_width_left = border; b.border_width_right = border
        b.border_width_top = border; b.border_width_bottom = border
        b.border_color = color.lightened(0.25)
    return b

func _draw_menu() -> void:
    _title("ZOOPALOOLA", 190, 76)
    draw_string(ThemeDB.fallback_font, Vector2(640,236), "KING OF THE HILL", HORIZONTAL_ALIGNMENT_CENTER, 0, 22, Color("#76dcca"))
    _draw_mascot(Vector2(640,338), 78, 0, Color("#ffb547"))
    _button(Rect2(390,455,500,70), "GEGEN COMPUTER")
    _button(Rect2(390,545,500,70), "2 SPIELER LOKAL", Color("#176d78"))
    draw_string(ThemeDB.fallback_font, Vector2(640,676), "Ziehe ein eigenes Tier zurück und lasse los.", HORIZONTAL_ALIGNMENT_CENTER, 0, 18, Color("#8db8b8"))

func _draw_select() -> void:
    _title("WÄHLE DEIN TIER", 128, 48)
    for i in range(4):
        var rect := Rect2(110 + i*275, 215, 235, 270)
        var active: bool = team_animal[0] == i
        draw_style_box(_box(Color("#174652") if not active else Color("#a74c2b"), 24, 4), rect)
        _draw_mascot(Vector2(rect.get_center().x, rect.position.y+105), 62, i, TEAM_COLORS[0])
        draw_string(ThemeDB.fallback_font, Vector2(rect.position.x, rect.position.y+220), ANIMALS[i], HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, 23, Color.WHITE)
    _button(Rect2(430,555,420,72), "SPIEL STARTEN", Color("#c76a31"))
    draw_string(ThemeDB.fallback_font, Vector2(640,680), "Die Tierwahl ist kosmetisch – alle Teams spielen gleich.", HORIZONTAL_ALIGNMENT_CENTER, 0, 18, Color("#8db8b8"))

func _draw_game() -> void:
    # cliff shadow, rock and felt
    var shadow := FIELD.grow(24)
    shadow.position += Vector2(0,18)
    draw_style_box(_box(Color("#031116"), 58), shadow)
    draw_style_box(_box(Color("#855a38"), 54, 6), FIELD.grow(16))
    draw_style_box(_box(Color("#237d69"), 42, 5), FIELD)
    # subtle arena rings
    draw_arc(FIELD.get_center(), 178, 0, TAU, 80, Color(0.85,1,0.85,0.08), 3)
    draw_arc(FIELD.get_center(), 250, 0, TAU, 80, Color(0.85,1,0.85,0.05), 2)
    for p in pockets:
        draw_circle(p + Vector2(0,11), POCKET_R+7, Color("#2b1820"))
        draw_circle(p, POCKET_R, Color("#02080c"))
        draw_arc(p, POCKET_R+4, PI, TAU, 24, Color("#ef9a44"), 5)
    for b in balls:
        if b.alive: _draw_ball(b)
    if selected >= 0 and not shot_in_progress:
        var b = balls[selected]
        var pull: Vector2 = (b.pos - drag_pos).limit_length(190)
        draw_dashed_line(b.pos, b.pos + pull*2.2, Color(1,1,1,0.7), 3, 12)
        draw_line(b.pos, drag_pos, Color("#ffd978"), 6)
        draw_circle(drag_pos, 12, Color("#ffd978"))
    for p in particles:
        draw_circle(p.pos, 7.0*p.life, p.color)
    _draw_hud()
    if winner >= 0: _draw_winner()

func _draw_ball(b: Dictionary) -> void:
    var pos: Vector2 = b.pos
    var c: Color = TEAM_COLORS[b.team]
    draw_circle(pos + Vector2(4,7), BALL_R+2, Color(0,0,0,0.28))
    draw_circle(pos, BALL_R, c)
    draw_arc(pos, BALL_R, 0, TAU, 30, TEAM_DARK[b.team], 4)
    draw_circle(pos + Vector2(-8,-9), 5, Color("#102a31"))
    draw_circle(pos + Vector2(8,-9), 5, Color("#102a31"))
    draw_arc(pos + Vector2(0,1), 10, 0.15, PI-0.15, 12, Color("#102a31"), 3)
    draw_string(ThemeDB.fallback_font, pos + Vector2(-12,22), FACES[team_animal[b.team]], HORIZONTAL_ALIGNMENT_CENTER, 24, 12, TEAM_DARK[b.team])
    if selected == b.id:
        draw_arc(pos, BALL_R+8, 0, TAU, 40, Color("#fff6b7"), 4)

func _draw_mascot(pos: Vector2, r: float, animal: int, color: Color) -> void:
    if animal == 0:
        draw_circle(pos + Vector2(-r*.72,-r*.18), r*.42, color.darkened(.18)); draw_circle(pos + Vector2(r*.72,-r*.18), r*.42, color.darkened(.18))
    elif animal == 1:
        draw_circle(pos + Vector2(-r*.62,-r*.4), r*.28, color); draw_circle(pos + Vector2(r*.62,-r*.4), r*.28, color)
    elif animal == 2:
        for x in [-.6,-.3,0,.3,.6]: draw_line(pos+Vector2(r*x,-r*.8), pos+Vector2(r*(x-.2),r*.75), Color("#17333b"), r*.13)
    else:
        var horn := PackedVector2Array([pos+Vector2(r*.2,-r*.7),pos+Vector2(r*.72,-r*1.15),pos+Vector2(r*.55,-r*.35)])
        draw_colored_polygon(horn, Color("#fff0bd"))
    draw_circle(pos, r, color)
    draw_circle(pos+Vector2(-r*.32,-r*.18), r*.12, Color("#102a31")); draw_circle(pos+Vector2(r*.32,-r*.18), r*.12, Color("#102a31"))
    draw_circle(pos+Vector2(-r*.36,-r*.23), r*.035, Color.WHITE); draw_circle(pos+Vector2(r*.28,-r*.23), r*.035, Color.WHITE)
    draw_arc(pos+Vector2(0,r*.12), r*.34, .1, PI-.1, 18, Color("#102a31"), maxf(3,r*.09))

func _draw_hud() -> void:
    var alive := [_alive_count(0), _alive_count(1)]
    draw_string(ThemeDB.fallback_font, Vector2(120,68), "DU  %d" % alive[0], HORIZONTAL_ALIGNMENT_LEFT, 220, 28, TEAM_COLORS[0])
    var rival := "COMPUTER" if mode == 1 else "SPIELER 2"
    draw_string(ThemeDB.fallback_font, Vector2(940,68), "%s  %d" % [rival, alive[1]], HORIZONTAL_ALIGNMENT_RIGHT, 220, 28, TEAM_COLORS[1])
    var who := "DEIN ZUG" if turn == 0 else ("COMPUTER DENKT …" if mode == 1 else "SPIELER 2 IST DRAN")
    draw_string(ThemeDB.fallback_font, Vector2(440,65), who, HORIZONTAL_ALIGNMENT_CENTER, 400, 24, Color("#ecfff9"))
    if message_time > 0:
        draw_string(ThemeDB.fallback_font, Vector2(440,690), message, HORIZONTAL_ALIGNMENT_CENTER, 400, 21, Color("#ffd978"))
    draw_string(ThemeDB.fallback_font, Vector2(1148,695), "↻ NEU", HORIZONTAL_ALIGNMENT_RIGHT, 0, 17, Color("#8db8b8"))

func _draw_winner() -> void:
    draw_rect(Rect2(Vector2.ZERO, VIEW), Color(0.01,0.04,0.05,0.76))
    draw_style_box(_box(Color("#123e48"), 32, 4), Rect2(340,205,600,310))
    _draw_mascot(Vector2(640,310), 64, team_animal[winner], TEAM_COLORS[winner])
    var text := "DU GEWINNST!" if winner == 0 else ("COMPUTER GEWINNT" if mode == 1 else "SPIELER 2 GEWINNT")
    draw_string(ThemeDB.fallback_font, Vector2(390,420), text, HORIZONTAL_ALIGNMENT_CENTER, 500, 38, Color.WHITE)
    _button(Rect2(470,445,340,55), "NOCH EINMAL")

func _unhandled_input(event: InputEvent) -> void:
    var p := _to_game(event.position) if event is InputEventMouse else Vector2.ZERO
    if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
        if event.pressed: _press(p)
        else: _release(p)
    elif event is InputEventMouseMotion and selected >= 0:
        drag_pos = p
    elif event is InputEventScreenTouch:
        if event.pressed: _press(_to_game(event.position))
        else: _release(_to_game(event.position))
    elif event is InputEventScreenDrag and selected >= 0:
        drag_pos = _to_game(event.position)
    elif event.is_action_pressed("restart") and state == "game":
        _start_game()

func _to_game(p: Vector2) -> Vector2:
    var scale := minf(get_viewport_rect().size.x / VIEW.x, get_viewport_rect().size.y / VIEW.y)
    var offset := (get_viewport_rect().size - VIEW*scale)*.5
    return (p-offset)/scale

func _press(p: Vector2) -> void:
    if state == "menu":
        if Rect2(390,455,500,70).has_point(p): mode=1; state="select"
        elif Rect2(390,545,500,70).has_point(p): mode=2; state="select"
    elif state == "select":
        for i in range(4):
            if Rect2(110+i*275,215,235,270).has_point(p): team_animal[0]=i; team_animal[1]=(i+1)%4
        if Rect2(430,555,420,72).has_point(p): _start_game()
    elif winner >= 0:
        if Rect2(470,445,340,55).has_point(p): _start_game()
    elif p.x > 1050 and p.y > 655:
        _start_game()
    elif not shot_in_progress and (mode == 2 or turn == 0):
        var best := -1; var dist := BALL_R*1.5
        for i in range(balls.size()):
            if balls[i].alive and balls[i].team == turn:
                var d: float = balls[i].pos.distance_to(p)
                if d < dist: dist=d; best=i
        selected=best; drag_pos=p

func _release(p: Vector2) -> void:
    if selected < 0: return
    drag_pos=p
    var pull: Vector2 = balls[selected].pos-drag_pos
    if pull.length() > 12:
        balls[selected].vel = pull.limit_length(190)*6.3
        shot_in_progress=true
    selected=-1

func _start_game() -> void:
    state="game"; winner=-1; turn=0; selected=-1; shot_in_progress=false; particles.clear()
    balls.clear()
    var spots0 := [Vector2(340,270),Vector2(340,360),Vector2(340,450),Vector2(430,315),Vector2(430,405),Vector2(520,360)]
    var spots1 := [Vector2(940,270),Vector2(940,360),Vector2(940,450),Vector2(850,315),Vector2(850,405),Vector2(760,360)]
    for team in range(2):
        var spots = spots0 if team == 0 else spots1
        for i in range(6): balls.append({"id":balls.size(),"team":team,"pos":spots[i],"vel":Vector2.ZERO,"alive":true})
    _say("Wähle ein Tier und ziehe zum Zielen.")

func _simulate(delta: float) -> void:
    delta = minf(delta, 0.1)
    var substeps := maxi(1, ceili(delta/0.008))
    var dt := delta/substeps
    for step in range(substeps):
        for b in balls:
            if not b.alive: continue
            b.pos += b.vel*dt
            b.vel = b.vel.move_toward(Vector2.ZERO, FRICTION*dt)
            _walls_and_pockets(b)
        _collisions()
    if shot_in_progress and _all_stopped():
        shot_in_progress=false
        _check_win()
        if winner < 0:
            turn=1-turn
            ai_wait=.75

func _walls_and_pockets(b: Dictionary) -> void:
    for p in pockets:
        if b.pos.distance_to(p) < POCKET_R-4:
            _sink(b); return
    var left:=FIELD.position.x+BALL_R; var right:=FIELD.end.x-BALL_R
    var top:=FIELD.position.y+BALL_R; var bottom:=FIELD.end.y-BALL_R
    if b.pos.x<left: b.pos.x=left; b.vel.x=absf(b.vel.x)*.84
    if b.pos.x>right: b.pos.x=right; b.vel.x=-absf(b.vel.x)*.84
    if b.pos.y<top: b.pos.y=top; b.vel.y=absf(b.vel.y)*.84
    if b.pos.y>bottom: b.pos.y=bottom; b.vel.y=-absf(b.vel.y)*.84

func _collisions() -> void:
    for i in range(balls.size()):
        if not balls[i].alive: continue
        for j in range(i+1,balls.size()):
            if not balls[j].alive: continue
            var d: Vector2=balls[j].pos-balls[i].pos; var dist:=d.length()
            if dist>0 and dist<BALL_R*2:
                var n:=d/dist; var overlap:=BALL_R*2-dist
                balls[i].pos-=n*overlap*.5; balls[j].pos+=n*overlap*.5
                var rel: float=(balls[j].vel-balls[i].vel).dot(n)
                if rel<0:
                    var impulse:=n*rel*.94
                    balls[i].vel+=impulse; balls[j].vel-=impulse

func _sink(b: Dictionary) -> void:
    b.alive=false; b.vel=Vector2.ZERO
    for i in range(16):
        particles.append({"pos":b.pos,"vel":Vector2(rng.randf_range(-180,180),rng.randf_range(-260,-60)),"life":rng.randf_range(.45,.9),"color":TEAM_COLORS[b.team]})
    _say("Eigentor!" if b.team == turn else "Treffer!")

func _all_stopped() -> bool:
    for b in balls:
        if b.alive and b.vel.length()>3: return false
    return true

func _alive_count(team: int) -> int:
    var n:=0
    for b in balls:
        if b.alive and b.team==team: n+=1
    return n

func _check_win() -> void:
    if _alive_count(0)==0: winner=1
    elif _alive_count(1)==0: winner=0

func _ai_shot() -> void:
    var mine:=balls.filter(func(b): return b.alive and b.team==1)
    var theirs:=balls.filter(func(b): return b.alive and b.team==0)
    if mine.is_empty() or theirs.is_empty(): return
    var best_ball=mine[0]; var target=theirs[0]; var best:=INF
    for m in mine:
        for t in theirs:
            var score: float=m.pos.distance_to(t.pos)+rng.randf_range(0,100)
            if score<best: best=score; best_ball=m; target=t
    var aim: Vector2=(target.pos-best_ball.pos).normalized()
    # Slight imperfection keeps the AI beatable.
    aim=aim.rotated(rng.randf_range(-.10,.10))
    balls[best_ball.id].vel=aim*rng.randf_range(720,980)
    shot_in_progress=true

func _say(text: String) -> void:
    message=text; message_time=2.2

