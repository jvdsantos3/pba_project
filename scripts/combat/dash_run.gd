extends RefCounted







const BASE_RUN: = 4.5
const DEFAULT_RUN: = 1.5




const DEFAULT_LUNGE: = 1.0
const LUNGE_PEAK: = 2.0

const ANIM_X: = 2.2



static func uses_run(mv: Dictionary) -> bool:
	return String(mv.get("kind", "")) == "dash" and String(mv.get("id", "")) != "dig"\
	and String(mv.get("dash_mode", "run")) != "legacy"






static func build(mv: Dictionary, plan: float, speed_factor: float, scale: = 1.0) -> Dictionary:
	var sf: = maxf(speed_factor, 0.001)
	var v: = BASE_RUN * float(mv.get("run", DEFAULT_RUN)) * sf * scale
	var l: = clampf(DEFAULT_LUNGE * scale, 0.01, maxf(plan, 0.01))


	var t_l: = 2.0 * l / ((1.0 + LUNGE_PEAK) * maxf(v, 0.001))
	var run_d: = maxf(plan - l, 0.0)
	var t_run: = run_d / maxf(v, 0.001)
	var a: = minf(v * t_l / l, 1.0)
	return {"v": v, "run_d": run_d, "t_run": t_run, "l": l, "t_l": t_l, "a": a, 
		"total": t_run + t_l, "peak": l * (2.0 - a) / t_l, "plan": maxf(plan, 0.01)}



static func travel(m: Dictionary, p: float) -> float:
	var t: = clampf(p, 0.0, 1.0) * float(m.total)
	var x: float
	if t < float(m.t_run):
		x = float(m.v) * t
	else:
		var u: = clampf((t - float(m.t_run)) / float(m.t_l), 0.0, 1.0)
		x = float(m.run_d) + float(m.l) * (float(m.a) * u + (1.0 - float(m.a)) * u * u)
	return clampf(x / float(m.plan), 0.0, 1.0)



static func lunge_q(m: Dictionary, p: float) -> float:
	var t: = clampf(p, 0.0, 1.0) * float(m.total)
	return clampf((t - float(m.t_run)) / float(m.t_l), 0.0, 1.0)
