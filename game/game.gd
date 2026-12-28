extends Node3D
var hero = Node3D.new()
var cam = Camera3D.new()
var puggsie = preload("res://puggsie.glb").instantiate()
var anim
var combo = 0
var last_move = -10.0
var contact = 0.0
var buffered = false
var stun = 0.0
const MOVES = [
	["box_01", 0.19, 0.65, 1.33, 0.55],
	["box_03", 0.28, 0.70, 1.52, 0.62],
	["front_kick_02", 0.53, 0.95, 1.39, 0.66]
]
var points = [Vector3(0,0,-106),Vector3(0,0,106),Vector3(106,0,0),Vector3(-91,0,0)]
var names = ["Raikon Peak","Kuma Forest","Goro Valley","Sky Sanctuary"]
var beams = []
var foes = []
var blocks = []
var batches = {}
var cube = BoxMesh.new()
var sphere = SphereMesh.new()
var cone = CylinderMesh.new()
var hud = Control.new()
var hp = 5
var count = 0
var yaw = 0.0
var pitch = 0.085
var stick = Vector2.ZERO
var finger = -1
var touches={}
var runner=-1
var zoom=5.5
var distance_goal=5.5
func _notification(what):
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT or what==NOTIFICATION_APPLICATION_PAUSED:
		touches.clear()
		runner=-1
		finger=-1
		stick=Vector2.ZERO

var air = 0.0
var vy = 0.0
var clock = 0.0
var attack = 0.0
var hurt = 0.0
var message = "Zone 4  •  Sky Sanctuary"
var timer = 6.0
func height(x, z):
	if x>400:return 2.7 if island(Vector2(x-600,z)) else -14.
	var h=2.7 + 1.5 * sin(x * 0.087 + z * 0.032) + 1.25 * cos(z * 0.104) + 0.6 * sin(0.18 * x + 0.15 * z) - maxf(0, sqrt(x * x + z * z) - 149) * 0.49
	var a=absf(x)
	var b=absf(z)
	var near=minf(maxf(a,absf(b-106)),maxf(absf(x-106),b))
	var road=minf(a,b)
	if maxf(a,b)<139:h=lerpf(2.7,h,smoothstep(3.,12.,road))
	var rim=1.-smoothstep(144.,159.,maxf(a,b))
	var mountain=smoothstep(3.,48.,-z)*(1.-smoothstep(36.,80.,a))

	var peaks=12.+15.*absf(sin(x*.129+z*.035))+9.*cos(z*.176-x*.052)
	var flanks=smoothstep(16.,36.,a)*smoothstep(2.,53.,-z)*(1.-smoothstep(62.,95.,a))
	var valley=smoothstep(14.,55.,x)*(1.-smoothstep(59.,80.,b))
	var walls=smoothstep(12.,32.,b)*(1.-smoothstep(47.,65.,b))
	var crossing=absf(z-(13.+4.*sin(x*.108)+31.*smoothstep(51.,82.,x)))
	var stream=(1.-smoothstep(1.8,4.8,crossing))*smoothstep(16.,34.,x)
	var out=h+rim*(mountain*30.+flanks*peaks+valley*(walls*peaks-.95))
	out=lerpf(out,-1.,stream)
	var shelf=32.7 if z< -55 and a<46 else (1.75 if x>55 else 2.7)
	return lerpf(shelf,out,smoothstep(35.,44.,near))
func clear_zone(p,margin):
	return p.y>35. or Vector2(p.x,p.z).length()<10 or minf(absf(p.x),absf(p.z))<margin or minf(maxf(absf(p.x),absf(absf(p.z)-106)),maxf(absf(p.x-106),absf(p.z)))<33+margin
func ground(x, z):
	return Vector3(x, height(x, z), z)
func mat(c):
	var m = StandardMaterial3D.new()
	m.albedo_color = Color(c)
	m.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
	m.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	return m
func obj(parent, geo, c, p, s):
	var n = MeshInstance3D.new()
	n.mesh = geo
	n.material_override = mat(c)
	parent.add_child(n)
	n.position = p
	n.scale = s
	return n
func put(geo, c, p, s):
	if not batches.has(geo): batches[geo] = []
	batches[geo].append([Transform3D(Basis.from_scale(s), p), Color(c)])
func gate_piece(c,p,s):
	batches[cube].append([Transform3D(Basis.from_scale(s),p),Color(c).srgb_to_linear()])
func gate(p, s):
	if not batches.has(cube):batches[cube]=[]
	for k in [-1, 1]:
		var b = p + Vector3(k * 2.5 * s, 0, 0)
		blocks.append(b)
		gate_piece("9d101b", b + Vector3.UP * 2.5 * s, Vector3(0.44, 6, 0.5) * s)
		gate_piece("372047", b + Vector3.UP * 0.4 * s, Vector3(0.59, 1.8, 0.64) * s)
		gate_piece("ffbb45", b + Vector3.UP * 4.7 * s, Vector3(0.5, 0.2, 0.57) * s)
	gate_piece("ae111b", p + Vector3.UP * 4.3 * s, Vector3(7, 0.28, 0.42) * s)
	gate_piece("8d1021", p + Vector3.UP * 5.3 * s, Vector3(8, 0.42, 0.72) * s)
	gate_piece("401d56", p + Vector3.UP * 5.65 * s, Vector3(8.5, 0.34, 1) * s)
	gate_piece("faba49", p + Vector3.UP * 4.86 * s, Vector3(0.51, 0.77, 0.52) * s)
var trunks = {}
var wood = CylinderMesh.new()
var limb = CylinderMesh.new()
var canopy = SphereMesh.new()
var trees = []
func branch(from_pos, to_pos, radius, color):
	var d = to_pos-from_pos
	var side = d.normalized().cross(Vector3.FORWARD)
	if side.length_squared()<0.0001: side = Vector3.RIGHT
	side = side.normalized()
	var basis = Basis(side*radius,d,side.cross(d.normalized())*radius)
	batches[limb].append([Transform3D(basis,(from_pos+to_pos)*0.5),Color(color)])

func giant(p,h,r):
	blocks.append(p)
	trunks[p] = r+0.42
	trees.append([p,h,r])
	var bark = ["614030","52332d","694132","493334"].pick_random()
	var leaves = ["175548","2b7745","579939","93bf45"]
	if p.x < -30: leaves = ["863125","c3491d","f18420","ffc143"]
	elif p.x > 34: leaves = ["144948","19675d","379061","74ba51"]
	var ratio = h/24.0
	put(wood,bark,p+Vector3.UP*(h*0.41-0.7),Vector3(r,h*0.82+1.4,r))
	var phase=randf()*TAU
	for k in 6:
		var v = Vector3.RIGHT.rotated(Vector3.UP,phase+k*TAU/6)
		var tip = p+v*r*randf_range(1.65,2.35)
		tip.y = height(tip.x,tip.z)-0.34
		branch(p+v*r*0.52+Vector3.UP*r*1.38,tip,r*0.57,bark)
		if k%2==0:
			put(canopy,"54843e",p+v*r*1.14,Vector3(1.36,0.83,1.26)*r)
	for k in 5:
		var v = Vector3.RIGHT.rotated(Vector3.UP,phase+k*2.4)
		var joint = p+Vector3.UP*h*(0.33+k*0.071)
		var elbow = joint+(v*3.1+Vector3.UP*2.8)*ratio
		var tip = elbow+(v*2.45+Vector3.UP*1.65)*ratio
		branch(joint,elbow,r*0.50,bark)
		branch(elbow,tip,r*0.29,bark)
		put(canopy,leaves[k%2],tip,Vector3(9,4.2,8)*ratio)
		put(canopy,leaves[2],tip+Vector3.UP*1.33*ratio,Vector3(8,3.5,7.5)*ratio)
	put(canopy,leaves[2],p+Vector3.UP*h*.82,Vector3(14,6,13)*ratio)
	put(canopy,leaves[3],p+Vector3.UP*h*.92,Vector3(10,4,10)*ratio)

func forest():
	wood.radial_segments=11
	wood.top_radius=0.46
	wood.bottom_radius=1.0
	wood.height=1
	limb.radial_segments=6
	limb.top_radius=0.24
	limb.bottom_radius=1.0
	limb.height=1
	canopy.radial_segments=8
	canopy.rings=3
	batches[limb]=[]
	for j in 3050:
		var p = ground(randf_range(-150,150),randf_range(-150,150))
		if p.y<0.6 or clear_zone(p,8): continue
		if points.any(func(q):return Vector2(p.x-q.x,p.z-q.z).length()<10): continue
		if p.distance_to(ground(-2,47))<7: continue
		var h = randf_range(18,35)
		var r = h*randf_range(.045,.069)
		if trees.any(func(q):return p.distance_to(q[0])<r+q[2]+4.7):continue
		giant(p,h,r)
	for j in 460:
		var p=ground(randf_range(-148,148),randf_range(-148,148))
		if p.y<0.5 or clear_zone(p,5):continue
		if points.any(func(q):return p.distance_to(q)<8):continue
		var r=randf_range(.5,1.7)
		if j%4==0:
			blocks.append(p)
			put(sphere,"657675",p,Vector3(1.5,1.3,1.45)*r)
		else:
			put(canopy,"256243",p,Vector3(2.4,1.6,2.3)*r)
			put(canopy,"76a442",p+Vector3.UP*r*.48,Vector3(1.94,1.1,1.95)*r)

	# Low shrubs grow beside the trails without blocking movement.
	var shrub_rng=RandomNumberGenerator.new()
	shrub_rng.seed=627
	for j in 230:
		var along=shrub_rng.randf_range(-135,135)
		var offset=shrub_rng.randf_range(4.8,8.5)*(-1 if j%2 else 1)
		var q=ground(along,offset) if j%4<2 else ground(offset,along)
		if q.y<.6 or q.y>26 or clear_zone(q,4.3):continue
		if absf(q.x+15)<7. and absf(q.z)<62:continue
		var size=shrub_rng.randf_range(.62,1.38)
		put(canopy,"367c39",q,Vector3(2.55,1.58,2.16)*size)
		put(canopy,"85ae44",q+Vector3(.24,.46,0)*size,Vector3(1.94,1.18,1.72)*size)

