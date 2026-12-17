extends Node3D
const N := 10       # кварталов по стороне (меньше = быстрее)
const STEP := 40.0
# имя, размер кузова, длина кабины, скорость, цвет
const CARS := [
	["Седан",Vector3(2,0.7,4.4),2.2,28,Color.RED],
	["Спорткар",Vector3(2.1,0.5,4.3),1.5,45,Color.YELLOW],
	["Хэтчбек",Vector3(1.8,0.8,3.6),2.0,25,Color.DODGER_BLUE],
	["Джип",Vector3(2.2,1.0,4.2),2.4,26,Color.DARK_GREEN],
	["Пикап",Vector3(2.1,0.8,5.0),1.4,27,Color.SADDLE_BROWN],
	["Фургон",Vector3(2.2,1.6,5.0),1.2,22,Color.WHITE],
	["Грузовик",Vector3(2.6,2.2,7.0),1.6,18,Color.ORANGE],
	["Автобус",Vector3(2.7,2.4,9.0),7.5,17,Color.GOLD],
	["Такси",Vector3(2,0.7,4.4),2.2,30,Color(1,0.75,0)],
	["Полиция",Vector3(2,0.7,4.5),2.2,40,Color.NAVY_BLUE],
	["Купе GT",Vector3(2,0.55,4.4),1.8,48,Color.SILVER],
	["Суперкар V10",Vector3(2.2,0.45,4.5),1.3,55,Color.LIME_GREEN],
	["Суперкар V12",Vector3(2.3,0.45,4.8),1.4,58,Color.ORANGE_RED],
	["Родстер",Vector3(2,0.5,4.1),1.1,46,Color.DARK_RED],
	["Турбо-купе",Vector3(2,0.6,4.3),1.9,52,Color.GHOST_WHITE],
	["Гиперкар",Vector3(2.3,0.4,4.6),1.2,62,Color.PURPLE],
	["Спортседан",Vector3(2,0.65,4.8),2.4,44,Color.DIM_GRAY],
	["Люкс-седан",Vector3(2.1,0.75,5.3),2.8,38,Color.BLACK],
	["Маслкар",Vector3(2.2,0.7,4.9),1.8,43,Color.MIDNIGHT_BLUE],
	["Спорт-SUV",Vector3(2.2,0.95,4.6),2.4,40,Color.TEAL]]
var player: CharacterBody3D
var cam := Camera3D.new()
var car: Node3D = null
var cars := []
var npcs := []
var traffic := []
var speed := 0.0
var stick := Vector2.ZERO
var finger := -1
var origin := Vector2.ZERO
var yaw := 0.0
var label := Label.new()
var mats := {}
var touches := {}
var pads := {}
var map := Control.new()
var lights := []
var head := SpotLight3D.new()
var env: Environment
var sm: ProceduralSkyMaterial
var sun: DirectionalLight3D
var rain := CPUParticles3D.new()
var hour := 19.0
var played := 0.0
var tick := 0.0
var low := false
var gyro := false

func mat(c: Color) -> StandardMaterial3D:
	if not mats.has(c):
		mats[c]=StandardMaterial3D.new()
		mats[c].albedo_color=c
	return mats[c]

func box(parent: Node, size: Vector3, pos: Vector3, c: Color, solid := false) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size=size
	m.mesh=b
	m.material_override=mat(c)
	m.position=pos
	parent.add_child(m)
	if solid: m.create_trimesh_collision()
	return m

