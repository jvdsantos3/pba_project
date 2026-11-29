extends RefCounted





const ROOT_W: = 0.085
const TIP_W: = 0.03
const OUTLINE_ROOT: = 0.055
const OUTLINE_TIP: = 0.045



static func scale(user: Node3D) -> float:
	return clampf(user.look_height() / 1.4, 0.4, 1.0)



static func material() -> StandardMaterial3D:
	var m: = StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo = true
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_ALWAYS
	return m



static func draw(mesh: ImmediateMesh, pts: Array[Vector3], cam: Camera3D, k: float, alpha: float, tip_leaf: = true) -> void :
	ribbon(mesh, pts, cam, (ROOT_W + OUTLINE_ROOT) * k, (TIP_W + OUTLINE_TIP) * k, Color("123d18"), Color("123d18"), alpha, 0.0, 0.0)
	ribbon(mesh, pts, cam, ROOT_W * k, TIP_W * k, Color("3fae3f"), Color("2f9a38"), alpha, 0.0, 0.012)
	ribbon(mesh, pts, cam, ROOT_W * k * 0.32, TIP_W * k * 0.32, Color("8de06a"), Color("8de06a"), alpha, 0.012, 0.024)
	leaves(mesh, pts, cam, k, alpha, tip_leaf)



static func ribbon(mesh: ImmediateMesh, pts: Array[Vector3], cam: Camera3D, w0: float, w1: float, c0: Color, c1: Color, 
		alpha: float, lift: float, toward: float, fade: = false) -> void :
	var n: = pts.size()
	if n < 2:
		return
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in n:
		var t: = pts[mini(i + 1, n - 1)] - pts[maxi(i - 1, 0)]
		var view: = cam.global_position - pts[i]
		var side: = t.cross(view).normalized()
		var q: = float(i) / float(n - 1)
		var w: = lerpf(w0, w1, q)
		var col: = c0 if i % 4 < 2 else c1
		col.a = alpha * (q if fade else 1.0)
		var p: = pts[i] + Vector3.UP * lift + view.normalized() * toward
		mesh.surface_set_color(col)
		mesh.surface_add_vertex(p + side * w * 0.5)
		mesh.surface_set_color(col)
		mesh.surface_add_vertex(p - side * w * 0.5)
	mesh.surface_end()



static func leaves(mesh: ImmediateMesh, pts: Array[Vector3], cam: Camera3D, k: float, alpha: float, tip_leaf: bool) -> void :
	var n: = pts.size()
	if n < 8:
		return
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(5, n - 1, 5):
		var t: = (pts[i + 1] - pts[i - 1]).normalized()
		var view: = cam.global_position - pts[i]
		var side: = t.cross(view).normalized()
		var q: = float(i) / float(n - 1)
		var w: = lerpf(ROOT_W, TIP_W, q) * k
		for sg in [-1.0, 1.0]:
			_leaf(mesh, pts[i] + side * sg * w * 0.5, side * sg, t, w, view.normalized(), alpha)
	if tip_leaf:
		var tp: = pts[n - 1]
		var td: = (pts[n - 1] - pts[n - 3]).normalized()
		var view2: = cam.global_position - tp
		var side2: = td.cross(view2).normalized()
		var w2: = TIP_W * k
		for pass_ in 2:
			var big: = 1.0 if pass_ == 0 else 0.72
			var col: = Color("123d18") if pass_ == 0 else Color("78d65f")
			col.a = alpha
			var base: = tp + view2.normalized() * (0.016 if pass_ == 0 else 0.032)
			var apex: = base + td * w2 * 5.0 * big
			for v in [base + side2 * w2 * 1.6 * big, apex, base - side2 * w2 * 1.6 * big]:
				mesh.surface_set_color(col)
				mesh.surface_add_vertex(v)
	mesh.surface_end()


static func _leaf(mesh: ImmediateMesh, c0: Vector3, side: Vector3, t: Vector3, w: float, toward: Vector3, alpha: float) -> void :
	for pass_ in 2:
		var big: = 1.0 if pass_ == 0 else 0.7
		var col: = Color("123d18") if pass_ == 0 else Color("5fd05a")
		col.a = alpha
		var c: = c0 + toward * (0.014 if pass_ == 0 else 0.03)
		var tip: = c + side * w * 1.7 * big + t * w * 0.5
		var mid_a: = c + side * w * 0.8 * big + t * w * 0.7
		var mid_b: = c + side * w * 0.8 * big - t * w * 0.5
		for v in [c, mid_a, tip, c, tip, mid_b]:
			mesh.surface_set_color(col)
			mesh.surface_add_vertex(v)