func world():
	sphere.radial_segments = 8
	sphere.rings = 4
	cone.radial_segments = 8
	cone.top_radius = 0.07
	cone.height = 1
	cone.bottom_radius = 1
	var terrain = SurfaceTool.new()
	terrain.begin(Mesh.PRIMITIVE_TRIANGLES)
	for x in range(-160, 160, 2):
		for z in range(-160, 160, 2):
			var c = "82bd58"
			if x < -32: c = "b2ae46"
			if x > 32: c = "52ac84"
			if abs(x - 4 * sin((z - 54) * 0.068)) < 2.2: c = "eabb7d"
			if height(x, z) < 0.45: c = "ffe498"
			for d in [Vector2i.ZERO, Vector2i.RIGHT, Vector2i.ONE, Vector2i.ZERO, Vector2i.ONE, Vector2i.DOWN]:
				var light = sin(x*.34+z*.2)+cos(z*.47)+sin(z*.54-x*.2)
				var shade = clampf(.6+.18*light,.35,1.0)
				if c=="eabb7d": shade=.56+shade*.49
				terrain.set_color(Color(c) * shade * randf_range(.95,1.06))
				terrain.add_vertex(ground(x + 2 * d.x, z + 2 * d.y))
	terrain.generate_normals()
	var land = obj(self, terrain.commit(), "ffffff", Vector3.ZERO, Vector3.ONE)
	ground_mat=ShaderMaterial.new()
	ground_mat.shader=preload("res://ground.gdshader")
	ground_mat.set_shader_parameter("grass",preload("res://grass.jpg"))
	ground_mat.set_shader_parameter("soil",preload("res://trail.jpg"))
	ground_mat.set_shader_parameter("rock",preload("res://rock.jpg"))
	land.material_override=ground_mat
	var sea=obj(self, cube, "36bacc", Vector3.DOWN * 0.8, Vector3(550, 1, 550))
	sea.material_override=ShaderMaterial.new()
	sea.material_override.shader=preload("res://water.gdshader")
	waters.append(sea)
	gate(ground(0,17),1.55)

	for j in 70:
		var p = Vector3(sin(j * 2.4) * 197, 0, cos(j * 2.4) * 197)
		var h = randf_range(20, 67)
		put(cone, "54759f", p + Vector3.UP * h * 0.45, Vector3(22, h, 25))
		put(cone, "fff4df", p + Vector3.UP * h * 0.85, Vector3(7, h * 0.24, 8))
		put(sphere, "fff8ed", p + Vector3.UP * randf_range(40, 60), Vector3(40, 8, 15))
	for j in 8:
		var p = Vector3(sin(j * 4) * 179, randf_range(35, 50), - cos(j * 4) * 179)
		put(sphere, "545073", p - Vector3.UP * 4, Vector3(17, 11, 17))
		put(sphere, "7fba59", p, Vector3(18, 3, 18))
		for k in 4:
			var w = 6 - k * 0.85
			put(cube, "b53925", p + Vector3.UP * (2 + 3 * k), Vector3(w, 3, w))
			put(cone, "292842", p + Vector3.UP * (4 + 3 * k), Vector3(w, 2, w))
	forest()
	var flowers={}
	for image in [preload("res://jade/daisy.png"),preload("res://jade/cosmos.png"),preload("res://jade/blue.png")]:
		var patch=QuadMesh.new()
		patch.size=Vector2.ONE
		flowers[patch]=image
	var seeds=RandomNumberGenerator.new()
	seeds.seed=719
	for j in 3740:
		var center=Vector2(seeds.randf_range(-145,145),seeds.randf_range(-145,145))
		var variety=flowers.keys()[j%3]
		for k in seeds.randi_range(3,6):
			var pos=center+Vector2.from_angle(seeds.randf()*TAU)*seeds.randf_range(.1,1.7)
			var p=ground(pos.x,pos.y)
			if p.y<.1 or p.y>27 or clear_zone(p,3.6):continue
			var h=seeds.randf_range(.32,.72)
			put(variety,"ffffff",p+Vector3.UP*(h*.45),Vector3.ONE*h)
	for i in 4:
		var p = ground(points[i].x, points[i].z)
		points[i] = p
		if i==3:
			gate(p,2)
			continue
		build_hall(i,p)
		var marker=Node3D.new()
		add_child(marker)
		beams.append(marker)
		spawn_guardian(i,p)
	for geo in batches:
		var m = MultiMesh.new()
		m.transform_format = MultiMesh.TRANSFORM_3D
		m.use_colors = true
		m.mesh = geo
		m.instance_count = batches[geo].size()
		for j in m.instance_count:
			m.set_instance_transform(j, batches[geo][j][0])
			m.set_instance_color(j, batches[geo][j][1])
		var ins = MultiMeshInstance3D.new()
		ins.multimesh = m
		ins.layers=4
		ins.material_override = mat("ffffff")
		ins.material_override.vertex_color_use_as_albedo = true
		if geo==wood or geo==limb:
			var bark_shader=ShaderMaterial.new()
			bark_shader.shader=preload("res://bark.gdshader")
			bark_shader.set_shader_parameter("bark",preload("res://wood.jpg"))
			barks.append(bark_shader)
			ins.material_override=bark_shader
		if flowers.has(geo):
			var petals=mat("ffffff")
			petals.albedo_texture=flowers[geo]
			petals.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
			petals.alpha_scissor_threshold=.42
			petals.billboard_mode=BaseMaterial3D.BILLBOARD_FIXED_Y
			petals.billboard_keep_scale=true
			petals.cull_mode=BaseMaterial3D.CULL_DISABLED
			petals.backlight_enabled=true
			petals.backlight=Color("63563f")
			ins.material_override=petals
			ins.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if geo==canopy:
			var wind=ShaderMaterial.new()
			wind.shader=preload("res://wind.gdshader")
			wind.set_shader_parameter("foliage",preload("res://leaves.jpg"))

			ins.material_override=wind
			ins.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(ins)
func _ready():
	seed(347)
	var env = Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = Sky.new()
	var sky = ProceduralSkyMaterial.new()
	sky.sky_top_color = Color("278bd1")
	sky.sky_horizon_color = Color("ffefce")
	env.sky.sky_material = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("ffefff")
	env.ambient_light_energy = 0.68
	env.fog_enabled = false
	env.fog_density = 0.012
	env.fog_light_color = Color("bbdff0")
	cam.environment = env
	cam.fov = 56
	add_child(cam)
	sun = DirectionalLight3D.new()
	add_child(sun)
	sun.rotation_degrees = Vector3(-54, 34, 0)
	sun.light_energy = 1.1
	world()
	add_child(hero)
	hero.position = ground(-70.,0)
	hero.add_child(puggsie)
	puggsie.scale = Vector3.ONE * 2
	puggsie.rotation.y = PI / 2
	for root in [puggsie]:
		for m in root.find_children("*", "MeshInstance3D"):
			var toon=ShaderMaterial.new()
			toon.shader=preload("res://hero.gdshader")
			toon.set_shader_parameter("skin",m.get_active_material(0).albedo_texture)
			var border=ShaderMaterial.new()
			border.shader=preload("res://ink.gdshader")
			toon.next_pass=border
			m.material_override = toon
			m.extra_cull_margin = 3
	anim = puggsie.find_children("*", "AnimationPlayer")[0]
	anim.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	for name in ["walk","run","idle"]:
		var clip = anim.get_animation(name)
		clip.loop_mode = Animation.LOOP_LINEAR
		if name == "idle": continue
		for tr in clip.get_track_count():
			if clip.track_get_type(tr) != Animation.TYPE_POSITION_3D or not str(clip.track_get_path(tr)).ends_with("Hips"): continue
			var last = clip.track_get_key_count(tr)-1
			var start = clip.track_get_key_value(tr,0)
			var finish = clip.track_get_key_value(tr,last)
			for k in last+1:
				var pos = clip.track_get_key_value(tr,k)
				var drift = start.lerp(finish,clip.track_get_key_time(tr,k)/clip.length)
				clip.track_set_key_value(tr,k,Vector3(pos.x-drift.x,pos.y,pos.z-drift.z))
	anim.play("idle")
	anim.advance(0)
	setup_music()
	setup_vale()
	add_child(hud)
	hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	setup_ui()
	hud.draw.connect(draw_hud)
	setup_story()
func say(s):
	message = s
	timer = 2.5
var art={}
var energy=3.0
var rush=0.0
var heading=Vector3.ZERO
var cast=0.0
var pulse=Sprite3D.new()
var buttons=["fist","jump","dash","lotus"]
var offsets=[Vector2(238,130),Vector2(350,216),Vector2(124,216),Vector2(237,305)]
var press=[0.,0.,0.,0.]
func setup_ui():
	art.mini=preload("res://mini.png")
	art.vale=preload("res://vale.png")
	art.gear=preload("res://jade/gear.png")
	for key in buttons+["head","quest","map","pad","knob","arrow","shrine","bloom"]:
		art[key]=load("res://jade/"+key+".png")
	add_child(pulse)
	pulse.texture=art.bloom
	pulse.hframes=2
	pulse.vframes=2
	pulse.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	pulse.visible=false
func units():
	return minf(hud.size.y/695.,hud.size.x/1320.)
func stamp(key,pos,factor=1.,color=Color.WHITE):
	var size=art[key].get_size()*factor
	hud.draw_texture_rect(art[key],Rect2(pos-size/2,size),false,color)