func _ready():
	env=Environment.new()
	var sky := Sky.new()
	sm=ProceduralSkyMaterial.new()
	sm.sky_top_color=Color(0.005,0.008,0.02)
	sm.sky_horizon_color=Color(0.05,0.05,0.09)
	sm.ground_horizon_color=Color(0.05,0.05,0.09)
	sm.ground_bottom_color=Color.BLACK
	sky.sky_material=sm
	env.background_mode=Environment.BG_SKY
	env.sky=sky
	env.tonemap_mode=Environment.TONE_MAPPER_FILMIC
	env.fog_enabled=true
	env.fog_light_color=Color(0.04,0.05,0.08)
	env.fog_density=0.004
	var we := WorldEnvironment.new()
	we.environment=env
	add_child(we)
	sun=DirectionalLight3D.new()
	sun.rotation_degrees=Vector3(-35,40,0)
	sun.light_color=Color(0.5,0.6,0.9)
	sun.light_energy=0.3
	sun.shadow_enabled=true
	sun.directional_shadow_max_distance=50
	add_child(sun)
	var half := N*STEP/2
	box(self,Vector3(N*STEP+12,1,N*STEP+12),Vector3(0,-0.5,0),Color(0.12,0.12,0.14),true)
	var water := MeshInstance3D.new()
	var p := PlaneMesh.new()
	p.size=Vector2(900,900)
	p.subdivide_width=90
	p.subdivide_depth=90
	water.mesh=p
	var wm := ShaderMaterial.new()
	wm.shader=load("res://water.gdshader")
	water.material_override=wm
	water.position.y=-1.2
	add_child(water)
	seed(7)
	for x in N:
		for z in N:
			var c := Vector3(-half+STEP*(x+0.5),0,-half+STEP*(z+0.5))
			box(self,Vector3(30,0.2,30),c+Vector3(0,0.1,0),Color(0.25,0.25,0.26))
			if x==5 and z==4:
				diner(c)
				continue
			if (x+z)%7==3:  # парк
				for i in 8:
					var t := c+Vector3(randf_range(-11,11),0,randf_range(-11,11))
					box(self,Vector3(0.6,3,0.6),t+Vector3(0,1.5,0),Color.SADDLE_BROWN,true)
					box(self,Vector3(3,3,3),t+Vector3(0,4,0),Color.FOREST_GREEN)
				continue
			var h := randf_range(8,38)
			var col: Color=[Color(0.7,0.5,0.4),Color(0.4,0.5,0.65),Color(0.8,0.75,0.65),Color(0.35,0.35,0.4)].pick_random()
			var b := box(self,Vector3(22,h,22),c+Vector3(0,h/2,0),col,true)
			b.visibility_range_end=220
			var bm := ShaderMaterial.new()
			bm.shader=load("res://building.gdshader")
			bm.set_shader_parameter("wall",col)
			b.material_override=bm
			box(b,Vector3(23,0.6,23),Vector3(0,h/2,0),col.darkened(0.3))
			box(b,Vector3(6,2,5),Vector3(4,h/2+1,-3),col.darkened(0.45))
	for i in N+1:  # разметка
		var a := -half+STEP*i
		box(self,Vector3(0.3,0.05,N*STEP),Vector3(a,0.03,0),Color.WHITE)
		box(self,Vector3(N*STEP,0.05,0.3),Vector3(0,0.04,a),Color.WHITE)
	get_viewport().msaa_3d=Viewport.MSAA_2X
	env.glow_enabled=true
	env.glow_bloom=0.1
	for x in N+1:  # фонари
		for z in N+1:
			var l := Vector3(-half+STEP*x+4.5,0,-half+STEP*z+4.5)
			shape(self,cyl(0.12,5),l+Vector3(0,2.5,0),Color(0.15,0.15,0.17))
			var lamp := shape(self,ball(0.35),l+Vector3(0,5.2,0),Color(1,0.85,0.5))
			lamp.material_override=mat(Color(1,0.86,0.5))
			lamp.material_override.emission_enabled=true
			lamp.material_override.emission=Color(1,0.7,0.3)
			lamp.material_override.emission_energy_multiplier=3
			lamp.visibility_range_end=130
	for i in 5:  # свет фонарей только рядом с игроком
		var o := OmniLight3D.new()
		o.omni_range=18
		o.light_energy=2.5
		o.light_color=Color(1,0.75,0.45)
		add_child(o)
		lights.append(o)
	head.spot_range=35
	head.spot_angle=35
	head.light_energy=6
	head.light_color=Color(1,0.95,0.8)
	add_child(head)
	Engine.max_fps=30
	rain.amount=250
	rain.lifetime=0.7
	rain.emission_shape=CPUParticles3D.EMISSION_SHAPE_BOX
	rain.emission_box_extents=Vector3(18,1,18)
	rain.direction=Vector3.DOWN
	rain.spread=2
	rain.initial_velocity_min=20
	rain.initial_velocity_max=24
	var drop := BoxMesh.new()
	drop.size=Vector3(0.02,0.5,0.02)
	drop.material=mat(Color(0.6,0.7,0.85))
	rain.mesh=drop
	rain.emitting=false
	add_child(rain)
	player=body(Vector3(0,1,5),Color.CRIMSON)
	add_child(cam)
	cam.far=300
	for i in CARS.size():  # припаркованные: все 10 видов у старта
		cars.append(make_car(i,Vector3(4.5,0,-18.0+i*11)))
	for i in 12:  # трафик
		var t := make_car(i%CARS.size(),Vector3(-half+STEP*(i%(N+1))-3,0,randf_range(-half,half)))
		traffic.append(t)
	for i in 40:
		var cx := -half+STEP*(randi()%N+0.5)
		var cz := -half+STEP*(randi()%N+0.5)
		var n := body(Vector3(cx-13,1,cz-13),Color.from_hsv(randf(),0.6,0.8),false)
		npcs.append({"n":n,"c":Vector3(cx,1,cz),"i":0,"s":randf_range(1.2,2.5)})
	ui()

