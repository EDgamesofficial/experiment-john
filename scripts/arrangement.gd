class_name JohnArrangement
extends RefCounted

const PATH := "user://sandbox-arrangement.cfg"
const SCHEMA := 1
const MAX_PROPS := 32

static func save(map: int, actors: Array[Dictionary], props: Array[Dictionary], path: String = PATH) -> Error:
 if not valid_layout(map,actors,props): return ERR_INVALID_DATA
 var config := ConfigFile.new()
 config.set_value("layout","schema",SCHEMA)
 config.set_value("layout","map",map)
 config.set_value("layout","actors",actors)
 config.set_value("layout","props",props)
 return config.save(path)

static func load_saved(path: String = PATH) -> Dictionary:
 var config := ConfigFile.new()
 if config.load(path)!=OK or config.get_value("layout","schema",-1)!=SCHEMA:
  return {}
 var map: Variant = config.get_value("layout","map",-1)
 var actors: Variant = config.get_value("layout","actors",-1)
 var props: Variant = config.get_value("layout","props",-1)
 if not valid_layout(map,actors,props): return {}
 return {"map":map,"actors":actors,"props":props}

static func valid_layout(map: Variant, actors: Variant, props: Variant) -> bool:
 if not map is int or map<0 or map>=JohnMapCatalog.ITEMS.size() or map==JohnMapCatalog.ZOMBIE_ARENA:
  return false
 if not actors is Array or actors.size()>8 or not props is Array or props.size()>MAX_PROPS:
  return false
 var bounds: Rect2 = JohnMapCatalog.ITEMS[map].bounds.grow(3.0)
 for actor in actors:
  if not actor is Dictionary or not valid_pose(actor.get("pose"),bounds):
   return false
 for prop in props:
  if not prop is Dictionary or not valid_pose(prop.get("pose"),bounds):
   return false
  var kind: Variant = prop.get("kind")
  if not kind is String or not JohnSandboxProp.ITEMS.any(func(item: Dictionary): return item.id==kind):
   return false
 return true

static func valid_pose(value: Variant, bounds: Rect2) -> bool:
 if not value is Transform3D or not value.is_finite():
  return false
 var point: Vector3 = value.origin
 return bounds.has_point(Vector2(point.x,point.z)) and point.y>=-1.0 and point.y<=40.0 and absf(value.basis.determinant()-1.0)<0.02