func draw_hud():
	var u=units()
	var size=hud.size/u
	var font=ThemeDB.fallback_font
	var gold=Color("ffe598")
	hud.draw_set_transform(Vector2.ZERO,0,Vector2.ONE*u)
	if intro:
		captions(size)
		return
	if atlas_open:
		chart(size,u)
		return
	stamp("head",Vector2(280,80.5))
	for row in 2:
		var amount=hp/5. if row==0 else energy/3.
		var p=Vector2(187,72) if row==0 else Vector2(182,108)
		var end=Vector2.RIGHT*(343 if row==0 else 191)
		var slant=Vector2(-10,21) if row==0 else Vector2(-7,10)
		var start=p+amount*end
		if amount<1:
			hud.draw_colored_polygon(PackedVector2Array([start,p+end,p+end+slant,start+slant]),Color("06211fea"))
	stamp("quest",Vector2(260,188))
	if count<3:
		hud.draw_string(font,Vector2(367,196),str(count)+" / 3",1,57,22,gold)
	else:
		hud.draw_rect(Rect2(130,173,295,30),Color("102922"))
		hud.draw_string(font,Vector2(130,196),("Starfalls  %d / 3"%found if beyond else "Enter the central portal"),1,295,22,gold)
	var m=Vector2(size.x-126,126)
	stamp("map",m)
	stamp("mini",m,180./512.)
	chart_text(m+Vector2(-8,-91),"N",18,gold)
	stamp("gear",Vector2(size.x-126,277),.17)
	music_icon(Vector2(size.x-206,277))
	var player=m+(Vector2(hero.position.x,hero.position.z)*.56).limit_length(88)
	if beyond:
		player=star_map(m,89.)
	else:
		hud.draw_arc(m,8,0,TAU,32,Color("67ffdd" if count==3 else "ffc464"),4)
		for i in 3:
			if beams[i].visible:
				stamp("shrine",m+Vector2(points[i].x,points[i].z)*.56)
		for e in foes:
			if e.node.visible:
				hud.draw_circle(m+Vector2(e.node.position.x,e.node.position.z)*.56,3,Color("ff6042"))
	hud.draw_set_transform(player*u,-yaw,Vector2.ONE*u)
	stamp("arrow",Vector2.ZERO,1.1)
	hud.draw_set_transform(Vector2.ZERO,0,Vector2.ONE*u)
	if active_guard!=null:boss_meter(size,active_guard)
	var base=Vector2(159,size.y-163)
	stamp("pad",base,1.,Color(1,1,1,.8))
	stamp("knob",base+stick*66)
	for j in 4:
		var b=size-offsets[j]
		var ready=(j!=2 or energy>=1 or runner>=0) and (j!=3 or energy>=2.999)
		var intensity=1. if ready else .52
		if j==2 and runner>=0:
			hud.draw_arc(b,60,0,TAU,64,Color("89ffb1"),4,true)
		if j==3 and ready:
			for k in 9:
				hud.draw_circle(b+Vector2.RIGHT.rotated(clock*.6+k*TAU/9)*(62+4*sin(clock*3+k)),1.6,gold)
		var radius=art[buttons[j]].get_width()/2.
		hud.draw_circle(b+Vector2(0,4),radius+2,Color("041b1888"))
		stamp(buttons[j],b,1.-press[j]*.62,Color(intensity,intensity,intensity))
	if timer>0:
		hud.draw_rect(Rect2(size.x/2-190,size.y-91,380,43),Color("08261fda"))
		hud.draw_string(font,Vector2(size.x/2-190,size.y-62),message,1,380,21,gold)
	if warp>0:hud.draw_rect(Rect2(Vector2.ZERO,size),Color(.6,1,1,warp))
func action(j):
	press[j]=.16
	if cast>0 or rush>0 or stun>0:return
	match j:
		0:strike()
		1:jump()
		2:
			if energy<1 or attack>0 or air>0:return
			energy-=1
			rush=.24
			heading=-hero.basis.z
			if stick.length()>.1:heading=Vector3(stick.x,0,stick.y).normalized().rotated(Vector3.UP,yaw)
		3:
			if energy<2.999 or attack>0 or air>0:return
			energy=0
			cast=1.
			anim.play("cast_a_spell",.07,anim.get_animation("cast_a_spell").length)
func effects(dt):
	for j in 4:press[j]=maxf(0,press[j]-dt)
	energy=minf(3,energy+dt*.46)
	rush=maxf(0,rush-dt)
	if cast>.56 and cast-dt<=.56:
		impact(hero.position+Vector3.UP,true,true)
		hp=mini(5,hp+2)
		for e in foes:
			if e.node.visible and e.node.position.distance_to(hero.position)<7:
				if e.site<3:
					wound(e,3)
					continue
				e.life-=2
				if e.life<=0:burst(e.node.position,16,Color("bd91ff"),3.,.78)
				e.flash=1.3
				e.node.position+=(e.node.position-hero.position).normalized()*1.6
	cast=maxf(0,cast-dt)
	pulse.visible=cast>0
	if cast>0:
		pulse.frame=mini(3,int((1-cast)*4))
		pulse.pixel_size=.005+(1-cast)*.012
		pulse.position=hero.position+Vector3.UP*.92
		pulse.modulate.a=minf(1,cast*6)
func _input(event):
	if intro:
		if (event is InputEventScreenTouch or event is InputEventKey) and event.pressed:finish_intro()
		return
	if event is InputEventKey and event.pressed and not event.echo and (event.keycode==KEY_M or (atlas_open and event.keycode==KEY_ESCAPE)):
		toggle_atlas()
		return
	if atlas_open:
		if event is InputEventScreenTouch and event.pressed:toggle_atlas()
		return

	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode==KEY_B:switch_music()

		if event.keycode==KEY_K:action(2)
		if event.keycode==KEY_L:action(3)
	if event is InputEventScreenTouch or event is InputEventScreenDrag:
		var pos=event.position/units()
		var size=hud.size/units()
		var base=Vector2(159,size.y-163)
		if event is InputEventScreenTouch:
			if not event.pressed:
				if event.index==finger:
					finger=-1
					stick=Vector2.ZERO
				if event.index==runner:runner=-1
				touches.erase(event.index)
				return

			if pos.distance_to(Vector2(size.x-126,126))<104:
				toggle_atlas()
				return
			if pos.distance_to(Vector2(size.x-206,277))<39:
				switch_music()
				return
			if pos.distance_to(Vector2(size.x-126,277))<40:
				set_quality((quality+1)%4)
				say("Graphics · "+levels[quality])
				return
			for j in 4:
				if pos.distance_to(size-offsets[j])<(85 if j==0 else 65):
					if j==2:runner=event.index
					action(j)
					return
			if pos.distance_to(base)<180:finger=event.index
			elif touches.size()<2:touches[event.index]=pos
		if event.index==finger:stick=((pos-base)/77).limit_length()
		if touches.has(event.index) and event is InputEventScreenDrag:
			var previous=touches[event.index]
			touches[event.index]=pos
			if touches.size()==2:
				var other=touches[touches.keys()[1] if touches.keys()[0]==event.index else touches.keys()[0]]
				distance_goal=clampf(distance_goal*maxf(32,previous.distance_to(other))/maxf(32,pos.distance_to(other)),2.4,10.)
				return
			yaw-=event.relative.x*.005
			pitch=clamp(pitch+event.relative.y*.004,-.55,1.)
	if event is InputEventMouseMotion and event.button_mask and not OS.has_feature("mobile"):
		yaw-=event.relative.x*.005
		pitch=clamp(pitch+event.relative.y*.004,-.55,1.)
func jump():
	if cast>0 or rush>0:return
	if air <= 0 and attack <= 0 and stun <= 0:
		vy = 8
		air = 0.01
		anim.play("jump",0.08,0.64)
		anim.seek(0.47,true)
func strike():
	if cast>0 or rush>0:return
	if stun > 0: return
	if attack > 0:
		if attack < 0.23: buffered = true
		return
	if clock-last_move > 1.15: combo = 0
	var move = MOVES[combo]
	combo = (combo+1)%MOVES.size()
	last_move = clock
	buffered = false
	attack = move[4]
	var rate = (move[3]-move[1])/attack
	contact = attack-(move[2]-move[1])/rate
	anim.play(move[0],0.085,rate)
	anim.seek(move[1],true)
	var nearest = 7.8
	for e in foes:
		if e.life<=0 or (e.site==3 and count<3): continue
		var d = e.node.position-hero.position
		d.y=0
		if d.length()<nearest:
			nearest=d.length()
			hero.rotation.y=atan2(-d.x,-d.z)
func _process(delta):
	if intro:
		opening(delta)
		return
	if atlas_open:return
	var dt = minf(0.05, delta)
	clock += dt

	effects(dt)
	timer -= dt
	hurt -= dt
	stun=maxf(0,stun-dt)
	if Input.is_key_pressed(KEY_J) or (buffered and attack<=0): strike()
	if Input.is_key_pressed(KEY_SPACE): jump()
	var hit = attack > contact and attack - dt <= contact
	attack = maxf(0, attack - dt)
	var dir = (stick + Vector2(int(Input.is_key_pressed(KEY_D)) - int(Input.is_key_pressed(KEY_A)), int(Input.is_key_pressed(KEY_S)) - int(Input.is_key_pressed(KEY_W)))).limit_length()
	var move = Vector3(dir.x, 0, dir.y).rotated(Vector3.UP, yaw)
	var running = stick.length() > 0.86 or Input.is_key_pressed(KEY_SHIFT)
	var speed = 5.3 if running else 1.65
	if runner>=0:
		running=true
		speed=6.1
		move=move.normalized() if move.length()>.08 else -hero.basis.z
	if cast>0:move=Vector3.ZERO
	if rush>0:
		move=heading
		speed=17.
		running=true
	if move.length() > 0.06 and stun<=0 and attack<=0:
		hero.rotation.y = lerp_angle(hero.rotation.y, atan2( - move.x, - move.z), dt * 16)
		var p = hero.position + move * speed * dt * (0.35 if attack > 0 else 1.0)
		for b in blocks:
			var diff = Vector3(p.x - b.x, 0, p.z - b.z)
			var radius=trunks.get(b,0.75)
			if diff.length()<radius:p+=diff.normalized()*(radius-diff.length())
		p=wall_stop(hero.position,p)
		if height(p.x, p.z) > - 0.1: hero.position = p
	vy -= 21 * dt
	air = maxf(0, air + vy * dt)
	hero.position.y = height(hero.position.x, hero.position.z) + air
	if cast<=0 and attack<=0 and stun<=0 and air<=0:
		var state = "idle" if move.length()<0.06 else ("run" if running else "walk")
		var rate = 1.0 if state=="idle" else clampf(move.length()*speed/(3.72 if running else 1.04),0.38,1.65)
		if anim.current_animation!=state:
			anim.play(state,0.14)
		anim.speed_scale=rate
	else:
		anim.speed_scale=1.0
	anim.advance(dt)
	hero.visible = hurt < 0 or sin(hurt * 22) > - 0.45
	combat(dt, hit)
	battle_view=lerpf(battle_view,1. if active_guard!=null else 0.,1.-exp(-3.*dt))
	zoom=lerpf(zoom,distance_goal+7.*battle_view,1.-exp(-10.*dt))
	cam.position = hero.position + Vector3(0, 1.34 + 4.5*battle_view + zoom * sin(maxf(-.12,pitch)), zoom * cos(maxf(-.12,pitch))).rotated(Vector3.UP, yaw)
	cam.position.y = maxf(cam.position.y, height(cam.position.x, cam.position.z) + 0.45)
	var eye=hero.position+Vector3.UP*1.35
	for k in range(1,26):
		var check=eye.lerp(cam.position,k/25.)
		if wall_stop(eye,check)!=check:
			cam.position=eye.lerp(cam.position,(k-1)/25.)
			break
	cam.look_at(hero.position + Vector3.UP * (1.22+2.25*battle_view+maxf(0,-.12-pitch)*6.0))
	update_optics()
	update_vale(dt,running and move.length()>.1 and attack<=0)
	hud.queue_redraw()