func body(pos: Vector3, c: Color, physics := true) -> Node3D:
	var n: Node3D = CharacterBody3D.new() if physics else Node3D.new()
	shape(n,cap_mesh(0.32,1.0),Vector3(0,0.1,0),c)
	shape(n,ball(0.24),Vector3(0,0.8,0),Color(0.9,0.7,0.55))
	shape(n,ball(0.25),Vector3(0,0.9,0.05),Color(0.2,0.12,0.08))
	for x in [-0.17,0.17]:
		shape(n,cap_mesh(0.13,0.9),Vector3(x,-0.5,0),Color(0.1,0.12,0.25))
		shape(n,cap_mesh(0.1,0.8),Vector3(x*2.6,0.1,0),c.darkened(0.2))
	if physics:
		var cs := CollisionShape3D.new()
		var cap := CapsuleShape3D.new()
		cap.radius=0.4
		cap.height=1.9
		cs.shape=cap
		n.add_child(cs)
	n.position=pos
	add_child(n)
	return n

func make_car(i: int, pos: Vector3) -> CharacterBody3D:
	var d=CARS[i]
	var s: Vector3=d[1]
	var n := CharacterBody3D.new()
	var paint := mat(d[4])
	paint.metallic=0.5
	paint.roughness=0.25
	var glass := Color(0.12,0.2,0.3)
	mat(glass).roughness=0.05
	mat(glass).metallic=0.8
	var w: float=s.x/2
	var l: float=s.z/2
	taper(n,Vector2(w,l),Vector2(w*0.92,l*0.96),s.y,Vector3(0,0.45,0),d[4])
	var back: float=(l-d[2]/2)*0.45
	taper(n,Vector2(w*0.9,d[2]/2+0.4),Vector2(w*0.72,d[2]/2-0.1),0.7,Vector3(0,0.45+s.y,back),glass)
	box(n,Vector3(s.x*0.67,0.1,d[2]-0.3),Vector3(0,1.19+s.y,back),d[4])
	for x in [-w,w]:
		for z in [-l*0.64,l*0.64]:
			shape(n,cyl(0.46,0.35),Vector3(x,0.46,z),Color(0.03,0.03,0.03)).rotation.z=PI/2
			shape(n,cyl(0.24,0.38),Vector3(x,0.46,z),Color.SILVER).rotation.z=PI/2
	for x in [-w*0.65,w*0.65]:
		box(n,Vector3(0.4,0.18,0.08),Vector3(x,0.45+s.y*0.65,-l*0.98),Color.LIGHT_YELLOW)
		box(n,Vector3(0.4,0.18,0.08),Vector3(x,0.45+s.y*0.65,l*0.98),Color.RED)
	if d[0]=="Такси": box(n,Vector3(0.8,0.3,0.4),Vector3(0,1.35+s.y,0),Color.WHITE)
	if d[0]=="Полиция":
		box(n,Vector3(0.5,0.25,0.4),Vector3(-0.3,1.35+s.y,0),Color.RED)
		box(n,Vector3(0.5,0.25,0.4),Vector3(0.3,1.35+s.y,0),Color.BLUE)
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size=Vector3(s.x,s.y+0.6,s.z)
	cs.shape=sh
	cs.position.y=0.4+sh.size.y/2
	n.add_child(cs)
	n.position=pos
	n.set_meta("id",i)
	add_child(n)
	return n

