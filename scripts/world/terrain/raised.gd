extends RefCounted








static func build(rects: Array, h: float, bevel: float, y0: float = 0.0) -> Dictionary:
	return finish(arrays(rects, h, bevel, y0))



static func finish(a: Dictionary) -> Dictionary:
	var mesh: = ArrayMesh.new()
	for k in ["top", "side"]:
		if (a[k + "_v"] as PackedVector3Array).is_empty():
			continue
		var arr: = []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = a[k + "_v"]
		arr[Mesh.ARRAY_NORMAL] = a[k + "_n"]
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return {"mesh": mesh, "shape": mesh.create_trimesh_shape()}






static func arrays(rects: Array, h: float, bevel: float, y0: float = 0.0) -> Dictionary:
	var xset: = {}
	var zset: = {}
	for r in rects:
		xset[float(r[0])] = true
		xset[float(r[0]) + float(r[2])] = true
		zset[float(r[1])] = true
		zset[float(r[1]) + float(r[3])] = true
	var xs: Array = xset.keys()
	var zs: Array = zset.keys()
	xs.sort()
	zs.sort()
	var xi: = {}
	var zi: = {}
	for i in xs.size():
		xi[xs[i]] = i
	for j in zs.size():
		zi[zs[j]] = j
	var nx: = xs.size() - 1
	var nz: = zs.size() - 1
	var cov: = PackedByteArray()
	cov.resize(maxi(nx * nz, 0))
	var spans: Array = []
	for r in rects:
		var i0: int = xi[float(r[0])]
		var i1: int = xi[float(r[0]) + float(r[2])]
		var j0: int = zi[float(r[1])]
		var j1: int = zi[float(r[1]) + float(r[3])]
		spans.append([i0, i1, j0, j1])
		for i in range(i0, i1):
			for j in range(j0, j1):
				cov[i * nz + j] = 1
	var top_v: = PackedVector3Array()
	var top_n: = PackedVector3Array()
	var side_v: = PackedVector3Array()
	var side_n: = PackedVector3Array()
	var yt: = y0 + h
	for sp in spans:
		for i in range(sp[0], sp[1]):
			for j in range(sp[2], sp[3]):
				if cov[i * nz + j] != 1:
					continue
				cov[i * nz + j] = 2
				var x0: float = xs[i]
				var x1: float = xs[i + 1]
				var z0: float = zs[j]
				var z1: float = zs[j + 1]
				_tri_a(top_v, top_n, Vector3(x0, yt, z0), Vector3(x1, yt, z0), Vector3(x1, yt, z1), Vector3.UP)
				_tri_a(top_v, top_n, Vector3(x0, yt, z0), Vector3(x1, yt, z1), Vector3(x0, yt, z1), Vector3.UP)
				var w: = i > 0 and cov[(i - 1) * nz + j] != 0
				var e: = i < nx - 1 and cov[(i + 1) * nz + j] != 0
				var n: = j > 0 and cov[i * nz + j - 1] != 0
				var s: = j < nz - 1 and cov[i * nz + j + 1] != 0

				if not w:
					_edge(side_v, side_n, Vector2(-1, 0), Vector3(x0, yt, z0), Vector3(x0, yt, z1), h, bevel, y0)
				if not e:
					_edge(side_v, side_n, Vector2(1, 0), Vector3(x1, yt, z0), Vector3(x1, yt, z1), h, bevel, y0)
				if not n:
					_edge(side_v, side_n, Vector2(0, -1), Vector3(x0, yt, z0), Vector3(x1, yt, z0), h, bevel, y0)
				if not s:
					_edge(side_v, side_n, Vector2(0, 1), Vector3(x0, yt, z1), Vector3(x1, yt, z1), h, bevel, y0)

				for cx_s in [-1, 1]:
					for cz_s in [-1, 1]:
						if (e if cx_s > 0 else w) or (s if cz_s > 0 else n):
							continue
						var cp: = Vector3(x1 if cx_s > 0 else x0, yt, z1 if cz_s > 0 else z0)
						var p1: = Vector3(cp.x + cx_s * bevel, y0, cp.z)
						var p2: = Vector3(cp.x, y0, cp.z + cz_s * bevel)
						_tri_a(side_v, side_n, cp, p1, p2, Vector3(cx_s * h, bevel, cz_s * h))
	return {"top_v": top_v, "top_n": top_n, "side_v": side_v, "side_n": side_n}


static func _edge(v: PackedVector3Array, nrm: PackedVector3Array, n: Vector2, a: Vector3, b: Vector3, h: float, bevel: float, y0: float) -> void :
	var o: = Vector3(n.x * bevel, 0.0, n.y * bevel)
	var a2: = Vector3(a.x, y0, a.z) + o
	var b2: = Vector3(b.x, y0, b.z) + o
	var out: = Vector3(n.x * h, bevel, n.y * h)
	_tri_a(v, nrm, a, b, b2, out)
	_tri_a(v, nrm, a, b2, a2, out)



static func _tri_a(v: PackedVector3Array, nrm: PackedVector3Array, a: Vector3, b: Vector3, c: Vector3, out: Vector3) -> void :
	var n: = (b - a).cross(c - a)
	if n.dot(out) > 0.0:
		var t: = b
		b = c
		c = t
		n = - n
	n = - n.normalized()
	v.append(a);v.append(b);v.append(c)
	nrm.append(n);nrm.append(n);nrm.append(n)



static func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, out: Vector3) -> void :
	var n: = (b - a).cross(c - a)
	if n.dot(out) > 0.0:
		var t: = b
		b = c
		c = t
		n = - n
	n = - n.normalized()
	for p in [a, b, c]:
		st.set_normal(n)
		st.add_vertex(p)