func combat(dt, hit):
	active_guard=null
	for e in foes:
		duel(e,dt,hit)
		if e.life<=0 and beams[e.site].visible:
			beams[e.site].hide()
			count+=1
			hp=5
			seals[e.site].material_override=lit("53ffde")
			say(names[e.site]+" awakened")
			if count==3:
				field.show()
				beacon.show()
				say("The central portal is open")
	check_gate(dt)

var sun
var ground_mat
var flash=OmniLight3D.new()
var screen=ColorRect.new()
var quality=1
var levels=["Performance","Balanced","High","Ultra"]
var burst_pool=[]
var cursor=0
var glow_time=0.
var wave_time=0.
var origin=Vector3.ZERO
var last_air=0.
var trail_time=0.
var motes=[]
var last_day=-1.
var shade_clock=0.
func setup_vale():
	add_child(flash)
	flash.visible=false
	flash.shadow_enabled=false
	add_child(screen)
	screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	screen.mouse_filter=Control.MOUSE_FILTER_IGNORE
	screen.material=ShaderMaterial.new()
	screen.material.shader=preload("res://impact.gdshader")
	screen.hide()
	var env=cam.environment
	env.tonemap_mode=Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure=.94
	env.adjustment_enabled=true
	env.adjustment_contrast=1.045
	env.adjustment_saturation=1.035
	setup_optics()
	env.glow_intensity=.37
	env.glow_bloom=.0
	env.glow_hdr_threshold=1.16
	env.glow_blend_mode=Environment.GLOW_BLEND_MODE_ADDITIVE
	env.fog_sun_scatter=.25
	sun.directional_shadow_mode=DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.shadow_opacity=.72
	var spark=SphereMesh.new()
	spark.radial_segments=6
	spark.rings=2
	for i in 132:
		var n=obj(self,spark,"ffffff",Vector3.ZERO,Vector3.ONE)
		n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var m=n.material_override
		m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
		n.hide()
		if i<80:
			burst_pool.append({"n":n,"life":0.,"v":Vector3.ZERO,"ttl":1.,"size":.1})
		else:
			motes.append(n)
	var config=ConfigFile.new()
	config.load("user://graphics.cfg")
	set_quality(clampi(int(config.get_value("video","preset",1)),0,3))
func set_quality(q):
	quality=q
	sun.shadow_enabled=q>0
	sun.directional_shadow_max_distance=[12.,21.,35.,52.][q]
	cam.environment.glow_enabled=q>=2
	cam.environment.glow_intensity=.44 if q==3 else .32
	shafts.visible=q>=2 and not beyond
	if q!=3:stop_mirror()
	get_viewport().msaa_3d=Viewport.MSAA_2X if q==3 else Viewport.MSAA_DISABLED
	get_viewport().scaling_3d_scale=[.68,.82,.93,1.][q]
	Engine.max_fps=60
	var config=ConfigFile.new()
	config.set_value("video","preset",q)
	config.save("user://graphics.cfg")
func burst(at,num,color,velocity,ttl):
	for i in range(num if quality else maxi(2,num/2)):
		var s=burst_pool[cursor]
		cursor=(cursor+1)%burst_pool.size()
		s.n.position=at
		s.n.visible=true
		var a=randf()*TAU
		s.v=Vector3(cos(a),randf_range(.08,1.3),sin(a))*velocity*randf_range(.45,1.)
		s.ttl=ttl*randf_range(.7,1.15)
		s.life=s.ttl
		s.size=.05 if velocity>2 else .14
		s.n.material_override.albedo_color=color
		s.n.rotation=Vector3(0,-a,atan2(s.v.y,Vector2(s.v.x,s.v.z).length()))
func impact(at,heavy,lotus):
	origin=at
	glow_time=.15
	flash.position=at
	flash.light_color=Color("42ffc2" if lotus else "ffac38")
	flash.omni_range=7 if lotus else 3.7
	if heavy:wave_time=.34
	burst(at,32 if lotus else (19 if heavy else 9),flash.light_color*1.9,8. if lotus else 5.,.45 if lotus else .24)
func update_vale(dt,running):
	dash_echo(dt)
	var p=hero.position
	ground_mat.set_shader_parameter("foot",Vector3(p.x,air,p.z))
	var angle=clock*TAU/480.
	var day=.1 if beyond else smoothstep(-.48,.48,cos(angle))
	shade_clock-=dt
	if shade_clock<=0:
		shade_clock=.1
		sun.rotation_degrees=Vector3(-23.-34.*abs(cos(angle)),34.+sin(angle)*68.,0)
		sun.light_energy=lerpf(.34,1.17,day)
		sun.light_color=Color("819fff").lerp(Color("ffedc6"),day).lerp(Color("ff9e58"),day*(1.-day)*3.)
		var env=cam.environment
		env.ambient_light_color=Color("8298da").lerp(Color("fffbef"),day)
		env.ambient_light_energy=.45+.19*day
		env.adjustment_contrast=lerpf(1.01,1.045,day)
		env.adjustment_saturation=lerpf(.98,1.035,day)
		ray_mat.set_shader_parameter("daylight",day*day)
		shafts.visible=quality>=2 and not beyond and day>.16
		env.fog_light_color=Color("182c57").lerp(Color("b7dee0"),day)
		env.sky.sky_material.sky_top_color=Color("09102f").lerp(Color("318cdb"),day)
		env.sky.sky_material.sky_horizon_color=Color("384071").lerp(Color("ffedca"),day)
	for i in motes.size():
		var n=motes[i]
		n.visible=i<[8,22,36,52][quality]
		if not n.visible:continue
		var t=clock+i*3.77
		var leaf=i%5==0
		var x=wrapf(i*8.28+sin(t*.7)-p.x,-9.,9.)
		var z=wrapf(i*4.73+cos(t*.41)-p.z,-9.,9.)
		var y=wrapf(i*3.17-clock*(.78 if leaf else .12),0.,6.)
		n.position=p+Vector3(x,y-air,z)
		n.scale=Vector3(.16,.025,.074) if leaf else Vector3.ONE*(.026+.012*sin(t*3.))
		n.rotation=Vector3(t,.7*t,0)
		var c=Color("cbaa42") if leaf else Color(1.8,2.,.77)
		c.a=clampf((8.-Vector2(x,z).length())*.5,0.,1.)*minf(1.,y)*minf(1.,6.-y)
		n.material_override.albedo_color=c
	if last_air>0 and air<=0:burst(p,12,Color("e5ca95"),1.7,.34)
	if last_air<=0 and air>0:burst(p,7,Color("dbba84"),1.4,.28)
	last_air=air
	trail_time-=dt
	if running and trail_time<=0 and air<=0:
		trail_time=.075
		burst(p+hero.basis.z*.25,3,Color("d5bd93"),.85,.27)
		if rush>0:burst(p+Vector3.UP,6,Color("65ffcf"),2.5,.19)
	for s in burst_pool:
		if s.life<=0:continue
		s.life=maxf(0,s.life-dt)
		var f=s.life/s.ttl
		s.n.visible=f>0
		s.n.position+=s.v*dt
		s.v.y-=dt*4.
		s.n.scale=Vector3(maxf(1.,s.v.length()),1,1)*s.size*(1.36-f)
		s.n.material_override.albedo_color.a=f
	glow_time=maxf(0,glow_time-dt)
	flash.visible=glow_time>0
	flash.light_energy=glow_time*31.
	wave_time=maxf(0,wave_time-dt)
	screen.visible=quality>0 and (wave_time>0 or rush>0)
	if screen.visible:
		var uv=cam.unproject_position(origin)/get_viewport().get_visible_rect().size if wave_time>0 else Vector2(.5,.5)
		screen.material.set_shader_parameter("center",uv)
		screen.material.set_shader_parameter("phase",1.-wave_time/.34)
		screen.material.set_shader_parameter("strength",minf(1.,wave_time*12.))
		screen.material.set_shader_parameter("streak",rush*2.5+wave_time*.65)

var echoes=[]
var echo_delay=0.
func dash_echo(dt):
	echo_delay-=dt
	for e in echoes:
		if e.left<=0.:continue
		e.left=maxf(0.,e.left-dt)
		e.node.visible=e.left>0.
		e.mat.albedo_color.a=e.left*1.95
	if rush<=0 or echo_delay>0:return
	echo_delay=.075
	if echoes.size()<3:
		var copy=preload("res://puggsie.glb").instantiate()
		add_child(copy)
		var tint=mat("5cffc9")
		tint.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
		tint.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		for mesh in copy.find_children("*","MeshInstance3D"):
			mesh.material_override=tint
			mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var player=copy.find_children("*","AnimationPlayer")[0]
		player.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
		player.play("run")
		echoes.append({"node":copy,"mat":tint,"left":0.,"player":player})
	for e in echoes:
		if e.left>0.:continue
		e.node.global_transform=puggsie.global_transform
		e.player.seek(anim.current_animation_position,true)
		e.mat.albedo_color.a=.41
		e.left=.21
		e.node.show()
		break

var atlas_open=false
func toggle_atlas():
	atlas_open=!atlas_open
	finger=-1
	runner=-1
	touches.clear()
	stick=Vector2.ZERO
	if atlas_open:screen.hide()
	hud.queue_redraw()
func chart_text(at,label,px,tint):
	hud.draw_string(ThemeDB.fallback_font,at,label,HORIZONTAL_ALIGNMENT_LEFT,-1,px,tint)