func ui():
	var layer := CanvasLayer.new()
	add_child(layer)
	label.position=Vector2(20,20)
	label.add_theme_font_size_override("font_size",26)
	layer.add_child(label)
	var v := get_viewport().get_visible_rect().size
	for p in [["left","◀",40,v.y-200],["right","▶",220,v.y-200],["up","▲",v.x-200,v.y-340],["down","▼",v.x-200,v.y-170],["door","ДВЕРЬ",v.x-200,30],["gfx","ГРАФИКА",v.x/2-250,20],["rain","ДОЖДЬ",v.x/2-80,20],["gyro","ГИРО",v.x/2+90,20]]:
		var l := Label.new()
		l.text=p[1]
		l.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		l.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
		l.position=Vector2(p[2],p[3])
		l.size=Vector2(160,80 if p[3]==20 else 150)
		l.add_theme_font_size_override("font_size",30 if p[0].length()>2 and p[1].length()>1 else 64)
		var st := StyleBoxFlat.new()
		st.bg_color=Color(1,1,1,0.1)
		st.set_corner_radius_all(24)
		st.set_border_width_all(3)
		st.border_color=Color(1,1,1,0.5)
		l.add_theme_stylebox_override("normal",st)
		layer.add_child(l)
		pads[p[0]]=l
	label.position=Vector2(260,30)
	map.position=Vector2(130,130)
	map.draw.connect(draw_map)
	layer.add_child(map)

func held(n: String) -> float:
	if pads[n].visible:
		for p in touches.values():
			if pads[n].get_rect().has_point(p): return 1.0
	return 0.0

func draw_map():
	var t: Node3D=car if car else player
	map.draw_circle(Vector2.ZERO,105,Color(0.12,0.12,0.28,0.85))
	for i in N+1:
		var a := -N*STEP/2+STEP*i
		var x: float=a-t.position.x
		var z: float=a-t.position.z
		if abs(x)<100:
			map.draw_line(Vector2(x,-sqrt(1e4-x*x)),Vector2(x,sqrt(1e4-x*x)),Color(0.7,0.5,0.6),6)
		if abs(z)<100:
			map.draw_line(Vector2(-sqrt(1e4-z*z),z),Vector2(sqrt(1e4-z*z),z),Color(0.7,0.5,0.6),6)
	for c in cars+traffic:
		var d := Vector2(c.position.x-t.position.x,c.position.z-t.position.z)
		if c!=car and d.length()<100: map.draw_circle(d,4,Color.RED)
	var r: float=-t.rotation.y
	map.draw_colored_polygon(PackedVector2Array([Vector2(0,-13).rotated(r),Vector2(9,10).rotated(r),Vector2(-9,10).rotated(r)]),Color.WHITE)
	map.draw_arc(Vector2.ZERO,105,0,TAU,48,Color(0.3,0.6,1),4)

func toggle_car():
	if car:
		player.position=car.position+car.basis.x*3+Vector3.UP
		player.show()
		car=null
		return
	for c in cars+traffic:
		if c.position.distance_to(player.position)<6:
			car=c
			traffic.erase(c)
			if not cars.has(c): cars.append(c)
			speed=0
			player.hide()
			player.position.y=-50
			return

func _unhandled_input(e):
	var w := get_viewport().get_visible_rect().size.x
	if e is InputEventScreenTouch:
		if e.pressed:
			for n in pads:
				if pads[n].visible and pads[n].get_rect().has_point(e.position):
					touches[e.index]=e.position
					if n=="door": toggle_car()
					if n=="gyro": gyro=not gyro
					if n=="rain": set_rain(not rain.emitting)
					if n=="gfx": set_low(not low)
					return
		elif touches.erase(e.index): return
		if e.pressed and e.position.x<w/2:
			finger=e.index
			origin=e.position
		elif not e.pressed and e.index==finger:
			finger=-1
			stick=Vector2.ZERO
	elif e is InputEventScreenDrag:
		if touches.has(e.index):
			touches[e.index]=e.position
			return
		if e.index==finger: stick=((e.position-origin)/100).limit_length(1)
		else: yaw-=e.relative.x*0.006