func chart(size,u):
	var gold=Color("f4cd7e")
	var white=Color("ffefd0")
	var mint=Color("81ffcb")
	var cc=size*.5
	if beyond:
		hud.draw_rect(Rect2(Vector2.ZERO,size),Color("090e27f9"))
		hud.draw_circle(star_map(cc,238.),9,mint)
		chart_text(cc+Vector2(-177,-263),"STARFALLS   /   %d of 3 stars"%found,26,gold)
		chart_text(cc+Vector2(-220,279),"Center ring returns to Jade Vale   ·   Tap to close",19,white)
		return
	var side=minf(size.y-56.,size.x*.52)
	var left=cc-Vector2(side*.5,side*.5)
	var right=cc.x+side*.5+44.
	hud.draw_rect(Rect2(Vector2.ZERO,size),Color("051d1bf7"))
	hud.draw_rect(Rect2(left,Vector2.ONE*side).grow(7),Color("214d3b"))
	hud.draw_rect(Rect2(left,Vector2.ONE*side).grow(6),gold,false,2)
	hud.draw_texture_rect(art.vale,Rect2(left,Vector2.ONE*side),false)
	hud.draw_rect(Rect2(left,Vector2.ONE*side),gold,false,2)
	var k=side/320.
	var x=left.x-287.
	chart_text(Vector2(x,cc.y-194),"P U G G S I E",18,gold)
	chart_text(Vector2(x,cc.y-131),"Jade Vale",46,white)
	hud.draw_line(Vector2(x,cc.y-100),Vector2(x+238,cc.y-100),gold,2)
	chart_text(Vector2(x,cc.y-46),"YOUR LOCATION",17,mint)
	chart_text(Vector2(x,cc.y-5),"X  %d      Z  %d"%[roundi(hero.position.x),roundi(hero.position.z)],25,white)
	chart_text(Vector2(x,cc.y+66),"Shrines   %d / 3"%mini(3,count),23,gold)
	chart_text(Vector2(x,cc.y+105),"Portal   0, 0",19,gold)
	chart_text(Vector2(x,cc.y+142),"Tap anywhere to return",19,white)
	chart_text(left+Vector2(25,42),"N ↑",22,white)
	chart_text(Vector2(right,cc.y-193),"L A N D M A R K S",17,gold)
	for i in 4:
		var p=cc if i==3 else cc+Vector2(points[i].x,points[i].z)*k
		var row=Vector2(right,cc.y-124+i*87)
		var active=i<3 and beams[i].visible
		var locked=i==3 and count<3
		var tint=Color("94a7a1") if locked else (gold if active else mint)
		for q in [p,row+Vector2(14,-6)]:
			hud.draw_circle(q,18,Color("092b25"))
			hud.draw_arc(q,18,0,TAU,32,tint,2,true)
			chart_text(q+Vector2(-6,7),str(i+1),19,tint)
		chart_text(row+Vector2(43,0),"World portal" if i==3 else names[i],21,white)
		chart_text(row+Vector2(43,27),"Locked" if locked else ("Awakened" if not active else "Available"),16,tint)
	for e in foes:
		if e.node.visible:hud.draw_circle(cc+Vector2(e.node.position.x,e.node.position.z)*k,4,Color("ff7760"))
	var here=cc+Vector2(hero.position.x,hero.position.z)*k
	hud.draw_circle(here,17,Color("06372c"))
	hud.draw_arc(here,18,0,TAU,48,mint,3,true)
	hud.draw_set_transform(here*u,-yaw,Vector2.ONE*u)
	stamp("arrow",Vector2.ZERO,1.27)
	hud.draw_set_transform(Vector2.ZERO,0,Vector2.ONE*u)
	stamp("arrow",Vector2(right+14,cc.y+233),1.2)
	chart_text(Vector2(right+44,cc.y+240),"You are here",20,mint)

var pieces={}
const ANGLES=[0.,PI,-PI/2.]
var hall_origin
var hall_rot
func part(key,x,y,z,w,h,d,tint="ffffff",axis=Vector3.UP,a=0.):
	if not pieces.has(key):
		var shape=BoxMesh.new()
		pieces[key]=shape
		batches[shape]=[]
	var tr=Transform3D(hall_rot*Basis(axis,a)*Basis.from_scale(Vector3(w,h,d)),hall_origin+hall_rot*Vector3(x,y,z))
	if key=="roof":tint="401d56"
	elif key.begins_with("pillar"):
		if tint=="ffffff":tint="a70f1b" if h<20 or w<6 else "801121"
	elif key.begins_with("tile") and tint=="ffffff":tint="99795f"
	elif key=="ivory" and tint=="ffffff":tint="40224d"
	batches[pieces[key]].append([tr,Color(tint).srgb_to_linear()])
func wall_stop(start,target):
	for i in 3:
		var delta=target-points[i]
		if absf(delta.x)>34 or absf(delta.z)>34:continue
		var r=Basis(Vector3.UP,ANGLES[i])
		var q=r.inverse()*delta
		var old=r.inverse()*(start-points[i])
		var fixed=false
		if absf(q.z)<31.8 and absf(absf(q.x)-31.)<1.5:
			q.x=signf(q.x)*(29.45 if absf(old.x)<31 else 32.55)
			fixed=true
		if absf(q.x)<32.2 and (q.z<0 or absf(q.x)>7.4) and absf(absf(q.z)-31.)<1.55:
			q.z=signf(q.z)*(29.4 if absf(old.z)<31 else 32.6)
			fixed=true
		if fixed:return points[i]+r*q
	return target
func mural(i,y,z,width):
	var panel=QuadMesh.new()
	panel.size=Vector2.ONE*width
	var n=obj(self,panel,"ffffff",hall_origin+hall_rot*Vector3(0,y,z),Vector3.ONE)
	n.basis=hall_rot
	n.material_override.albedo_texture=load("res://temple/god%d.jpg"%i)
	n.material_override.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
func build_hall(i,p):
	hall_origin=p
	hall_rot=Basis(Vector3.UP,ANGLES[i])
	var lacquer="pillar%d"%i
	var tile="tile%d"%i
	var gold="d59943"
	var light=["ff733c","ffb83d","46ffdc"][i]
	var dark=["712a28","542f19","145054"][i]
	part(tile,0,-.17,0,63,.42,63)
	for side in [-1,1]:
		part("ivory",side*31,11,0,1.3,25,62,"6c1124")
		part(lacquer,side*19.5,10,31,23,22,1.35)
		for j in 7:
			var z=-30+j*10
			part(lacquer,side*29.7,12,z,1.8,24,1.8)
			for y in [1.,4.,18.,21.]:
				part("ivory",side*29.7,y,z,2.3,.46,2.3,gold)
			if j<6:
				part(lacquer,side*30.15,10,z+5,.65,14,8.2)
				for h in [3,17,20]:
					part("ivory",side*29.6,h,z+5,.6,.42,10,gold)
		for z in [29,39,49,59]:
			var x=side*9.
			part(lacquer,x,7,z,1.7,15,1.7)
			if z>32:
				var pos=p+hall_rot*Vector3(x,0,z)
				blocks.append(pos)
				trunks[pos]=1.6
			for h in [1,11,14]:
				part("ivory",x,h,z,2.1,.53,2.1,gold)
			part(lacquer,0,13,z,24,1.2,1.4)
			part("roof",0,14.8,z,26,1,3)
			for s in [-1,1]:
				part("roof",s*13,15.25,z,4,.92,3,"ffffff",Vector3.BACK,s*.25)
		for z in [-24,-12,0,12,24,36,48,58]:
			var x=side*(27.8 if z<30 else 6.7)
			part(lacquer,x,1.9,z,.52,3.8,.52)
			part("roof",x,5.2,z,2.35,.45,2.35)
			part("ivory",x,3.35,z,1.7,.31,1.7,gold)
			var lamp=obj(self,sphere,light,p+hall_rot*Vector3(x,4.25,z),Vector3(1.18,1.66,1.18))
			lamp.material_override.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
			lamp.material_override.albedo_color=Color(light)*2.55
			lamp.layers=4
			lamp.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for j in 4:
			var x=side*(10+j*5.7)
			for z in [-30,32]:
				part(lacquer,x,11,z,1.85,23,2.)
				part("ivory",x,1,z,2.6,3,2.6)
				part("ivory",x,19,z,2.6,.7,2.6,gold)
		for z in [-28.,28.]:
			part("ivory",0,.061,z,56,.03,.47,gold)
			part("ivory",z,.061,0,.47,.03,56,gold)
	part(lacquer,0,11,-31,62,24,1.5)
	part(lacquer,0,18,31,18,10,1.5)
	mural(i,11.6,-30.12,20.)
	mural(i,18.5,32.1,8.7)
	for tier in range(3+i%2):
		var span=36.-tier*7.
		var y=22.+tier*6.
		part(lacquer,0,y+2.,0,span*1.57,5.,span*1.57)
		part("roof",0,y,0,span*2.,1.5,span*2.)
		for s in [-1,1]:
			for j in 4:
				var d=span-1.5-3*j
				part("roof",0,y+.74+j*.86,s*d,d*2+3,.6,3.28,"ffffff",Vector3.RIGHT,s*.28)
				part("roof",s*d,y+.74+j*.86,0,3.28,.6,d*2+3,"ffffff",Vector3.BACK,-s*.28)
			part("ivory",0,y-.85,s*span,span*2,.36,.55,gold)
			part("ivory",s*span,y-.85,0,.55,.36,span*2,gold)
			for t in [-1,1]:
				part("roof",s*(span-2),y+1.2,t*(span-2),9,1.4,6,"ffffff",Vector3.BACK,s*.31)
	# Distinct silhouettes from the approach and inside each court.
	if i==0:
		for j in 48:
			var a=j*TAU/48.
			part("ivory",cos(a)*11.,34+sin(a)*11.,33,1.56,1.1,1.2,gold,Vector3.BACK,a+PI/2)
			if j%3==0:part(lacquer,cos(a)*13.,34+sin(a)*13.,33,4.,1.1,1.,gold,Vector3.BACK,a)
		for side in [-1,1]:
			for z in [-22,-10,2,14,26]:
				part(lacquer,side*28,13,z,.34,11,3.8,"ff7760")
				part("ivory",side*28,7.5,z,.48,.45,4.,gold)
	elif i==1:
		for side in [-1,1]:
			for j in 6:
				for k in 3:
					var h=6.+(j*7+k*4)%9
					part("tile1",side*(27+k*.8),h*.39,j*9-23+k,1.65,h,1.65,"ffb743",Vector3.BACK,side*(k-1)*.22)
			for j in 9:
				var h=8.+(j*4)%11
				part("tile1",side*(17+j*1.95),h*.41,36+(j%3)*2,2.1,h,2.1,"ffa639",Vector3.BACK,side*(j-4)*.11)
	else:
		for side in [-1,1]:
			for j in 3:
				var stream=obj(self,cube,"ffffff",p+hall_rot*Vector3(side*28,8.5,j*18-18),Vector3(.38,17,6))
				stream.rotation.y=ANGLES[i]
				stream.material_override=ShaderMaterial.new()
				stream.material_override.shader=preload("res://temple/falls.gdshader")
				part("roof",side*28,17.2,j*18-18,3.,.7,7.)
			for z in [39,49,59]:
				var pool=obj(self,cube,"ffffff",p+hall_rot*Vector3(side*17,.035,z),Vector3(15,.05,9))
				pool.rotation.y=ANGLES[i]
				waters.append(pool)
				pool.material_override=ShaderMaterial.new()
				pool.material_override.shader=preload("res://water.gdshader")

const TITLES=["RAIKON   ·   Solar Lion","KUMA   ·   Amber Behemoth","GORO   ·   Jade Colossus"]
const HUES=["ff5733","ffb633","35f6ca"]
const SKILLS=[["Solar pounce","Flame burst"],["Amber claw","Earthshatter"],["Jade fist","Tidal slam"]]
var active_guard=null
var battle_view=0.
func spawn_guardian(i,p):
	var root=Node3D.new()
	add_child(root)
	root.position=p
	root.rotation.y=ANGLES[i]
	var model=load("res://boss/"+["raikon","kuma","goro"][i]+".glb").instantiate()
	root.add_child(model)
	model.rotation.y=-PI/2
	model.scale=Vector3.ONE*[10.84,10.63,13.13][i]
	var player=model.find_children("*","AnimationPlayer")[0]
	player.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	var sk=model.find_children("*","Skeleton3D")[0]
	for clip in player.get_animation_list():
		var a=player.get_animation(clip)
		if clip in ["idle","walk"]:a.loop_mode=Animation.LOOP_LINEAR
		for tr in a.get_track_count():
			if a.track_get_type(tr)!=Animation.TYPE_POSITION_3D or not str(a.track_get_path(tr)).ends_with("Hips"):continue
			var base=a.track_get_key_value(tr,0)
			var drift=a.track_get_key_value(tr,a.track_get_key_count(tr)-1)-base
			drift.y=0.
			for k in a.track_get_key_count(tr):
				var v=a.track_get_key_value(tr,k)-drift*a.track_get_key_time(tr,k)/a.length
				v.x=clampf(v.x,-.065,.065)
				v.z=clampf(v.z,-.045,.045)
				a.track_set_key_value(tr,k,v)
	var mesh=model.find_children("*","MeshInstance3D")[0]
	var skin=mat("ffffff")
	skin.albedo_texture=mesh.get_active_material(0).albedo_texture
	skin.emission_enabled=true
	skin.emission=Color(HUES[i])
	skin.emission_energy_multiplier=0.
	var border=ShaderMaterial.new()
	border.shader=preload("res://ink.gdshader")
	border.set_shader_parameter("thickness",2.2)
	skin.next_pass=border
	mesh.material_override=skin
	mesh.extra_cull_margin=6.
	var circle=TorusMesh.new()
	circle.outer_radius=1.
	circle.inner_radius=.94
	var ring=obj(self,circle,HUES[i],p,Vector3.ONE)
	ring.material_override.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	ring.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ring.hide()
	var life=[14,18,22][i]
	var e={"site":i,"node":root,"model":model,"player":player,"sk":sk,"skin":skin,"life":life,"total":life,"flash":0.,"ring":ring,"state":"rest","time":0.,"step":0,"target":p,"radius":0.,"heavy":false,"rage":false,"reach":[4.4,3.,3.5][i],"from":p}
	foes.append(e)
	pose(e,"idle")
	player.advance(0)
func pose(e,key,duration=0.):
	if e.site==0:key="walk"
	var a=e.player
	var speed=a.get_animation(key).length/duration if duration>0 else 1.
	if a.current_animation!=key or duration>0:a.play(key,.14,speed)
	a.speed_scale=speed if a.current_animation==key and duration==0 and key=="idle" else 1.
func wound(e,amount):
	if e.life<=0:return
	e.life=maxi(0,e.life-amount)
	e.flash=.13
	impact(hero.position-hero.basis.z+Vector3.UP*1.3,amount>1,false)
	if e.life==0:
		e.state="fallen"
		e.time=1.15
		e.ring.hide()
		pose(e,"hit_to_body_01",1.15)
		burst(e.node.position+Vector3.UP*3,46,Color(HUES[e.site]),8.,1.12)
func duel(e,dt,hit):
	var n=e.node
	var i=e.site
	var home=points[i]
	var local=Basis(Vector3.UP,-ANGLES[i])*(hero.position-home)
	var inside=maxf(absf(local.x),absf(local.z))<29.25
	if e.life<=0:
		if e.time>0:
			e.time=maxf(0,e.time-dt)
			e.player.advance(dt)
			n.scale=Vector3.ONE*maxf(.001,smoothstep(0.,.96,e.time))
			if e.time<=0:n.hide()
		return
	if not inside:
		if e.state!="rest":
			e.state="rest"
			n.position=home
			n.rotation.y=ANGLES[i]
			e.model.position.y=0
			e.ring.hide()
			e.skin.emission_energy_multiplier=0.
			pose(e,"idle")
		n.visible=local.length()<65
		if n.visible and i!=0:e.player.advance(dt)
		return
	n.show()
	active_guard=e
	var vec=hero.position-n.position
	vec.y=0
	var d=vec.length()
	var dir=vec.normalized() if d>.01 else n.basis.z
	if d<e.reach and rush<=0:
		var corrected=n.position+dir*e.reach
		corrected.y=hero.position.y
		hero.position=wall_stop(hero.position,corrected)
	e.flash=maxf(0,e.flash-dt)
	e.skin.emission_energy_multiplier=e.flash*4.+(.09 if e.rage else 0.)
	if hit and d<e.reach+2.5 and (d<.2 or hero.basis.z.dot(dir)>.06):
		wound(e,2 if combo==0 else 1)
		if e.life<=0:return
	e.time-=dt
	if e.state=="rest":
		e.state="intro"
		e.time=1.4
		pose(e,"angry_01" if i==1 else "angry_02",1.4)
	if e.life*2<=e.total and not e.rage:
		e.rage=true
		e.state="intro"
		e.time=1.1
		e.ring.hide()
		e.model.position.y=0
		burst(n.position+Vector3.UP*2,30,Color(HUES[i]),6.,.8)
		pose(e,"angry_01" if i==1 else "angry_02",1.1)
	if e.state in ["intro","recover","chase"]:
		n.rotation.y=lerp_angle(n.rotation.y,atan2(dir.x,dir.z),minf(1.,dt*5.))
		if e.time<=0:
			e.state="chase"
			if d>e.reach+(6. if i==0 else 1.9):
				pose(e,"walk")
				var next=n.position+dir*dt*(5.7 if e.rage else 4.3)
				n.position=home+(next-home).clamp(Vector3(-23,0,-23),Vector3(23,0,23))
			else:
				e.heavy=e.step%2==1
				e.step+=1
				e.state="windup"
				e.time=.83 if e.rage else 1.17
				e.from=n.position
				e.target=n.position if e.heavy else hero.position
				e.target.y=home.y
				e.radius=([8.,9.,10.][i] if e.heavy else [3.6,3.,3.3][i])
				e.ring.position=e.target+Vector3.UP*.2
				e.ring.scale=Vector3(e.radius,1,e.radius)
				e.ring.show()
				pose(e,"chop" if e.heavy else ("box_01" if i==1 else "box_02"),e.time+.56)
	elif e.state=="windup":
		var t=clampf(1.-e.time/(.83 if e.rage else 1.17),0.,1.)
		e.ring.material_override.albedo_color=Color(HUES[i])*(1.1+.6*sin(t*23.))
		if i==0:
			var leap=smoothstep(.26,1.,t)
			e.model.position.y=sin(leap*PI)*2.8
			if not e.heavy:
				var dest=e.target-n.basis.z*e.reach
				n.position=e.from.lerp(home+(dest-home).clamp(Vector3(-23,0,-23),Vector3(23,0,23)),leap)
		if e.time<=0:
			e.model.position.y=0
			e.state="recover"
			e.time=.97 if e.rage else 1.35
			e.ring.hide()
			impact(e.target+Vector3.UP*.65,true,false)
			flash.light_color=Color(HUES[i])
			for j in 14:
				burst(e.target+Vector3.RIGHT.rotated(Vector3.UP,j*TAU/14)*e.radius,3,Color(HUES[i]),3.,.49)
			if Vector2(hero.position.x-e.target.x,hero.position.z-e.target.z).length()<e.radius and air<.86 and rush<=0 and cast<=0 and hurt<=0:
				hp-=1
				hurt=1.
				stun=.28
				attack=0.
				buffered=false
				anim.play("hit_to_body_01",.055,2.1)
				if hp<=0:
					hp=5
					hero.position=home+Vector3.BACK.rotated(Vector3.UP,ANGLES[i])*36
					e.life=e.total
					e.rage=false
					e.step=0
					say("Jump or dash before impact")
	e.player.advance(dt)
	if i==0:
		var flex=.035*sin(clock*3.)
		if e.state=="windup":flex+=.38*sin(PI*clampf(e.time/(.83 if e.rage else 1.17),0.,1.))
		for bone in ["tripo__Spine_1","tripo__Head_0"]:
			var j=e.sk.find_bone(bone)
			if j>=0:e.sk.set_bone_pose_rotation(j,e.sk.get_bone_rest(j).basis.get_rotation_quaternion()*Quaternion(Vector3.RIGHT,flex))
func boss_meter(size,e):
	var mid=size.x*.5+90.
	var w=minf(510.,size.x-860.)
	var hue=Color(HUES[e.site])
	var box=Rect2(mid-w*.5,36,w,13)
	hud.draw_rect(box.grow(4),Color("171824"))
	hud.draw_rect(box.grow(4),Color("ffd790"),false,1.5)
	hud.draw_rect(Rect2(box.position,Vector2(w*e.life/e.total,13)),hue)
	var label=TITLES[e.site]+("   II" if e.rage else "   I")
	var font=ThemeDB.fallback_font
	hud.draw_string_outline(font,Vector2(box.position.x,26),label,1,w,20,5,Color("151721"))
	hud.draw_string(font,Vector2(box.position.x,26),label,1,w,20,Color("ffe9b7"))
	if e.state=="windup":
		hud.draw_rect(Rect2(mid-157,61,314,34),Color("191523ea"))
		hud.draw_string(font,Vector2(mid-157,85),SKILLS[e.site][int(e.heavy)]+"  ·  DODGE",1,314,19,hue)


var bgm=AudioStreamPlayer.new()
var muted=false
func setup_music():
	var pref=ConfigFile.new()
	pref.load("user://music.cfg")
	muted=pref.get_value("audio","muted",false)
	add_child(bgm)
	bgm.stream=preload("res://adventure.ogg")
	bgm.stream.loop=true
	bgm.volume_db=-12.
	bgm.play()
	bgm.stream_paused=muted