func _physics_process(dt):
	var target: Node3D=player
	for n in ["left","right","up","down"]:
		pads[n].visible=car!=null
	if car:
		var d=CARS[car.get_meta("id")]
		var gas := held("up")-held("down")
		var turn := clamp(held("right")-held("left")+(Input.get_gravity().x/4 if gyro else 0.0),-1,1)
		speed=move_toward(speed,gas*d[3],14*dt)
		car.rotation.y-=turn*1.8*dt*clamp(speed/10,-1,1)
		var cell2 := ((car.position+Vector3.ONE*N*STEP/2-Vector3.ONE*STEP/2)/STEP).round()
		var park := int(cell2.x+cell2.z)%7==3 and Vector2(fposmod(car.position.x,STEP)-20,fposmod(car.position.z,STEP)-20).length()<15
		var grip := 2.0 if park else (3.5 if rain.emitting else 8.0)
		car.velocity=car.velocity.lerp(-car.basis.z*speed,min(grip*dt,1.0))
		car.rotation.z=lerp(car.rotation.z,turn*speed*0.002,6*dt)
		car.move_and_slide()
		if car.get_slide_collision_count()>0: speed*=0.92
		yaw=lerp_angle(yaw,car.rotation.y,3*dt)
		target=car
		label.text="%s  %d км/ч" % [d[0],abs(speed)*3.6]
	else:
		var dir := Vector3(stick.x,0,stick.y).rotated(Vector3.UP,yaw)
		player.velocity=Vector3(dir.x*7,player.velocity.y-20*dt,dir.z*7)
		player.move_and_slide()
		if dir.length()>0.1: player.rotation.y=atan2(-dir.x,-dir.z)
		label.text="FPS %d" % Engine.get_frames_per_second()
	if abs(target.position.x)>N*STEP/2+6 or abs(target.position.z)>N*STEP/2+6:
		target.position=Vector3(0,1,5)  # упал в воду
		speed=0
	head.visible=car!=null
	if car:
		head.global_transform=car.global_transform.translated_local(Vector3(0,1.2,-d_len()))
		head.rotate_object_local(Vector3.RIGHT,-0.12)
	var cell := ((target.position+Vector3.ONE*N*STEP/2)/STEP).round()
	var off := [Vector2(0,0),Vector2(1,0),Vector2(-1,0),Vector2(0,1),Vector2(0,-1)]
	for i in 5:
		lights[i].position=Vector3((cell.x+off[i].x)*STEP-N*STEP/2+4.5,5,(cell.z+off[i].y)*STEP-N*STEP/2+4.5)
	map.queue_redraw()
	rain.position=target.position+Vector3(0,12,0)
	hour=fmod(hour+dt/20,24)  # сутки за 8 минут
	var day: float=clamp(sin((hour-6)/24*TAU)*1.5,0,1)
	sun.light_energy=lerp(0.3,1.1,day)
	sun.light_color=Color(0.5,0.6,0.9).lerp(Color(1,0.93,0.82),day)
	sm.sky_top_color=Color(0.005,0.008,0.02).lerp(Color(0.2,0.4,0.75),day)
	sm.sky_horizon_color=Color(0.05,0.05,0.09).lerp(Color(0.65,0.72,0.82),day)
	env.fog_light_color=sm.sky_horizon_color
	for o in lights: o.visible=day<0.5
	played+=dt
	tick+=dt
	if played>1200: label.text="Телефон может греться, сделай перерыв"
	if tick>2:  # динамическое разрешение
		tick=0
		var vp := get_viewport()
		var fps := Engine.get_frames_per_second()
		if fps<26: vp.scaling_3d_scale=max(0.6,vp.scaling_3d_scale-0.05)
		elif fps>=29: vp.scaling_3d_scale=min(0.6 if low else 0.8,vp.scaling_3d_scale+0.05)
	var want := target.position+Vector3(0,4,9).rotated(Vector3.UP,yaw)
	cam.position=cam.position.lerp(want,8*dt)
	cam.look_at(target.position+Vector3.UP*1.5)
	for t in traffic:
		var gap: Vector3=t.position-target.position
		if abs(gap.x)<2.5 and gap.z>0 and gap.z<13: continue
		t.position.z-=9*dt
		if t.position.z< -N*STEP/2: t.position.z=N*STEP/2
	for p in npcs:  # гуляют вокруг квартала по тротуару
		var goal: Vector3=p.c+[Vector3(13,0,-13),Vector3(13,0,13),Vector3(-13,0,13),Vector3(-13,0,-13)][p.i]
		var n: Node3D=p.n
		if car and abs(speed)>4 and n.position.distance_to(car.position)<8:
			var away: Vector3=n.position-car.position
			away.y=0
			n.position+=away.normalized()*7*dt
		elif n.position.distance_to(goal)<0.2: p.i=(p.i+1)%4
		else: n.look_at(goal)
		n.position=n.position.move_toward(goal,p.s*dt)