func switch_music():
	muted=not muted
	bgm.stream_paused=muted
	var pref=ConfigFile.new()
	pref.set_value("audio","muted",muted)
	pref.save("user://music.cfg")
	hud.queue_redraw()
func music_icon(at):
	var gold=Color("d5be86") if muted else Color("ffdc81")
	hud.draw_circle(at+Vector2.DOWN*3,32,Color("101522a8"))
	hud.draw_circle(at,31,Color("0b3029"))
	hud.draw_arc(at,30,0,TAU,64,gold,2.5,true)
	hud.draw_arc(at,26,0,TAU,64,Color("617451"),1,true)
	hud.draw_polyline(PackedVector2Array([at+Vector2(-7,11),at+Vector2(-7,-10),at+Vector2(12,-15),at+Vector2(12,6)]),gold,4,true)
	hud.draw_circle(at+Vector2(-11,11),6,gold)
	hud.draw_circle(at+Vector2(8,6),6,gold)
	if muted:
		hud.draw_line(at-Vector2(17,17),at+Vector2(17,17),Color("0b3029"),8,true)
		hud.draw_line(at-Vector2(17,17),at+Vector2(17,17),Color("ff9375"),4,true)

var intro=true
var elapsed=0.
var guide=Node3D.new()
var voice=AudioStreamPlayer.new()
var field
var beacon=OmniLight3D.new()
var seals=[]
var beyond=false
var warp=0.
var found=0
var gems=[]
const ISLES=[Vector2(0,-39),Vector2(-39,0),Vector2(39,0)]
func lit(c):
	var m=mat(c)
	m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color=Color(c)*2.25
	return m
func hoop(parent,p,r,w,c):
	var mesh=TorusMesh.new()
	mesh.outer_radius=r+w
	mesh.inner_radius=r-w
	mesh.rings=72
	mesh.ring_segments=10
	var n=obj(parent,mesh,c,p,Vector3.ONE)
	n.rotation.x=PI/2
	return n
func setup_story():
	var center=Vector3(0,8,0)
	hoop(self,center,7,.72,"302344")
	for r in [6.31,7.69]:hoop(self,center,r,.105,"ffbf52")
	for i in 24:
		var angle=i*TAU/24
		var at=center+Vector3(sin(angle),cos(angle),0)*7.
		var jewel=i in [0,4,20]
		var base=obj(self,cube,"e5a54c",at,Vector3(1.62,1.62,1.62) if jewel else Vector3(.39,.39,1.47))
		base.rotation.z=PI/4-angle
		if jewel:
			var stone=obj(self,cube,"403551",at,Vector3(1.24,1.24,1.76))
			stone.rotation.z=base.rotation.z
			seals.append(stone)
	field=obj(self,QuadMesh.new(),"ffffff",center,Vector3.ONE*12.7)
	field.material_override=ShaderMaterial.new()
	field.material_override.shader=preload("res://rift.gdshader")
	field.hide()
	add_child(beacon)
	beacon.position=center
	beacon.light_color=Color("58ffe4")
	beacon.light_energy=6.
	beacon.omni_range=15
	beacon.hide()
	build_stars()
	add_child(guide)
	obj(guide,sphere,"ffffff",Vector3.ZERO,Vector3.ONE*.43).material_override=lit("bcfff9")
	for i in 2:
		var halo=hoop(guide,Vector3.ZERO,.31+i*.08,.014,"ffffff")
		halo.rotation.z=i*1.3
		halo.rotation.x=.65+i
		halo.material_override=lit("56ffdf")
	for i in 14:
		obj(guide,sphere,"ffffff",Vector3(sin(i*2.4)*.47,sin(i*3.)*.4,cos(i*2.4)*.47),Vector3.ONE*.035).material_override=lit("fff09d")
	var light=OmniLight3D.new()
	guide.add_child(light)
	light.light_color=Color("5effe2")
	light.light_energy=3.
	light.omni_range=4.
	add_child(voice)
	voice.stream=preload("res://guide.ogg")
	anim.play("walk",0.)
	anim.advance(0.)
	guide.hide()
	opening(0.)

const SPEAK=7.5
const REVEAL=SPEAK+18.45
const TITLE_FONT=preload("res://title.ttf")
var spoken=false

func opening(dt):
	elapsed+=dt
	var t=elapsed
	var speech=t-SPEAK
	var glide=smoothstep(4.1,7.25,t)
	var stop=clampf(t-5.,0.,.8)
	var steps=minf(5.,t)+stop-stop*stop/1.6
	hero.position=ground(-70.+steps*1.18,0)
	hero.rotation.y=-PI*.5+smoothstep(5.,6.8,t)*.42
	if t>=5.35 and anim.current_animation=="walk":anim.play("idle",.46)
	anim.speed_scale=1.13 if t<5.35 else 1.
	anim.advance(dt)
	var p=hero.position
	var target=ground(-63.628,0)+Vector3(1.65,1.62+.1*sin(t*2.3),-.74)
	guide.visible=t>4.1 and t<REVEAL
	guide.position=target+Vector3(7.2,2.5,-3.6)*(1.-glide)+Vector3(0,.5,1.65)*sin(PI*glide)
	guide.rotation.y=t*1.65
	guide.scale=Vector3.ONE*maxf(.001,smoothstep(4.1,4.8,t))*(1.+.06*sin(9*t))
	if speech>=0 and not spoken:
		spoken=true
		voice.play()
	bgm.volume_db=-12.-14.*smoothstep(5.8,7.45,t)+14.*smoothstep(REVEAL-.25,REVEAL+1.,t)
	cam.fov=56.
	if t<2.35:
		# Track backwards ahead of the walker.
		cam.position=p+Vector3(4.15-t*.32,1.14,-.82)
		cam.look_at(p+Vector3.UP*1.12,Vector3.UP)
	elif t<4.1:
		cam.position=p+Vector3(1.2-(t-2.35)*.86,1.34,3.75)
		cam.look_at(p+Vector3(.5,1.12,0),Vector3.UP)
	elif speech<0:
		cam.fov=56.+14.*(1.-glide)
		cam.position=p+Vector3(3.5-glide*3.,2.15,5.85-glide*2.6)
		cam.look_at(p+Vector3(4.3-3.5*glide,1.96-.62*glide,-1.3+glide),Vector3.UP)
	elif speech<3.:
		# Front three-quarter reaction, clear of the spirit.
		cam.position=p+Vector3(2.32-.12*speech,1.59,.58)
		cam.look_at(p+Vector3(.16,1.48,0),Vector3.UP)
	elif speech<7.:
		cam.position=p+Vector3(1.8-.35*(speech-3.),1.46,3.1)
		cam.look_at(p+Vector3(.81,1.32,-.3),Vector3.UP)
	elif speech<10.:
		cam.position=p+Vector3(.15+.24*(speech-7.),1.83,-3.65)
		cam.look_at(p+Vector3(.86,1.36,-.4),Vector3.UP)
	elif speech<12.:
		cam.position=p+Vector3(2.25,1.38,.35+.2*(speech-10.))
		cam.look_at(p+Vector3(.1,1.5,0),Vector3.UP)
	elif speech<16.:
		# South of the ring, inside the torii and off the mountain slope.
		cam.fov=74.
		var slide=smoothstep(12.,16.,speech)
		cam.position=ground(-2.8+4.5*slide,13.9)+Vector3.UP*(3.4+1.8*slide)
		cam.look_at(Vector3(0,8.95,0),Vector3.UP)
	elif t<REVEAL:
		cam.position=p+Vector3(2.83,1.48,1.93+.13*(speech-16.))
		cam.look_at(p+Vector3(.72,1.38,-.24),Vector3.UP)
	else:
		var push=smoothstep(0.,4.95,t-REVEAL)
		cam.position=p+Vector3(4.45-.66*push,1.14+.32*push,-1.26)
		cam.look_at(p+Vector3(.01,1.17,-1.72),Vector3.UP)
	hud.queue_redraw()
	if t>=REVEAL+4.95:finish_intro()

func place_player():
	hero.position=ground(-63.628,0)
	yaw=-PI*.5
	hero.rotation.y=yaw
	cam.fov=56.
	cam.position=hero.position+Vector3(0,1.34+zoom*sin(pitch),zoom*cos(pitch)).rotated(Vector3.UP,yaw)
	cam.look_at(hero.position+Vector3.UP*1.22)

func finish_intro():
	intro=false
	place_player()
	anim.speed_scale=1.
	anim.play("idle",0.)
	anim.advance(0.)
	guide.hide()
	voice.stop()
	bgm.volume_db=-12
	say("Zone 4   ·   Head east to the portal")

func title_card(size,t):
	var k=smoothstep(0.,.7,t)*(1.-smoothstep(4.05,4.92,t))
	if k<=0:return
	var mid=Vector2(size.x*.715,size.y*.485+16.*(1.-k))
	var gold=Color(1.,.83,.43,k)
	var jade=Color(.015,.12,.108,k)
	var width=minf(685.,size.x*.48)
	var half=width*.5
	# Cut jade cartouche with a double gold edge.
	var poly=PackedVector2Array()
	for v in [Vector2(-1,0),Vector2(-.87,-.76),Vector2(-.44,-.76),Vector2(0,-1),Vector2(.44,-.76),Vector2(.87,-.76),Vector2(1,0),Vector2(.87,.76),Vector2(.44,.76),Vector2(0,1),Vector2(-.44,.76),Vector2(-.87,.76),Vector2(-1,0)]:
		poly.append(mid+v*Vector2(half,145))
	hud.draw_colored_polygon(poly,Color(.012,.115,.099,.93*k))
	hud.draw_polyline(poly,Color(.135,.056,.018,k),11,true)
	hud.draw_polyline(poly,gold,5,true)
	for j in poly.size():poly[j]=mid+(poly[j]-mid)*Vector2(.968,.93)
	hud.draw_polyline(poly,Color(.9,.68,.27,.8*k),1.8,true)
	for i in 32:
		var pos=mid+Vector2(sin(i*1.71+t*.25)*half,140.-fposmod(i*43.+t*33.,300.))
		hud.draw_circle(pos,1.+i%3,Color(1.,.87,.49,k*(.35+.3*sin(t*2+i))))
	for side in [-1,1]:
		var a=mid+Vector2(side*(half-49),0)
		hud.draw_arc(a,14,0,TAU,32,gold,2,true)
		hud.draw_circle(a,7,Color(.38,1.,.78,k))
		hud.draw_line(mid+Vector2(19*side,18),mid+Vector2(side*half*.74,18),gold,2,true)
	var crest=mid+Vector2(0,-96)
	hud.draw_circle(crest,33,jade)
	hud.draw_arc(crest,33,0,TAU,64,gold,3,true)
	for i in range(-2,3):
		var root=crest+Vector2.DOWN*15
		var d=Vector2.UP.rotated(i*.49)*(40.-abs(i)*6.)
		var w=d.orthogonal()*.19
		var petal=PackedVector2Array([root,root+d*.45+w,root+d,root+d*.45-w,root])
		hud.draw_colored_polygon(petal,Color(.11,.62,.45,k))
		hud.draw_polyline(petal,Color(.76,1.,.76,k),1.6,true)
	var base=mid-Vector2(half,1)
	var px=roundi(width*.156)
	hud.draw_string(TITLE_FONT,base+Vector2.DOWN*5,"PUGGSIE",1,width,px,Color(.51,.27,.055,k))
	hud.draw_string(TITLE_FONT,base,"PUGGSIE",1,width,px,Color(1.,.9,.56,k))
	hud.draw_circle(mid+Vector2.DOWN*18,6,gold)
	hud.draw_string(TITLE_FONT,base+Vector2.DOWN*76,"Great Adventure",1,width,roundi(width*.091),Color(.82,1.,.92,k))

func captions(size):
	var lines=["Puggsie… can you hear me?","The heart of the Vale has gone dark.","Defeat the three guardians.","The lion on the mountain,","the bear in the forest,","and the gorilla in the valley.","Return to the crossroads.","The portal will open,","and a new world awaits."]
	var index=0
	for at in [2.,5.,6.6,8.3,9.7,12.,14.,15.7]:
		if elapsed-SPEAK>=at:index+=1
	var bars=1.-smoothstep(REVEAL,REVEAL+.62,elapsed)
	for y in [0,size.y-82]:hud.draw_rect(Rect2(0,y,size.x,82),Color(.02,.035,.08,bars))
	if elapsed<REVEAL:chart_text(Vector2(size.x-162,48),"Tap to skip",21,Color("ffdb91"))
	if elapsed>=SPEAK and elapsed<REVEAL:
		hud.draw_string(ThemeDB.fallback_font,Vector2(0,size.y-32),lines[index],1,size.x,30,Color("c7fff4"))
	if elapsed<.8:hud.draw_rect(Rect2(Vector2.ZERO,size),Color(0,0,0,1.-smoothstep(0.,.8,elapsed)))
	if elapsed>=REVEAL-.38:title_card(size,elapsed-REVEAL)
func island(q):
	if q.length()<16.8:return true
	for d in ISLES:
		if q.distance_to(d)<11.8 or q.distance_to(Geometry2D.get_closest_point_to_segment(q,Vector2.ZERO,d))<2.95:return true
	return false
func build_stars():
	var c=Vector3(600,0,0)
	hoop(self,c+Vector3.UP*8,7,.65,"633d92")
	hoop(self,c+Vector3.UP*8,6.4,.12,"edbb58")
	var mirror=field.duplicate()
	add_child(mirror)
	mirror.position=c+Vector3.UP*8
	mirror.show()
	var rock=CylinderMesh.new()
	rock.top_radius=1
	rock.bottom_radius=.37
	rock.height=1
	for d in ISLES+[Vector2.ZERO]:
		var v=Vector3(d.x,0,d.y)
		var r=17 if v==Vector3.ZERO else 12
		obj(self,rock,"514679",c+v-Vector3.UP*2.3,Vector3(r,10,r))
		hoop(self,c+v+Vector3.UP*2.7,r-.3,.09,"ffffff").rotation.x=0
		if r==17:continue
		var bridge=c+v*.56
		var path=obj(self,cube,"7887bf",bridge+Vector3.UP*2.45,Vector3(6,.5,14))
		path.rotation.y=atan2(v.x,v.z)
		for side in [-1,1]:
			obj(path,cube,"ffffff",Vector3(.49*side,.5,0),Vector3(.02,.22,1)).material_override=lit("62dffd")
		var gem=obj(self,cube,"ffffff",c+v+Vector3.UP*4.6,Vector3.ONE*1.3)
		gem.rotation.z=PI/4
		gem.material_override=lit("ffcc56")
		gems.append(gem)
		for j in 9:
			var tip=v.normalized().rotated(Vector3.UP,(j-4)*.47)
			var h=4.+cos(j*2.7)*3.
			obj(self,cone,"72c6eb",c+v+tip*10+Vector3.UP*(2.7+h*.5),Vector3(1.3,h,1.3))
	for i in 90:
		var pos=c+Vector3(93*sin(i*2.4),32*sin(i*1.71),93*cos(i*2.4))
		obj(self,rock,"46447a",pos,Vector3(3,9,3)*(1.+sin(i)*.8))
		obj(self,sphere,"ffffff",pos+Vector3.UP*9,Vector3.ONE*.6).material_override=lit("a2fcff")
	obj(self,sphere,"ffffff",c+Vector3(36,39,-139),Vector3.ONE*36).material_override=lit("bce7ff")
func check_gate(dt):
	warp=maxf(0,warp-dt*2.)
	var q=Vector2(hero.position.x-(600 if beyond else 0),hero.position.z)
	if beyond:
		for i in 3:
			var gem=gems[i]
			gem.rotation.y=clock*1.8
			gem.position.y=4.6+.4*sin(clock*2.)
			if gem.visible and q.distance_to(ISLES[i])<2.6:
				gem.hide()
				found+=1
				burst(gem.position,30,Color("ffd667"),5.,1.)
				say("Starfalls restored!" if found==3 else "Starlight   %d / 3"%found)
	if count<3:
		if q.length()<8 and timer<=0:say("Sealed   ·   %d guardians remain"%(3-count))
		return
	if absf(q.x)<4. and absf(q.y)<1.1:
		beyond=not beyond
		warp=1.
		hero.position=ground(600,-9) if beyond else ground(0,10)
		yaw=0
		air=0
		vy=0
		rush=0
		say("Starfalls   ·   Gather three stars" if beyond else "Jade Vale")
func star_map(m,r):
	var k=r/55.
	hud.draw_circle(m,r,Color("191836"))
	for i in 3:
		var p=m+ISLES[i]*k
		hud.draw_line(m,p,Color("77d4dd"),6*k)
		hud.draw_circle(p,k*12,Color("7064ad"))
		if gems[i].visible:hud.draw_circle(p,3*k,Color("ffdc6c"))
	hud.draw_circle(m,k*17,Color("655697"))
	hud.draw_arc(m,6*k,0,TAU,32,Color("86ffea"),3)
	return m+Vector2(hero.position.x-600,hero.position.z)*k

var barks=[]
var waters=[]
var shafts=Node3D.new()
var ray_mat=ShaderMaterial.new()
var mirror_view=SubViewport.new()
var mirror_cam=Camera3D.new()
var reflecting_plane=-1

func setup_optics():
	add_child(shafts)
	ray_mat.shader=preload("res://shafts.gdshader")
	var tube=CylinderMesh.new()
	tube.radial_segments=12
	tube.height=1.
	tube.top_radius=.33
	tube.bottom_radius=1.
	# Local light shafts keep the rest of the scene clear.
	for i in 36:
		var along=-78.+i*4.45
		var cross=4.6*sin(i*3.65)
		var foot=ground(along,cross) if i%3!=1 else ground(cross,along)
		if foot.y<0. or foot.y>16. or foot.length()<12.:continue
		var n=obj(shafts,tube,"ffffff",foot+Vector3(2.8,7.,2.),Vector3(1.24+i%3*.51,18.,1.28+i%3*.46))
		n.rotation=Vector3(.27,0.,-.37)
		n.material_override=ray_mat
		n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mirror_view.render_target_update_mode=SubViewport.UPDATE_DISABLED
	mirror_view.disable_3d=false
	mirror_view.size=Vector2i(480,270)
	add_child(mirror_view)
	mirror_view.world_3d=get_world_3d()
	mirror_view.add_child(mirror_cam)
	# Only scenery and lanterns. Water, effects, HUD and terrain cannot feed back.
	mirror_cam.cull_mask=4
	mirror_cam.environment=cam.environment.duplicate()
	mirror_cam.environment.glow_enabled=false
	mirror_cam.environment.adjustment_enabled=false
	mirror_cam.environment.tonemap_mode=Environment.TONE_MAPPER_LINEAR
	mirror_cam.far=98.
	mirror_cam.current=true
	for n in waters:n.material_override.set_shader_parameter("mirror_tex",mirror_view.get_texture())

func stop_mirror():
	if reflecting_plane<0:return
	reflecting_plane=-1
	mirror_view.render_target_update_mode=SubViewport.UPDATE_DISABLED
	for n in waters:n.material_override.set_shader_parameter("reflecting",false)

func update_optics():
	if quality!=3 or beyond:
		stop_mirror()
		return
	var p=hero.position
	var coast=Vector2(p.x,p.z).length()>127.
	var river=absf(p.z-13.-4.*sin(p.x*.108)-31.*smoothstep(51.,82.,p.x)) if p.x>17 else 999.
	var plane=0 if coast or river<15. else -1
	var nearest=minf(24.,river+5.)
	for i in range(1,waters.size()):
		if p.distance_to(waters[i].position)<nearest:
			plane=1
			break
	if plane<0:
		stop_mirror()
		return
	if reflecting_plane!=plane:
		reflecting_plane=plane
		for i in waters.size():waters[i].material_override.set_shader_parameter("reflecting",(i>0)==(plane==1))
	var size=get_viewport().get_visible_rect().size
	var width=roundi(256.*size.x/maxf(1.,size.y))
	mirror_view.size=Vector2i(clampi(width,128,768),256)
	var surface=waters[plane].position.y+waters[plane].scale.y*.5
	var pos=cam.position
	pos.y=2.*surface-pos.y
	mirror_cam.position=pos
	mirror_cam.fov=cam.fov
	mirror_cam.look_at(pos+(-cam.basis.z).bounce(Vector3.UP),cam.basis.y.bounce(Vector3.UP))
	mirror_cam.environment.ambient_light_color=cam.environment.ambient_light_color
	mirror_cam.environment.ambient_light_energy=cam.environment.ambient_light_energy
	mirror_view.render_target_update_mode=SubViewport.UPDATE_ALWAYS