func shape(parent: Node, mesh: Mesh, pos: Vector3, c: Color) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh=mesh
	m.material_override=mat(c)
	m.position=pos
	parent.add_child(m)
	return m

func cyl(r: float, h: float) -> CylinderMesh:
	var m := CylinderMesh.new()
	m.top_radius=r
	m.bottom_radius=r
	m.height=h
	m.radial_segments=12
	m.rings=0
	return m

func ball(r: float) -> SphereMesh:
	var m := SphereMesh.new()
	m.radius=r
	m.height=r*2
	m.radial_segments=10
	m.rings=5
	return m

func cap_mesh(r: float, h: float) -> CapsuleMesh:
	var m := CapsuleMesh.new()
	m.radius=r
	m.height=h
	m.radial_segments=8
	m.rings=3
	return m

# кузов со скошенными гранями: половины ширины и длины снизу и сверху
func taper(parent: Node, a: Vector2, b: Vector2, h: float, pos: Vector3, c: Color):
	var v := [Vector3(-a.x,0,-a.y),Vector3(a.x,0,-a.y),Vector3(a.x,0,a.y),Vector3(-a.x,0,a.y),
		Vector3(-b.x,h,-b.y),Vector3(b.x,h,-b.y),Vector3(b.x,h,b.y),Vector3(-b.x,h,b.y)]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	for q in [[4,5,6,7],[7,6,2,3],[6,5,1,2],[5,4,0,1],[4,7,3,0]]:
		for i in [0,1,2,0,2,3]:
			st.add_vertex(v[q[i]])
	st.generate_normals()
	shape(parent,st.commit(),pos,c)

func d_len() -> float:
	return CARS[car.get_meta("id")][1].z/2

func neon(pos: Vector3, size: Vector3, c: Color):
	var m := box(self,size,pos,c)
	var n := StandardMaterial3D.new()
	n.albedo_color=c
	n.emission_enabled=true
	n.emission=c
	n.emission_energy_multiplier=2.5
	m.material_override=n

func diner(c: Vector3):  # придорожное кафе с неоном
	box(self,Vector3(12,5,24),c+Vector3(5,2.5,0),Color(0.45,0.25,0.35),true)
	box(self,Vector3(20,0.6,28),c+Vector3(0,5.3,0),Color(0.2,0.22,0.24))
	for y in [5.15,5.55]:
		neon(c+Vector3(-10.1,y,0),Vector3(0.15,0.15,28),Color.CYAN)
		neon(c+Vector3(0,y,14.1),Vector3(20,0.15,0.15),Color.CYAN)
	for z in range(-12,13,6):
		box(self,Vector3(0.3,5,0.3),c+Vector3(-9,2.5,z),Color(0.2,0.5,0.55),true)
		neon(c+Vector3(-1.1,2.2,z),Vector3(0.1,2.2,4),Color(1,0.85,0.6))
	neon(c+Vector3(-10.2,6.6,0),Vector3(0.2,1.2,8),Color.DEEP_PINK)
	var o := OmniLight3D.new()
	o.position=c+Vector3(-6,4,0)
	o.omni_range=20
	o.light_energy=2
	o.light_color=Color(1,0.85,0.7)
	add_child(o)

func set_low(v: bool):
	low=v
	sun.shadow_enabled=not v
	env.glow_enabled=not v
	get_viewport().msaa_3d=Viewport.MSAA_DISABLED if v else Viewport.MSAA_2X
	get_viewport().scaling_3d_scale=0.6 if v else 0.8

func set_rain(v: bool):
	rain.emitting=v
	var road := mat(Color(0.12,0.12,0.14))
	road.roughness=0.15 if v else 1.0
	road.metallic=0.4 if v else 0.0
